import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Invoca el escáner QR nativo de Android (CameraX + ZXing).
class QrScannerService {
  static const MethodChannel _channel = MethodChannel('com.cinseven/qr_scanner');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<String?> scanQrCode() async {
    if (!isSupported) return null;
    try {
      final code = await _channel.invokeMethod<String>('scanQr');
      return code?.trim().isEmpty ?? true ? null : code!.trim();
    } on PlatformException catch (err) {
      throw Exception(err.message ?? 'No se pudo abrir la cámara para escanear.');
    }
  }
}
