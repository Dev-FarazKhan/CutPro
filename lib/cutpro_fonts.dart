import 'dart:io';

import 'package:flutter/services.dart';

class CutProFonts {
  static final _loaded = <(String, String), Future<void>>{};

  static Future<void> load(String family, String path) async {
    if (path.isEmpty) return;
    final key = (family, path);
    try {
      await _loaded.putIfAbsent(key, () async {
        final file = File(path);
        final length = await file.length();
        if (length < 12 || length > 20 * 1024 * 1024) {
          throw const FormatException('Unsupported font size.');
        }
        final bytes = await file.readAsBytes();
        final data = ByteData.sublistView(bytes);
        if (!validSignature(data.getUint32(0))) {
          throw const FormatException('Unsupported font format.');
        }
        await (FontLoader(family)..addFont(Future.value(data))).load();
      });
    } catch (_) {
      _loaded.remove(key);
      rethrow;
    }
  }

  static bool validSignature(int tag) =>
      const {0x00010000, 0x4f54544f, 0x74727565}.contains(tag);
}
