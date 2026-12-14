import 'dart:io';

import 'package:flutter/services.dart';

/// The original Xiph RNNoise weights, converted to FFmpeg's arnndn format.
class NeuralDenoise {
  static const asset = 'assets/offline_ai/xiph-rnnoise-v0.1.rnnn';

  static Future<String> stage(Directory work) async {
    final data = await rootBundle.load(asset);
    final file = File('${work.path}/voice_cleaner.rnnn');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return file.path;
  }

  static String filter(String? model, double strength) {
    if (model == null) {
      throw const FormatException(
        'The voice-cleanup model could not be loaded.',
      );
    }
    final escaped = model.replaceAll('\\', '/').replaceAll(':', r'\:');
    return "arnndn=m='$escaped':mix=$strength";
  }
}
