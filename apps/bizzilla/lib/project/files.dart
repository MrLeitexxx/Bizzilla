import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart'
    show Piece, RgbImage, editorFromChart;

import '../l10n/texts.dart';
import '../backup/backup.dart';
import '../backup/drive.dart';
import '../backup/google_auth.dart' show BackupException;
import '../lettering/device_fonts.dart';
import '../photo.dart';
import '../saving/autosave.dart';
import '../saving/safe_file.dart';
import '../widgets/dialogs.dart';
import 'session.dart';
import 'storage.dart';

/// Asks for a photo and starts a project with it. Returns null if the user
/// cancels or it can't be read.
Future<ProjectSession?> openPhoto(BuildContext context, Storage storage) =>
    _open(
      context,
      pick: () => FilePicker.pickFile(type: FileType.image),
      problem: _notAPhoto,
      open: (file) async => ProjectSession.fromPhoto(
        await file.readAsBytes(),
        file.name,
        storage,
      ),
    );

/// Asks for a Bizzilla or Cstitch project, or an OXS file, and opens it.
Future<ProjectSession?> openProject(BuildContext context, Storage storage) =>
    _open(
      context,
      // Android doesn't know these types, and would show no files at all.
      pick: () => Platform.isAndroid
          ? FilePicker.pickFile()
          : FilePicker.pickFile(
              type: FileType.custom,
              allowedExtensions: const [projectFileExtension, 'oxs', 'xst'],
            ),
      problem: _notAProject,
      open: (file) async {
        if (file.name.toLowerCase().endsWith('.oxs')) await _checkSize(file);
        final bytes = await file.readAsBytes();
        if (!context.mounted) return null;
        return _openBytes(
          context,
          storage,
          bytes,
          file.name,
          savedPath: storage.ownsProjects ? null : file.path,
        );
      },
    );

/// Before reading an OXS file, because a phone may not have enough memory.
Future<void> _checkSize(PlatformFile file) async {
  if ((await file.length() ?? 0) > maxOxsBytes) throw const TooLargeException();
}

/// Asks for an OXS file to use as a motif, and returns its name and stitches.
/// Returns null if the user cancels or it can't be read.
Future<(String, Piece)?> pickMotif(BuildContext context) =>
    guard(context, texts.notAMotif, () async {
      final file = await (Platform.isAndroid
          ? FilePicker.pickFile()
          : FilePicker.pickFile(
              type: FileType.custom,
              allowedExtensions: const ['oxs'],
            ));
      if (file == null) return null;
      await _checkSize(file);
      final (chart, leftOut) = await readOxs(await file.readAsBytes());
      final piece = Piece.whole(editorFromChart(chart).pattern).trimmed();
      if (piece == null) throw const FormatException('No stitches');
      if (context.mounted) await _tellLeftOut(context, leftOut);
      return (chart.title.isEmpty ? titleOf(file.name) : chart.title, piece);
    });

/// Asks for a font file, and keeps it with [fonts]. Returns null if the user
/// cancels or it can't be read.
Future<DeviceFont?> pickFont(BuildContext context, DeviceFonts fonts) =>
    guard(context, texts.notAFont, () async {
      final file = await (Platform.isAndroid
          ? FilePicker.pickFile()
          : FilePicker.pickFile(
              type: FileType.custom,
              allowedExtensions: const ['ttf', 'otf', 'ttc'],
            ));
      if (file == null) return null;
      if ((await file.length() ?? 0) > 1 << 26) {
        throw const FormatException('Too long');
      }
      return fonts.add(await file.readAsBytes());
    });

/// Opens a project from the list of recent ones.
Future<ProjectSession?> openRecent(
  BuildContext context,
  Storage storage,
  String path,
) => guard(context, _notAProject, () async {
  final bytes = await File(path).readAsBytes();
  if (!context.mounted) return null;
  return _openBytes(context, storage, bytes, path, savedPath: path);
});

/// Opens work that wasn't saved when the app last closed.
Future<ProjectSession?> openUnsaved(
  BuildContext context,
  Storage storage,
  UnsavedProject copy,
) => guard(context, _notAProject, () async {
  final bytes = await copy.file.readAsBytes();
  if (!context.mounted) return null;
  return withProgress(
    context,
    texts.openingProject,
    (progress, canceller) => ProjectSession.fromProject(
      bytes,
      copy.file.path,
      storage,
      savedPath: copy.savedPath,
      hasChanges: true,
      canceller: canceller,
    ),
    describeError: (error) => _describe(error, _notAProject),
  );
});

/// Opens a backup from Google Drive as a copy. It isn't saved on this device
/// until the user does so, and then as a new file.
Future<ProjectSession?> openBackup(
  BuildContext context,
  Storage storage,
  Backup backup,
  DriveBackup chosen,
) async {
  // The copy's automatic saves would replace the unsaved work.
  final unsaved = await storage.autosave.find();
  if (!context.mounted) return null;
  if (unsaved.any((copy) => copy.id == chosen.projectId)) {
    await showMessage(
      context,
      texts.thereIsUnsavedWork,
      texts.backupHasUnsaved,
    );
    return null;
  }
  return withProgress(
    context,
    texts.gettingBackup,
    (progress, canceller) async {
      final bytes = await canceller.stops(backup.download(chosen));
      return ProjectSession.fromProject(
        bytes,
        chosen.title,
        storage,
        hasChanges: true,
        canceller: canceller,
      );
    },
    describeError: (error) => error is BackupException
        ? error.message
        : _describe(error, _notAProject),
  );
}

String get _notAPhoto => texts.notAPhoto;
String get _notAProject => texts.notAProject;

Future<ProjectSession?> _openBytes(
  BuildContext context,
  Storage storage,
  Uint8List bytes,
  String name, {
  String? savedPath,
}) async {
  final session = await withProgress(
    context,
    texts.openingProject,
    (progress, canceller) => ProjectSession.fromProject(
      bytes,
      name,
      storage,
      savedPath: savedPath,
      onProgress: progress,
      canceller: canceller,
    ),
    describeError: (error) => _describe(error, _notAProject),
  );
  if (session == null) return null;
  if (session.photoDiffers && context.mounted) {
    await showMessage(context, texts.photoDiffersTitle, texts.photoDiffers);
  }
  if (context.mounted) await _tellLeftOut(context, session.leftOut);
  if (session.savedPath case final path?) {
    await storage.addRecent(path, session.project.title);
  }

  // Changes to this project would replace the automatic copy, so first ask
  // whether the user still wants it.
  final unsaved = (await storage.autosave.find())
      .where((copy) => copy.id == session.project.id)
      .firstOrNull;
  if (unsaved == null || !context.mounted) return session;
  final useCopy = await confirm(
    context,
    title: texts.continueQuestion,
    message: texts.continueMessage,
    action: texts.continueWithChanges,
    otherwise: texts.openAsSaved,
  );
  if (!useCopy || !context.mounted) return session;
  return openUnsaved(context, storage, unsaved);
}

Future<ProjectSession?> _open(
  BuildContext context, {
  required Future<PlatformFile?> Function() pick,
  required Future<ProjectSession?> Function(PlatformFile file) open,
  required String problem,
}) => guard(context, problem, () async {
  final file = await pick();
  return file == null ? null : open(file);
});

/// Runs [action], and tells the user if it fails.
Future<T?> guard<T extends Object>(
  BuildContext context,
  String problem,
  Future<T?> Function() action,
) async {
  try {
    return await action();
  } catch (error) {
    if (context.mounted) {
      await showMessage(context, texts.cantOpen, _describe(error, problem));
    }
    return null;
  }
}

Future<void> _tellLeftOut(
  BuildContext context,
  Map<OxsLeftOut, int> leftOut,
) async {
  if (leftOut.isEmpty) return;
  await showMessage(
    context,
    texts.leftOutTitle,
    texts.leftOutMessage(
      [
        for (final MapEntry(key: kind, value: count) in leftOut.entries)
          '• ${_describeLeftOut(kind, count)}',
      ].join('\n'),
    ),
  );
}

String _describeLeftOut(OxsLeftOut kind, int count) => switch (kind) {
  OxsLeftOut.otherStitches => texts.leftOutOther(count),
  OxsLeftOut.outside => texts.leftOutOutside(count),
  OxsLeftOut.notes => texts.leftOutNotes(count),
  OxsLeftOut.doneMarks => texts.leftOutMarks(count),
  OxsLeftOut.asBackstitch => texts.leftOutAsBackstitch(count),
};

String _describe(Object error, String problem) => switch (error) {
  NewerFormatException() => texts.newerFormat,
  TooLargeException() => texts.patternTooLarge,
  FileSystemException(:final osError) =>
    texts.cantRead(osError?.message ?? '').trim(),
  _ => problem,
};

/// Saves the project where it was last saved, or asks if it never was.
/// Returns whether it was saved.
Future<bool> save(BuildContext context, ProjectSession session) async {
  final storage = session.storage;
  var path = session.savedPath;
  if (path == null) {
    if (!storage.ownsProjects) return saveAs(context, session);
    final title = await askForName(
      context,
      title: texts.saveProject,
      initial: session.project.title,
      action: texts.save,
    );
    if (title == null || !context.mounted) return false;
    if (title != session.project.title) session.rename(title);
  }
  if (!context.mounted) return false;
  return reportSaving(context, () async {
    final target = path ??= await storage.newProjectPath(session.project.title);
    final encoded = await session.encode();
    await writeSafely(target, encoded.bytes);
    await session.markSaved(target, encoded);
    return true;
  });
}

/// Asks where to save the project, and from then on saves it there.
Future<bool> saveAs(BuildContext context, ProjectSession session) =>
    reportSaving(context, () async {
      final path = await _saveWithPicker(session);
      if (path == null) return false;
      // The file's name becomes the project's name.
      final title = titleOf(path);
      if (title != session.project.title) session.rename(title);
      final encoded = await session.encode();
      await writeSafely(path, encoded.bytes);
      await session.markSaved(path, encoded);
      return true;
    });

/// Saves a copy somewhere else. The project itself stays where it is.
Future<bool> saveCopy(BuildContext context, ProjectSession session) =>
    reportSaving(
      context,
      () async => await _saveWithPicker(session) != null,
      message: texts.copySaved,
    );

Future<String?> _saveWithPicker(ProjectSession session) async {
  final uri = await FilePicker.saveFile(
    fileName: '${fileNameFor(session.project.title)}.$projectFileExtension',
    bytes: (await session.encode()).bytes,
    windowsOptions: const WindowsOptions(
      saveExtensions: [projectFileExtension],
    ),
  );
  if (uri == null) return null;
  return uri.isScheme('file') ? uri.toFilePath() : uri.toString();
}

/// Saves with [save], and tells the user whether that worked.
Future<bool> reportSaving(
  BuildContext context,
  Future<bool> Function() save, {
  String? message,
  VoidCallback? Function()? open,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final saved = await save();
    if (saved) {
      showNotice(messenger, message ?? texts.saved, onOpen: open?.call());
    }
    return saved;
  } catch (error) {
    if (context.mounted) {
      await showMessage(
        context,
        texts.notSaved,
        error is FileSystemException
            ? texts.cantWrite(error.osError?.message ?? '')
            : '$error',
      );
    }
    return false;
  }
}

/// Asks for a picture to choose colours from.
Future<RgbImage?> pickPicture(BuildContext context) =>
    guard(context, _notAPhoto, () async {
      final file = await FilePicker.pickFile(type: FileType.image);
      return file == null ? null : decodePhoto(await file.readAsBytes());
    });
