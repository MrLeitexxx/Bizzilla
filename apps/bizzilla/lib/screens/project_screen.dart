import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../project/files.dart';
import '../project/session.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart' show isLowScreen;
import 'colors_screen.dart';
import 'compare_screen.dart';
import 'edit_screen.dart';

enum _MenuItem { saveAs, saveCopy, rename, information }

/// The open project, with a tab for each stage.
class ProjectScreen extends StatefulWidget {
  const ProjectScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late final AppLifecycleListener _lifecycle;
  late int _stage = _session.project.versions.isEmpty ? 0 : 1;
  bool _saving = false;
  bool _asking = false;

  ProjectSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _session.storage.autosave.flush,
      onExitRequested: () async =>
          await _mayClose() ? AppExitResponse.exit : AppExitResponse.cancel,
    );
    _session.storage.onAutosaveError = (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The automatic copy couldn’t be written. '
            'Please save the project yourself.',
          ),
        ),
      );
    };
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _session.storage.onAutosaveError = null;
    _session.dispose();
    super.dispose();
  }

  Future<bool> _save([
    Future<bool> Function(BuildContext, ProjectSession) how = save,
  ]) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      return await how(context, _session);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Asks what to do with changes that aren't saved.
  Future<bool> _mayClose() async {
    if (_asking) return false;
    if (!_session.hasChanges) return true;
    _asking = true;
    try {
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Save the changes?'),
          content: Text(
            '“${_session.project.title}” has changes that aren’t saved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Don’t save'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (save == null || !mounted) return false;
      if (save) return await _save() && !_session.hasChanges;
      await _session.storage.autosave.discard(_session.project.id);
      return true;
    } finally {
      _asking = false;
    }
  }

  void _goTo(int stage) => setState(() => _stage = stage);

  Future<void> _close() async {
    if (await _mayClose() && mounted) Navigator.pop(context);
  }

  Future<void> _choose(_MenuItem item) async {
    switch (item) {
      case _MenuItem.saveAs:
        await _save(saveAs);
      case _MenuItem.saveCopy:
        await _save(saveCopy);
      case _MenuItem.rename:
        final title = await askForName(
          context,
          title: 'Rename the project',
          initial: _session.project.title,
          action: 'Rename',
        );
        if (title != null) _session.rename(title);
      case _MenuItem.information:
        final project = _session.project;
        await showMessage(
          context,
          'About this photo',
          [
            if (project.photoName.isNotEmpty) 'File: ${project.photoName}',
            'Size: ${project.photoWidth} × ${project.photoHeight} pixels',
            'Colours: ${_session.photo.countColors()}',
            'File size: ${(project.photoFile.length / 1024).ceil()} KB',
          ].join('\n'),
        );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _session,
    builder: (context, _) {
      final ownsProjects = _session.storage.ownsProjects;
      final low = isLowScreen(context);
      return PopScope(
        canPop: !_session.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_close());
        },
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyS, control: true):
                _save,
            if (_stage == 2) ...editShortcuts(_session),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  '${_session.project.title}${_session.hasChanges ? ' •' : ''}',
                  semanticsLabel: _session.hasChanges
                      ? '${_session.project.title}, not saved'
                      : null,
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.save_outlined),
                    tooltip: 'Save',
                    onPressed: _saving ? null : _save,
                  ),
                  PopupMenuButton<_MenuItem>(
                    tooltip: 'More',
                    onSelected: _choose,
                    itemBuilder: (_) => [
                      if (!ownsProjects)
                        const PopupMenuItem(
                          value: _MenuItem.saveAs,
                          child: Text('Save as…'),
                        ),
                      const PopupMenuItem(
                        value: _MenuItem.saveCopy,
                        child: Text('Save a copy…'),
                      ),
                      const PopupMenuItem(
                        value: _MenuItem.rename,
                        child: Text('Rename…'),
                      ),
                      const PopupMenuItem(
                        value: _MenuItem.information,
                        child: Text('About this photo'),
                      ),
                    ],
                  ),
                ],
              ),
              body: SafeArea(
                child: Row(
                  children: [
                    if (low)
                      NavigationRail(
                        labelType: NavigationRailLabelType.all,
                        selectedIndex: _stage,
                        onDestinationSelected: _goTo,
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.palette_outlined),
                            label: Text('Colours'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.compare),
                            label: Text('Compare'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.edit_outlined),
                            label: Text('Edit'),
                          ),
                        ],
                      ),
                    Expanded(
                      child: switch (_stage) {
                        0 => ColorsScreen(_session, onCreated: () => _goTo(1)),
                        1 => CompareScreen(_session),
                        _ => EditScreen(_session),
                      },
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: low
                  ? null
                  : NavigationBar(
                      height: 64,
                      selectedIndex: _stage,
                      onDestinationSelected: _goTo,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.palette_outlined),
                          label: 'Colours',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.compare),
                          label: 'Compare',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.edit_outlined),
                          label: 'Edit',
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );
}
