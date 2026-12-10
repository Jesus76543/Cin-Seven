import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import '../core/config/app_config.dart';
import '../models/cinema.dart';
import '../models/media_item.dart';

/// Servicio puente hacia el Widget nativo de la pantalla de inicio en Android.
class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel(
    'com.cinseven/home_widget',
  );

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<void> syncWidget({
    required List<DigitalTicket> tickets,
    MediaItem? featuredMovie,
    bool isPresale = false,
  }) async {
    if (!isSupported) return;
    try {
      final ticketList = tickets
          .where((t) => !t.isUsed)
          .map(
            (t) => {
              'code': t.code,
              'title': t.title,
              'date': t.date,
              'time': t.time,
              'venueShort': t.venueShort,
              'hall': t.hall,
              'seats': t.seats.join(', '),
              'qrValue': t.code,
            },
          )
          .toList();

      String featuredJson = '';
      String posterUrl = '';
      if (featuredMovie != null) {
        posterUrl = AppConfig.tmdbImageUrl(
          featuredMovie.posterPath,
          size: 'w342',
        );
        final releaseDate = featuredMovie.releaseDate ?? '';
        final vote = featuredMovie.voteAverage ?? 0.0;
        final rating = vote > 0 ? '★ ${vote.toStringAsFixed(1)}' : '';
        final subtitleParts = <String>[
          if (isPresale && releaseDate.isNotEmpty) 'Estreno: $releaseDate',
          if (!isPresale) 'Hoy en cartelera',
          if (rating.isNotEmpty) rating,
        ];
        final overview = (featuredMovie.overview ?? '').trim();
        featuredJson = jsonEncode({
          'badge': isPresale ? 'NUEVO ESTRENO' : 'EN CARTELERA',
          'title': featuredMovie.displayTitle,
          'subtitle': subtitleParts.join(' · '),
          'overview': overview.isNotEmpty
              ? overview
              : 'Sin boletos para hoy · Reserva tus butacas en la sala 3D.',
        });
      }

      await _channel.invokeMethod('updateWidget', {
        'ticketsJson': jsonEncode(ticketList),
        'featuredJson': featuredJson,
        'posterUrl': posterUrl,
      });
    } catch (_) {
      // Silencioso en entornos sin canal nativo (ej. pruebas unitarias).
    }
  }

  static Future<bool> requestPinWidget() async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('pinWidget');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> consumeInitialTab() async {
    if (!isSupported) return null;
    try {
      return await _channel.invokeMethod<String>('consumeInitialTab');
    } catch (_) {
      return null;
    }
  }

  static void setOpenTabHandler(void Function(String tab)? handler) {
    if (!isSupported) return;
    if (handler == null) {
      _channel.setMethodCallHandler(null);
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'openTab' && call.arguments is String) {
        handler(call.arguments as String);
      }
    });
  }
}
