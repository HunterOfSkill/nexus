import 'package:flutter/services.dart';

/// App-Symbol wechseln (iOS). name = null → Standard-Symbol.
class NxIcon {
  static const _ch = MethodChannel('nx_icon');

  static Future<String?> current() async {
    try {
      return await _ch.invokeMethod<String>('get');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> set(String? name) async {
    try {
      final r = await _ch.invokeMethod<bool>('set', name);
      return r ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Text auf einem Foto erkennen (Apple Vision). Leer, wenn nichts erkannt oder nicht verfügbar.
  static Future<String> ocr(String path) async {
    try {
      return await _ch.invokeMethod<String>('ocr', path) ?? '';
    } catch (_) {
      return '';
    }
  }
}
