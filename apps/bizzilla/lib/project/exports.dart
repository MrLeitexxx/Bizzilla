import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show Chart, encodeOxs;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show OnProgress, RgbImage;
import 'package:url_launcher/url_launcher.dart';

import '../l10n/texts.dart';
import '../export/pattern_pdf.dart';
import '../export/pdf_options.dart';
import '../widgets/detail_painter.dart';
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
  final bytes = await withProgress(context, texts.makingPdf, (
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
        options.includePhoto && !session.project.isBlank ? session.photo : null,
        finishedSize,
        texts,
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
  AppLocalizations language,
) => (progress) {
  texts = language;
  return makePdf(
    chart,
    options,
    fonts,
    photo: photo,
    finishedSize: finishedSize,
    onProgress: progress,
  );
};

/// Saves the picture of [image]. A pattern has one pixel for each stitch, so
/// [enlarge] makes it larger, to look good in other programs.
Future<bool> savePicture(
  BuildContext context,
  ProjectSession session,
  ProjectImage image, {
  bool enlarge = true,
}) => _save(context, session.project.title, 'png', () async {
  var picture = await session.pictureOf(image);
  if (image.pattern != null) {
    final details = DetailPainter.ofImage(image);
    if (enlarge || details != null) {
      picture = await enlarged(
        picture,
        details: details,
        size: enlarge ? 2000 : 1,
      );
    }
  }
  final data = await picture.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
});

/// [picture] with every pixel as a square, about [size] pixels in all, and
/// with [details] in it.
Future<ui.Image> enlarged(
  ui.Image picture, {
  DetailPainter? details,
  int size = 2000,
}) async {
  final scale = (size / max(picture.width, picture.height)).ceil().clamp(1, 20);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(scale.toDouble())
    ..drawImage(picture, Offset.zero, Paint());
  details?.paint(
    canvas,
    Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
    // One pixel for each stitch leaves no room for thicker lines.
    max(scale.toDouble(), 6),
  );
  final drawing = recorder.endRecording();
  try {
    return await drawing.toImage(picture.width * scale, picture.height * scale);
  } finally {
    drawing.dispose();
  }
}

/// Saves the pattern for other cross stitch programs.
Future<bool> saveOxs(
  BuildContext context,
  ProjectSession session,
  Chart chart,
) => saveChartAsOxs(context, chart.copyWith(title: session.project.title));

/// Saves [chart] as a file with the name that is its title.
Future<bool> saveChartAsOxs(BuildContext context, Chart chart) => _save(
  context,
  chart.title,
  'oxs',
  () => runInBackground(_encodingOxs(chart)),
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
  }, open: () => _openAction(saved!));
}

/// Offers to open the file, where that is possible.
VoidCallback? _openAction(Uri file) =>
    Platform.isWindows && file.isScheme('file')
    ? () => unawaited(launchUrl(file))
    : null;
