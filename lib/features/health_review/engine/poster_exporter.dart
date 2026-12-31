import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Captures any poster widget wrapped in a [RepaintBoundary] into a crisp high-DPI PNG
/// and saves/downloads it on Android, Windows, and Flutter Web (zero `dart:io`).
Future<String?> exportPosterPng({
  required GlobalKey boundaryKey,
  required String fileName,
  double pixelRatio = 3.0,
  bool Function()? canExport,
}) async {
  final renderObj = boundaryKey.currentContext?.findRenderObject();
  if (renderObj is! RenderRepaintBoundary) return null;
  final image = await renderObj.toImage(pixelRatio: pixelRatio);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (byteData == null || canExport?.call() == false) return null;
  final bytes = byteData.buffer.asUint8List();
  final uri = await FilePicker.saveFile(dialogTitle: 'Save Health Review Poster', fileName: fileName, bytes: bytes, mimeType: 'image/png');
  return uri?.toString();
}
