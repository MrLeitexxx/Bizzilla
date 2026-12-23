import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show Chart, encodeOxs;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show OnProgress, RgbImage;

import '../export/pattern_pdf.dart';
import '../export/pdf_options.dart';
import '../widgets/dialogs.dart';
import 'background.dart';
import 'files.dart';
import 'session.dart';
import 'storage.dart';

/// Makes the PDF and asks where to save it.
Future<bool> savePdf(
  BuildContext context,
  ProjectSession session,
  Chart chart,
  PdfOptions options,
  String finishedSize,
) async {
  final bytes = await withProgress(context, 'Making the PDF', (
    progress,
    canceller,
  ) async {
    final fonts = (
      text: await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
      symbols: await rootBundle.load('assets/fonts/BizzillaSymbols.ttf'),
    );
    return runInBackground(
      _makingPdf(
        chart,
        options,
        fonts,
        options.includePhoto ? session.photo : null,
        finishedSize,
      ),
      onProgress: progress,
      canceller: canceller,
    );
  });
  if (bytes == null || !context.mounted) return false;
  return _save(context, options.title, 'pdf', () async => bytes);
}

Future<Uint8List> Function(OnProgress) _makingPdf(
  Chart chart,
  PdfOptions options,
  PdfFonts fonts,
  RgbImage? photo,
  String finishedSize,
) =>
    (progress) => makePdf(
      chart,
      options,
      fonts,
      photo: photo,
      finishedSize: finishedSize,
      onProgress: progress,
    );

/// Saves a picture with one pixel for each stitch.
Future<bool> savePicture(
  BuildContext context,
  ProjectSession session,
  ProjectImage image,
) => _save(context, session.project.title, 'png', () async {
  final picture = await session.pictureOf(image);
  final data = await picture.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
});

/// Saves the pattern for other cross stitch programs.
Future<bool> saveOxs(
  BuildContext context,
  ProjectSession session,
  Chart chart,
) => _save(
  context,
  session.project.title,
  'oxs',
  () => runInBackground(
    _encodingOxs(chart.copyWith(title: session.project.title)),
  ),
);

Uint8List Function(OnProgress) _encodingOxs(Chart chart) =>
    (_) => encodeOxs(chart);

Future<bool> _save(
  BuildContext context,
  String title,
  String extension,
  Future<Uint8List> Function() encode,
) {
  Uri? saved;
  return reportSaving(context, () async {
    saved = await FilePicker.saveFile(
      fileName: '${fileNameFor(title)}.$extension',
      bytes: await encode(),
      windowsOptions: WindowsOptions(saveExtensions: [extension]),
    );
    return saved != null;
  }, action: () => _openAction(saved!));
}

/// Offers to open the file, where that is possible.
SnackBarAction? _openAction(Uri file) =>
    Platform.isWindows && file.isScheme('file')
    ? SnackBarAction(
        label: 'Open',
        onPressed: () => unawaited(
          Process.start('rundll32', [
            'url.dll,FileProtocolHandler',
            file.toFilePath(),
          ]),
        ),
      )
    : null;
