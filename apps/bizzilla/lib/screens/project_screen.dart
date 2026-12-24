import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show ColorUse;

import '../l10n/texts.dart';
import '../project/exports.dart';
import '../project/files.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/color_names.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart' show isLowScreen;
import '../widgets/stage.dart';
import 'adjust_screen.dart';
import 'colors_screen.dart';
import 'compare_screen.dart';
import 'edit_screen.dart';
import 'help_screen.dart';
import 'pattern_screen.dart';

List<(IconData, String)> get _stages => [
  (Icons.palette_outlined, texts.stageColors),
  (Icons.compare, texts.stageCompare),
  (Icons.edit_outlined, texts.stageEdit),
  (Icons.grid_on, texts.stagePattern),
];

enum _MenuItem { saveAs, saveCopy, savePicture, rename, information }

/// The open project, with a tab for each stage.
class ProjectScreen extends StatefulWidget {
  const ProjectScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  late final AppLifecycleListener _lifecycle;
  late int _stage = _isBlank
      ? 2
      : _session.project.versions.isEmpty
      ? 0
      : 1;

  /// Without a photo, there are no colours to choose and nothing to compare.
  bool get _isBlank => _session.project.isBlank;
  int get _firstStage => _isBlank ? 2 : 0;
  Stage _controls = Stage();
  bool _saving = false;
  bool _asking = false;
  bool _adjusting = false;

  /// Another one takes its place when the user adjusts the photo.
  late ProjectSession _session = widget.session;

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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(texts.autosaveFailed)));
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
    _putDown();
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
    _putDown();
    if (!_session.hasChanges) return true;
    _asking = true;
    try {
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(texts.saveChangesQuestion),
          content: Text(texts.hasUnsavedChanges(_session.project.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(texts.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(texts.dontSave),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(texts.save),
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

  /// Stitches that the user is still moving belong to the pattern too.
  void _putDown() => _session.tools.area.place();

  void _goTo(int stage) {
    if (stage == _stage || stage < _firstStage || !_isOpen(stage)) return;
    if (stage == 2) _session.openedEdit();
    _putDown();
    setState(() {
      _stage = stage;
      _controls = Stage();
    });
  }

  /// Whether the user can go to [stage]. The current one stays open, even if
  /// the user deletes what it needs.
  bool _isOpen(int stage) => stage < _session.openSteps || stage == _stage;

  /// Says what to do before [stage] can be opened, or null if it can be.
  String? _toDoFirst(int stage) {
    if (_isOpen(stage)) return null;
    return switch (_session.openSteps) {
      1 => texts.colorsFirst,
      2 => texts.patternFirst,
      _ => _isBlank ? texts.drawFirst : texts.editFirst,
    };
  }

  Future<void> _adjustPhoto() async {
    if (_adjusting) return;
    _adjusting = true;
    try {
      await _adjust();
    } finally {
      _adjusting = false;
    }
  }

  Future<void> _adjust() async {
    final old = _session;
    final startsNew = old.project.versions.isNotEmpty;
    if (startsNew &&
        !await confirm(
          context,
          title: texts.newProjectQuestion,
          message: texts.newProjectMessage,
          action: texts.continueAction,
        )) {
      return;
    }
    final (original, picture) = await old.photoToAdjust();
    if (!mounted) return;
    final adjustment = await showAdjustScreen(context, picture, old.adjustment);
    if (adjustment == null || adjustment == old.adjustment || !mounted) return;
    if (startsNew && !await _mayClose() || !mounted) return;
    final adjusted = await withProgress(
      context,
      texts.adjustingPhoto,
      (progress, canceller) => old.adjusted(
        original,
        adjustment,
        onProgress: progress,
        canceller: canceller,
      ),
    );
    if (adjusted == null) return;
    if (!mounted) return adjusted.dispose();
    setState(() {
      _session = adjusted;
      _stage = 0;
      _controls = Stage();
    });
    // The screen still listens to the old one until it has been drawn again.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _showHelp() =>
      unawaited(showHelp(context, HelpTopic.values[_stage + 1]));

  Map<ShortcutActivator, VoidCallback> get _shortcuts => {
    const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
    if (!_session.storage.ownsProjects)
      const SingleActivator(
        LogicalKeyboardKey.keyS,
        control: true,
        shift: true,
      ): () =>
          _choose(_MenuItem.saveAs),
    const SingleActivator(LogicalKeyboardKey.keyI, control: true): () =>
        _choose(_MenuItem.information),
    const SingleActivator(LogicalKeyboardKey.f1): _showHelp,
    for (final (stage, key) in const [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
    ].indexed)
      SingleActivator(key, control: true): () => _goTo(stage + _firstStage),
    ..._controls.shortcuts,
    if (_stage == 2) ...editShortcuts(_session),
    if (_stage == 3) ...patternShortcuts(_session),
  };

  Future<void> _close() async {
    if (await _mayClose() && mounted) Navigator.pop(context);
  }

  Future<void> _choose(_MenuItem item) async {
    switch (item) {
      case _MenuItem.saveAs:
        await _save(saveAs);
      case _MenuItem.saveCopy:
        await _save(saveCopy);
      case _MenuItem.savePicture:
        final image = _controls.image;
        if (image != null) await savePicture(context, _session, image);
      case _MenuItem.rename:
        final title = await askForName(
          context,
          title: texts.renameProject,
          initial: _session.project.title,
          action: texts.rename,
        );
        if (title != null) _session.rename(title);
      case _MenuItem.information:
        final project = _session.project;
        await showMessage(
          context,
          texts.information,
          [
            if (!_isBlank) ...[
              if (project.photoName.isNotEmpty)
                texts.infoFile(project.photoName),
              texts.infoSize(project.photoWidth, project.photoHeight),
              texts.infoColors(_session.photo.countColors()),
              texts.infoFileSize(
                '${(project.photoFile.length / 1024).ceil()} KB',
              ),
            ],
            ..._aboutShown(),
          ].join('\n').trim(),
        );
    }
  }

  /// Describes the version on screen.
  List<String> _aboutShown() {
    final image = _controls.image;
    if (image == null || image == ProjectImage.photo) return const [];
    final lines = ['', texts.infoShown(image.label)];
    final pattern = image.pattern;
    if (pattern == null) return lines;
    final chart = image.finished?.chart ?? _session.draftOf(pattern);
    final uses = chart.countUses().skip(1);
    return [
      ...lines,
      texts.squaresAndStitches(
        chart.width,
        chart.height,
        describeUse(uses.fold(ColorUse(), (total, use) => total..add(use))),
      ),
      texts.colorCount(chart.palette.length),
      describeOnFabric(
        _session.storage,
        StitchedSize(chart.width, chart.height),
        image.finished?.chart.fabric.countPerInch.toDouble(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _session,
    builder: (context, _) {
      final ownsProjects = _session.storage.ownsProjects;
      final low = isLowScreen(context);
      // Another language needs other texts.
      Localizations.localeOf(context);
      return PopScope(
        canPop: !_session.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_close());
        },
        child: CallbackShortcuts(
          bindings: _shortcuts,
          child: Focus(
            autofocus: true,
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  '${_session.project.title}${_session.hasChanges ? ' •' : ''}',
                  semanticsLabel: _session.hasChanges
                      ? texts.titleNotSaved(_session.project.title)
                      : null,
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.save_outlined),
                    tooltip: texts.save,
                    onPressed: _saving ? null : _save,
                  ),
                  IconButton(
                    icon: const Icon(Icons.help_outline),
                    tooltip: texts.helpFor,
                    onPressed: _showHelp,
                  ),
                  PopupMenuButton<_MenuItem>(
                    tooltip: texts.more,
                    onSelected: _choose,
                    itemBuilder: (_) => [
                      if (!ownsProjects)
                        PopupMenuItem(
                          value: _MenuItem.saveAs,
                          child: Text(texts.saveAs),
                        ),
                      PopupMenuItem(
                        value: _MenuItem.saveCopy,
                        child: Text(texts.saveCopy),
                      ),
                      PopupMenuItem(
                        value: _MenuItem.savePicture,
                        child: Text(texts.savePictureMenu),
                      ),
                      PopupMenuItem(
                        value: _MenuItem.rename,
                        child: Text(texts.renameMenu),
                      ),
                      PopupMenuItem(
                        value: _MenuItem.information,
                        child: Text(texts.information),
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
                        scrollable: true,
                        labelType: NavigationRailLabelType.all,
                        selectedIndex: _stage - _firstStage,
                        onDestinationSelected: (i) => _goTo(i + _firstStage),
                        destinations: [
                          for (final (i, (icon, label)) in _stages.indexed)
                            if (i >= _firstStage)
                              NavigationRailDestination(
                                disabled: !_isOpen(i),
                                icon: Icon(icon),
                                label: Text(label),
                              ),
                        ],
                      ),
                    Expanded(
                      child: switch (_stage) {
                        0 => ColorsScreen(
                          key: ObjectKey(_session),
                          _session,
                          _controls,
                          onAdjust: _adjustPhoto,
                          onCreated: () => _goTo(1),
                        ),
                        1 => CompareScreen(_session, _controls),
                        2 => EditScreen(_session, _controls),
                        _ => PatternScreen(_session, _controls),
                      },
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: low
                  ? null
                  : NavigationBar(
                      height: 64,
                      selectedIndex: _stage - _firstStage,
                      onDestinationSelected: (i) => _goTo(i + _firstStage),
                      destinations: [
                        for (final (i, (icon, label)) in _stages.indexed)
                          if (i >= _firstStage)
                            NavigationDestination(
                              enabled: _isOpen(i),
                              tooltip: _toDoFirst(i),
                              icon: Icon(icon),
                              label: label,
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
