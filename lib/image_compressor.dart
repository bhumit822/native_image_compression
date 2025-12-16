import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class ImageCompressor {
  static const _channel = MethodChannel('image_compressor');

  static Future<File> compress(
    File input, {
    int maxDimension = 2048,
    double quality = 0.75,
  }) async {
    final dir = await getTemporaryDirectory();
    final outputPath =
        '${dir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await _channel.invokeMethod('compressImage', {
      'input': input.path,
      'output': outputPath,
      'maxDimension': maxDimension.toDouble(),
      'quality': quality,
    });

    return File(outputPath);
  }

  static Future<File> compressToHEIF(
    File input, {
    int maxDimension = 3500,
    double quality = 0.90,
  }) async {
    final dir = await getTemporaryDirectory();
    final outputPath =
        '${dir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.heic';

    await _channel.invokeMethod('compressImageToHEIF', {
      'input': input.path,
      'output': outputPath,
      'maxDimension': maxDimension.toDouble(),
      'quality': quality,
    });

    return File(outputPath);
  }
}
