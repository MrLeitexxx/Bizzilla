import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../backup/backup.dart';
import '../backup/drive.dart';
import '../project/files.dart';
import '../project/session.dart';
import '../project/storage.dart';
import '../saving/autosave.dart';
import '../widgets/dialogs.dart';
import 'backup_screen.dart';
import 'project_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage, this.backup});

  final Storage storage;
  final Backup? backup;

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
        title: 'Delete “${project.title}”?',
        message:
            'This deletes the project from this device. Copies elsewhere, '
            'such as backups in Google Drive, stay.',
        action: 'Delete',
      );
      if (!delete) return;
    }
    try {
      await _storage.remove(project.path);
    } on FileSystemException catch (error) {
      if (!mounted) return;
      await showMessage(
        context,
        'The project isn’t deleted',
        error.osError?.message ?? error.message,
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _deleteUnsaved(UnsavedProject copy) async {
    final delete = await confirm(
      context,
      title: 'Delete the unsaved work?',
      message: copy.savedPath == null
          ? 'This project was never saved, so all of it will be lost.'
          : 'The project itself stays as it was last saved.',
      action: 'Delete',
    );
    if (!delete) return;
    await _storage.autosave.discard(copy.id);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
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
                tooltip: 'Backup',
                onPressed: _opening ? null : () => _openBackups(backup),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About $appName',
            onPressed: () => _showAbout(context),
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
                  'Turn your photos into cross stitch patterns',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('New from a photo'),
                      onPressed: _opening
                          ? null
                          : () => _open(() => openPhoto(context, _storage)),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Open a project'),
                      onPressed: _opening
                          ? null
                          : () => _open(() => openProject(context, _storage)),
                    ),
                  ],
                ),
                if (_unsaved.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  Text('Unsaved work', style: headings),
                  for (final copy in _unsaved)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history),
                      title: Text(
                        copy.savedPath == null
                            ? 'Project that was never saved'
                            : titleOf(copy.savedPath!),
                      ),
                      subtitle: Text('Last changed ${_when(copy.time)}'),
                      onTap: () =>
                          _open(() => openUnsaved(context, _storage, copy)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete the unsaved work',
                        onPressed: () => _deleteUnsaved(copy),
                      ),
                    ),
                ],
                const SizedBox(height: 32),
                Text(
                  _storage.ownsProjects ? 'Your projects' : 'Recent projects',
                  style: headings,
                ),
                if (recent.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Projects appear here once you save them.'),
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
                          ? 'Delete ${item.title}'
                          : 'Remove from this list',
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
    applicationLegalese:
        '© 2026 Leitex and contributors\n'
        'Free software under the GNU GPL, version 3 or later. '
        'It comes with no warranty.',
    children: const [
      SizedBox(height: 16),
      Text(
        'A modern remake of Cstitch by Tom Klein, with contributions by '
        'Simon Norberg and Michele Marino. $appName is a separate project '
        'and is not endorsed by them.',
      ),
    ],
  );
}
