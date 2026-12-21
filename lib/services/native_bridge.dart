import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.salah.barber/native');

  static Future<bool> shareText(String text) async {
    try {
      final result = await _channel.invokeMethod<bool>('shareText', {'text': text});
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveBackupFile(String json, String fileName) async {
    try {
      final result = await _channel.invokeMethod<bool>('saveBackupFile', {
        'json': json,
        'fileName': fileName,
      });
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> pickBackupFile() async {
    try {
      return await _channel.invokeMethod<String>('pickBackupFile');
    } catch (_) {
      return null;
    }
  }
}
