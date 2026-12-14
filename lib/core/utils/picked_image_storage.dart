import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Copies an image chosen with the system picker into the app's documents
/// directory so it keeps working after the picker's cache is cleared.
///
/// Returns [sourcePath] unchanged when the documents directory is unavailable
/// or the copy fails, so the caller always gets a path it can display.
Future<String> persistPickedImage(
  String sourcePath, {
  required String prefix,
  String? originalName,
}) async {
  final Directory directory;
  try {
    directory = await getApplicationDocumentsDirectory();
  } on Object catch (error) {
    debugPrint('Documents directory unavailable: $error');
    return sourcePath;
  }

  try {
    final String extension = imageExtension(originalName ?? sourcePath);
    final File saved = await File(sourcePath).copy(
      '${directory.path}${Platform.pathSeparator}'
      '$prefix${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    return saved.path;
  } on Object catch (error) {
    debugPrint('Image copy failed, using picker file: $error');
    return sourcePath;
  }
}

/// Keeps only extensions the app can render, defaulting to `.jpg`.
String imageExtension(String name) {
  final int dot = name.lastIndexOf('.');
  final String extension = dot >= 0 ? name.substring(dot).toLowerCase() : '';
  return RegExp(r'^\.(png|jpe?g|webp)$').hasMatch(extension)
      ? extension
      : '.jpg';
}
