import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app.dart';
import '../backup/backup.dart';
import '../backup/drive.dart';
import '../l10n/texts.dart';
import '../project/files.dart';
import '../project/session.dart';
import '../project/storage.dart';
import '../saving/autosave.dart';
import '../widgets/dialogs.dart';
import 'backup_screen.dart';
import 'canvas_dialog.dart';
import 'help_screen.dart';
import 'my_threads_screen.dart';
import 'project_screen.dart';

enum _MenuItem { myThreads, language, help, about }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    this.backup,
    this.language,
    required this.onLanguage,
  });

  final Storage storage;
  final Backup? backup;

  /// Such as `it`, or null for the language of the device.
  final String? language;
  final ValueChanged<String?> onLanguage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<UnsavedProject> _unsaved = const [];
  bool _opening = false;

  Storage get _storage => widget.storage;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final unsaved = await _storage.autosave.find();
    if (mounted) setState(() => _unsaved = unsaved);
  }

  Future<void> _open(Future<ProjectSession?> Function() open) async {
    // Opening can take a moment, and must not start twice.
    if (_opening) return;
    setState(() => _opening = true);
    final session = await open();
    if (!mounted) return;
    setState(() => _opening = false);
    if (session != null) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ProjectScreen(session)),
      );
    }
    await _refresh();
  }

  Future<void> _openBackups(Backup backup) async {
    final chosen = await Navigator.push(
      context,
      MaterialPageRoute<DriveBackup>(builder: (_) => BackupScreen(backup)),
    );
    if (chosen == null || !mounted) return;
    await _open(() => openBackup(context, _storage, backup, chosen));
  }

  Future<void> _remove(RecentProject project) async {
    if (_storage.ownsProjects) {
      final delete = await confirm(
        context,
        title: texts.deleteProjectQuestion(project.title),
        message: texts.deleteProjectMessage,
        action: texts.delete,
      );
      if (!delete) return;
    }
    try {
      await _storage.remove(project.path);
    } on FileSystemException catch (error) {
      if (!mounted) return;
      await showMessage(
        context,
        texts.notDeleted,
        error.osError?.message ?? error.message,
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _deleteUnsaved(UnsavedProject copy) async {
    final delete = await confirm(
      context,
      title: texts.deleteUnsavedQuestion,
      message: copy.savedPath == null
          ? texts.deleteUnsavedAll
          : texts.deleteUnsavedPart,
      action: texts.delete,
    );
    if (!delete) return;
    await _storage.autosave.discard(copy.id);
    await _refresh();
  }

  Future<void> _newCanvas() async {
    if (_opening) return;
    final canvas = await chooseCanvas(context, _storage);
    if (canvas == null || !mounted) return;
    await _open(
      () => ProjectSession.blank(
        _storage,
        title: canvas.title,
        size: canvas.size,
        brand: canvas.brand,
        fabricColor: canvas.fabricColor,
      ),
    );
  }

  void _new() => unawaited(_open(() => openPhoto(context, _storage)));
  void _openFile() => unawaited(_open(() => openProject(context, _storage)));

  Future<void> _choose(_MenuItem item) async {
    switch (item) {
      case _MenuItem.myThreads:
        await showMyThreads(context, _storage);
      case _MenuItem.language:
        await _chooseLanguage();
      case _MenuItem.help:
        await showHelp(context, HelpTopic.start);
      case _MenuItem.about:
        _showAbout(context);
    }
  }

  Future<void> _chooseLanguage() async {
    // Null means that nothing was chosen.
    final chosen = await showDialog<(String?,)>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(texts.language),
        children: [
          for (final (code, name) in [
            (null, texts.systemLanguage),
            // Each in its own language, so that everyone can find theirs.
            ('en', 'English'),
            ('it', 'Italiano'),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(name),
              selected: code == widget.language,
              trailing: code == widget.language
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(context, (code,)),
            ),
        ],
      ),
    );
    if (chosen != null) widget.onLanguage(chosen.$1);
  }

  @override
  Widget build(BuildContext context) {
    // Another language needs other texts.
    Localizations.localeOf(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): _new,
        const SingleActivator(
          LogicalKeyboardKey.keyN,
          control: true,
          shift: true,
        ): _newCanvas,
        const SingleActivator(LogicalKeyboardKey.keyO, control: true):
            _openFile,
        const SingleActivator(LogicalKeyboardKey.f1): () =>
            _choose(_MenuItem.help),
      },
      child: Focus(autofocus: true, child: _page(context)),
    );
  }

  Widget _page(BuildContext context) {
    final recent = _storage.recentProjects();
    final headings = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: const Text(appName),
        actions: [
          if (widget.backup case final backup?)
            ListenableBuilder(
              listenable: backup,
              builder: (context, _) => IconButton(
                icon: Icon(switch (backup) {
                  Backup(problem: _?) => Icons.sync_problem,
                  Backup(isConnected: false) => Icons.cloud_off_outlined,
                  Backup(isRunning: true) => Icons.cloud_upload_outlined,
                  _ => Icons.cloud_done_outlined,
                }),
                tooltip: texts.backup,
                onPressed: _opening ? null : () => _openBackups(backup),
              ),
            ),
          PopupMenuButton<_MenuItem>(
            tooltip: texts.more,
            onSelected: _choose,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _MenuItem.myThreads,
                child: Text(texts.myThreads),
              ),
              PopupMenuItem(value: _MenuItem.help, child: Text(texts.help)),
              PopupMenuItem(
                value: _MenuItem.language,
                child: Text(texts.language),
              ),
              PopupMenuItem(
                value: _MenuItem.about,
                child: Text(texts.about(appName)),
              ),
            ],
          ),
        ],
        bottom: _opening
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  texts.tagline,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(texts.newFromPhoto),
                      onPressed: _opening ? null : _new,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.grid_4x4),
                      label: Text(texts.blankCanvas),
                      onPressed: _opening ? null : _newCanvas,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.folder_open),
                      label: Text(texts.openProject),
                      onPressed: _opening ? null : _openFile,
                    ),
                  ],
                ),
                if (_unsaved.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  Text(texts.unsavedWork, style: headings),
                  for (final copy in _unsaved)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history),
                      title: Text(
                        copy.savedPath == null
                            ? texts.neverSaved
                            : titleOf(copy.savedPath!),
                      ),
                      subtitle: Text(texts.lastChanged(_when(copy.time))),
                      onTap: () =>
                          _open(() => openUnsaved(context, _storage, copy)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: texts.deleteUnsaved,
                        onPressed: () => _deleteUnsaved(copy),
                      ),
                    ),
                ],
                const SizedBox(height: 32),
                Text(
                  _storage.ownsProjects
                      ? texts.yourProjects
                      : texts.recentProjects,
                  style: headings,
                ),
                if (recent.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(texts.noProjects),
                  ),
                for (final item in recent)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.grid_on),
                    title: Text(item.title),
                    subtitle: _storage.ownsProjects ? null : Text(item.path),
                    trailing: IconButton(
                      icon: Icon(
                        _storage.ownsProjects
                            ? Icons.delete_outline
                            : Icons.close,
                      ),
                      tooltip: _storage.ownsProjects
                          ? texts.deleteNamed(item.title)
                          : texts.removeFromList,
                      onPressed: _opening ? null : () => _remove(item),
                    ),
                    onTap: () =>
                        _open(() => openRecent(context, _storage, item.path)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _when(DateTime time) {
    final words = MaterialLocalizations.of(context);
    return '${words.formatMediumDate(time)}, '
        '${words.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
  }

  void _showAbout(BuildContext context) => showAboutDialog(
    context: context,
    applicationName: appName,
    applicationLegalese: texts.legalese,
    children: [
      const SizedBox(height: 16),
      Text(texts.credits(appName)),
      const SizedBox(height: 8),
      for (final (label, url) in [
        (texts.website, websiteUrl),
        (texts.privacyPolicy, privacyUrl),
        (texts.sourceCode, sourceUrl),
      ])
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => unawaited(
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
            child: Text(label),
          ),
        ),
    ],
  );
}
