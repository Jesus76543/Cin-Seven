import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class GyroSample {
  final double x;
  final double y;
  final double z;

  const GyroSample(this.x, this.y, this.z);
}

/// Flujo nativo del giroscopio de Android para controlar la cámara 3D de la sala.
class GyroscopeService {
  static const EventChannel _channel = EventChannel('com.cinseven/gyroscope');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Stream<GyroSample> get stream {
    if (!isSupported) return const Stream.empty();
    return _channel.receiveBroadcastStream().map((event) {
      if (event is List && event.length >= 3) {
        return GyroSample(
          (event[0] as num).toDouble(),
          (event[1] as num).toDouble(),
          (event[2] as num).toDouble(),
        );
      }
      return const GyroSample(0, 0, 0);
    });
  }
}
