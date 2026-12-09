import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/config/app_config.dart';
import '../core/motion/cinema_motion.dart';
import '../core/theme/app_theme.dart';
import '../models/cinema.dart';
import '../services/gyroscope_service.dart';

enum CameraPreset { overview, screen, aisle, seats, pov }

/// Vista previa 3D interactiva de la sala de cine con motor de proyección en
/// perspectiva nativo: órbita 3D, zoom con pellizco, recorrido guiado, POV
/// real desde la butaca elegida y selección directa tocando las butacas 3D.
class CinemaRoomPerspective extends StatefulWidget {
  final CinemaRoom room;
  final String? backdropPath;
  final String? posterPath;
  final SeatZone activeZone;
  final List<String> selectedSeats;
  final List<String> takenSeats;
  final void Function(String seatId) onToggleSeat;
  final bool isFullscreen;
  final bool expandStage;

  const CinemaRoomPerspective({
    super.key,
    required this.room,
    this.backdropPath,
    this.posterPath,
    required this.activeZone,
    required this.selectedSeats,
    required this.takenSeats,
    required this.onToggleSeat,
    this.isFullscreen = false,
    this.expandStage = false,
  });

  @override
  State<CinemaRoomPerspective> createState() => _CinemaRoomPerspectiveState();
}

class _CinemaRoomPerspectiveState extends State<CinemaRoomPerspective>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _elapsed = 0.0;

  // Cámara esférica actual vs objetivo (interpolación suave tipo Three.js)
  double _theta = 0.06;
  double _targetTheta = 0.06;
  double _phi = 1.20;
  double _targetPhi = 1.20;
  double _radius = 10.6;
  double _targetRadius = 10.6;
  _Vec3 _target = const _Vec3(0, 1.55, -0.5);
  _Vec3 _desiredTarget = const _Vec3(0, 1.55, -0.5);

  // Cámara POV (primera persona desde la butaca)
  bool _isPov = false;
  _Vec3 _povPos = const _Vec3(0, 1.6, 2.0);
  _Vec3 _desiredPovPos = const _Vec3(0, 1.6, 2.0);
  _Vec3 _povLook = const _Vec3(0, 3.8, -6.7);
  _Vec3 _desiredPovLook = const _Vec3(0, 3.8, -6.7);
  double _povYawOffset = 0.0;
  double _povPitchOffset = 0.0;

  CameraPreset _camera = CameraPreset.overview;
  bool _hapticEnabled = true;
  bool _gyroEnabled = false;
  StreamSubscription<GyroSample>? _gyroSub;
  bool _tourActive = false;
  double _tourStartSec = 0.0;
  String _tourCaption = '';
  String? _lastTappedSeat;

  // Gestos de órbita + pellizco
  double _gestureStartRadius = 10.6;
  Offset _lastFocalPoint = Offset.zero;
  bool _didDrag = false;

  // Hitboxes proyectadas en el último frame (ordenadas de cerca a lejos)
  final List<_SeatHitRegion> _hitRegions = [];

  // Textura cargada del backdrop/póster para proyectarla en la pantalla 3D
  ui.Image? _screenImage;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  String _loadedImageUrl = '';

  static const _tourStops = [
    _TourStop(
      at: 0.0,
      caption: 'BIENVENIDO A CIN SEVEN',
      theta: 0.28,
      phi: 1.18,
      radius: 11.2,
      target: _Vec3(0, 1.6, -0.4),
    ),
    _TourStop(
      at: 2.6,
      caption: 'RECORRE EL PASILLO',
      theta: -0.04,
      phi: 1.32,
      radius: 8.6,
      target: _Vec3(0, 1.35, -0.6),
    ),
    _TourStop(
      at: 5.4,
      caption: 'PANTALLA 4K · SONIDO ENVOLVENTE',
      theta: 0.0,
      phi: 1.48,
      radius: 5.6,
      target: _Vec3(0, 3.7, -5.6),
    ),
    _TourStop(
      at: 8.2,
      caption: 'ELIGE TU BUTACA EN 3D',
      theta: -0.22,
      phi: 1.08,
      radius: 10.2,
      target: _Vec3(0, 1.4, -0.2),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _applyPreset(CameraPreset.overview, immediate: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadScreenTexture();
      if (!MediaQuery.disableAnimationsOf(context)) {
        _ticker.start();
        _startTour();
      }
    });
  }

  @override
  void didUpdateWidget(covariant CinemaRoomPerspective oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backdropPath != widget.backdropPath ||
        oldWidget.posterPath != widget.posterPath) {
      _loadScreenTexture();
    }
    if (oldWidget.activeZone.id != widget.activeZone.id ||
        oldWidget.room.id != widget.room.id) {
      _stopTour();
      _focusZone(widget.activeZone);
    }
    if (widget.selectedSeats.isEmpty && _isPov) {
      _applyPreset(CameraPreset.seats);
    } else if (widget.selectedSeats.isNotEmpty && _isPov) {
      _updatePovForSeat(widget.selectedSeats.last);
    }
  }

  @override
  void dispose() {
    _gyroSub?.cancel();
    _gyroSub = null;
    _ticker.dispose();
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    super.dispose();
  }

  void _loadScreenTexture() {
    final url = AppConfig.tmdbImageUrl(
      widget.backdropPath ?? widget.posterPath,
      size: 'w780',
    );
    if (url.isEmpty || url == _loadedImageUrl) return;
    _loadedImageUrl = url;

    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }

    final provider = CachedNetworkImageProvider(url);
    final stream = provider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        if (!mounted) return;
        setState(() => _screenImage = info.image);
      },
      onError: (_, _) {},
    );
    stream.addListener(listener);
    _imageStream = stream;
    _imageListener = listener;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastTick = elapsed;
    _elapsed += dt;

    if (_tourActive) {
      final t = _elapsed - _tourStartSec;
      final lastStop = _tourStops.last;
      if (t >= lastStop.at + 1.4) {
        _tourActive = false;
        _tourCaption = '';
        _applyPreset(CameraPreset.overview);
      } else {
        int idx = 0;
        for (int i = 0; i < _tourStops.length - 1; i++) {
          if (t >= _tourStops[i].at) idx = i;
        }
        final a = _tourStops[idx];
        final b = _tourStops[(idx + 1).clamp(0, _tourStops.length - 1)];
        final span = math.max(0.001, b.at - a.at);
        final localT = ((t - a.at) / span).clamp(0.0, 1.0);
        final eased = localT * localT * (3 - 2 * localT);
        _targetTheta = ui.lerpDouble(a.theta, b.theta, eased)!;
        _targetPhi = ui.lerpDouble(a.phi, b.phi, eased)!;
        _targetRadius = ui.lerpDouble(a.radius, b.radius, eased)!;
        _desiredTarget = _Vec3.lerp(a.target, b.target, eased);
        _tourCaption = a.caption;
      }
    }

    final smooth = 1.0 - math.exp(-7.5 * dt);
    _theta = ui.lerpDouble(_theta, _targetTheta, smooth)!;
    _phi = ui.lerpDouble(_phi, _targetPhi, smooth)!;
    _radius = ui.lerpDouble(_radius, _targetRadius, smooth)!;
    _target = _Vec3.lerp(_target, _desiredTarget, smooth);

    if (_isPov) {
      _povPos = _Vec3.lerp(_povPos, _desiredPovPos, smooth);
      _povLook = _Vec3.lerp(_povLook, _desiredPovLook, smooth);
    }

    if (mounted) setState(() {});
  }

  void _startTour() {
    _disableGyroscope();
    _isPov = false;
    _camera = CameraPreset.overview;
    _tourStartSec = _elapsed;
    _tourActive = true;
    _tourCaption = _tourStops.first.caption;
    if (!_ticker.isActive && !MediaQuery.disableAnimationsOf(context)) {
      _ticker.start();
    }
    setState(() {});
  }

  void _stopTour() {
    if (!_tourActive) return;
    _tourActive = false;
    _tourCaption = '';
  }

  void _toggleGyroscope() {
    if (_gyroEnabled) {
      _disableGyroscope();
      if (_hapticEnabled) HapticFeedback.selectionClick();
      setState(() {});
      return;
    }
    _enableGyroscope();
  }

  void _enableGyroscope() {
    if (!GyroscopeService.isSupported) return;
    _stopTour();
    if (!_ticker.isActive && !MediaQuery.disableAnimationsOf(context)) {
      _ticker.start();
    }
    _gyroSub?.cancel();
    _gyroSub = GyroscopeService.stream.listen(
      _onGyroSample,
      onError: (_) {
        if (!mounted) return;
        _disableGyroscope();
        setState(() {});
      },
      onDone: () {
        if (!mounted) return;
        _disableGyroscope();
        setState(() {});
      },
    );
    _gyroEnabled = true;
    if (_hapticEnabled) HapticFeedback.mediumImpact();
    setState(() {});
  }

  void _disableGyroscope() {
    _gyroSub?.cancel();
    _gyroSub = null;
    _gyroEnabled = false;
  }

  void _onGyroSample(GyroSample sample) {
    if (!mounted || !_gyroEnabled) return;
    const deadzone = 0.018;
    final gx = sample.x.abs() < deadzone ? 0.0 : sample.x;
    final gy = sample.y.abs() < deadzone ? 0.0 : sample.y;
    if (gx == 0.0 && gy == 0.0) return;

    if (_isPov) {
      _povYawOffset = (_povYawOffset - gy * 0.032).clamp(-0.75, 0.75);
      _povPitchOffset = (_povPitchOffset + gx * 0.028).clamp(-0.45, 0.45);
      if (widget.selectedSeats.isNotEmpty) {
        _updatePovForSeat(widget.selectedSeats.last);
      }
    } else {
      _targetTheta = (_targetTheta - gy * 0.030).clamp(-0.62, 0.62);
      _targetPhi = (_targetPhi - gx * 0.024).clamp(0.76, 1.48);
    }
  }

  void _focusZone(SeatZone zone) {
    _isPov = false;
    if (zone.id == 'all' || zone.rows.isEmpty) {
      _applyPreset(CameraPreset.overview);
      return;
    }
    final firstIdx = widget.room.rows.indexOf(zone.rows.first).clamp(0, 10);
    final lastIdx = widget.room.rows.indexOf(zone.rows.last).clamp(0, 10);
    final midIdx = (firstIdx + lastIdx) / 2.0;
    final z = _rowZ(midIdx);
    final y = 0.85 + midIdx * 0.22;
    setState(() {
      _camera = CameraPreset.seats;
      _targetTheta = 0.0;
      _targetPhi = 1.06;
      _targetRadius = 7.4;
      _desiredTarget = _Vec3(0, y, z);
    });
  }

  void _applyPreset(CameraPreset preset, {bool immediate = false}) {
    _stopTour();
    _camera = preset;
    if (preset == CameraPreset.pov && widget.selectedSeats.isNotEmpty) {
      _isPov = true;
      _povYawOffset = 0.0;
      _povPitchOffset = 0.0;
      _updatePovForSeat(widget.selectedSeats.last, immediate: immediate);
      setState(() {});
      return;
    }

    _isPov = false;
    switch (preset) {
      case CameraPreset.overview:
        _targetTheta = 0.08;
        _targetPhi = 1.12;
        _targetRadius = 11.4;
        _desiredTarget = const _Vec3(0, 1.45, -0.3);
        break;
      case CameraPreset.screen:
        _targetTheta = 0.0;
        _targetPhi = 1.46;
        _targetRadius = 6.2;
        _desiredTarget = const _Vec3(0, 3.65, -5.2);
        break;
      case CameraPreset.aisle:
        _targetTheta = 0.0;
        _targetPhi = 1.38;
        _targetRadius = 8.4;
        _desiredTarget = const _Vec3(0, 1.65, -2.1);
        break;
      case CameraPreset.seats:
        _targetTheta = 0.0;
        _targetPhi = 0.88;
        _targetRadius = 13.4;
        _desiredTarget = const _Vec3(0, 0.95, 0.35);
        break;
      case CameraPreset.pov:
        break;
    }

    if (immediate) {
      _theta = _targetTheta;
      _phi = _targetPhi;
      _radius = _targetRadius;
      _target = _desiredTarget;
    }
    if (mounted) setState(() {});
  }

  double _rowZ(double rowIndex) => -3.2 + rowIndex * 1.32;

  _Vec3 _seatWorldPosition(String seatId) {
    final rowChar = seatId.isNotEmpty ? seatId[0] : 'A';
    final num = int.tryParse(seatId.substring(1)) ?? 1;
    final rowIndex = widget.room.rows.indexOf(rowChar).clamp(0, 10);
    final aisleAfter = widget.room.seatsPerRow ~/ 2;
    final baseX = (num - (widget.room.seatsPerRow + 1) / 2.0) * 0.78;
    final x = baseX + (num > aisleAfter ? 0.48 : -0.48) * 0.65;
    final y = 0.16 + rowIndex * 0.22;
    final z = _rowZ(rowIndex.toDouble());
    return _Vec3(x, y, z);
  }

  void _updatePovForSeat(String seatId, {bool immediate = false}) {
    final seatPos = _seatWorldPosition(seatId);
    _desiredPovPos = _Vec3(seatPos.x, seatPos.y + 1.12, seatPos.z - 0.12);
    _desiredPovLook = _Vec3(
      _povYawOffset * 4.5,
      3.75 + _povPitchOffset * 2.8,
      -6.75,
    );
    if (immediate) {
      _povPos = _desiredPovPos;
      _povLook = _desiredPovLook;
    }
  }

  void _handleSeatTap(String seatId) {
    _stopTour();
    if (_hapticEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _lastTappedSeat = seatId);
    widget.onToggleSeat(seatId);
  }

  void _onTapUp(TapUpDetails details) {
    final pos = details.localPosition;
    // Hit-test desde la butaca más cercana hacia la más lejana
    for (final region in _hitRegions) {
      if (region.rect.contains(pos)) {
        if (!region.disabled) {
          _handleSeatTap(region.seatId);
        }
        return;
      }
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _stopTour();
    _gestureStartRadius = _targetRadius;
    _lastFocalPoint = details.localFocalPoint;
    _didDrag = false;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final delta = details.localFocalPoint - _lastFocalPoint;
    _lastFocalPoint = details.localFocalPoint;
    if (delta.distance > 1.2) _didDrag = true;

    setState(() {
      if (_isPov) {
        if (!_gyroEnabled) {
          _povYawOffset =
              (_povYawOffset - delta.dx * 0.004).clamp(-0.75, 0.75);
          _povPitchOffset =
              (_povPitchOffset + delta.dy * 0.004).clamp(-0.45, 0.45);
          if (widget.selectedSeats.isNotEmpty) {
            _updatePovForSeat(widget.selectedSeats.last);
          }
        }
      } else {
        if (details.pointerCount >= 2 && (details.scale - 1.0).abs() > 0.01) {
          _targetRadius =
              (_gestureStartRadius / details.scale).clamp(3.6, 14.8);
        } else if (!_gyroEnabled) {
          _targetTheta = (_targetTheta - delta.dx * 0.0065).clamp(-0.62, 0.62);
          _targetPhi = (_targetPhi - delta.dy * 0.0050).clamp(0.76, 1.48);
        }
      }
    });
  }

  void _zoomBy(double delta) {
    _stopTour();
    if (_isPov) {
      _applyPreset(CameraPreset.seats);
      return;
    }
    setState(() {
      _targetRadius = (_targetRadius + delta).clamp(3.6, 14.8);
    });
  }

  void _zoomFitAllSeats() {
    _stopTour();
    setState(() {
      _isPov = false;
      _camera = CameraPreset.seats;
      _targetTheta = 0.0;
      _targetPhi = 0.86;
      _targetRadius = 14.2;
      _desiredTarget = const _Vec3(0, 0.9, 0.4);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (!_didDrag && _isPov) return;
  }

  Future<void> _openFullscreenPreview() async {
    final wasGyroEnabled = _gyroEnabled;
    if (wasGyroEnabled) {
      _disableGyroscope();
      setState(() {});
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => _FullscreenCinema3DModal(
          room: widget.room,
          backdropPath: widget.backdropPath,
          posterPath: widget.posterPath,
          activeZone: widget.activeZone,
          initialSelectedSeats: widget.selectedSeats,
          takenSeats: widget.takenSeats,
          onToggleSeat: widget.onToggleSeat,
        ),
      ),
    );
    if (mounted && wasGyroEnabled) {
      _enableGyroscope();
    }
  }

  String _seatQualityLabel(String seatId) {
    final rowChar = seatId[0];
    final rowIdx = widget.room.rows.indexOf(rowChar);
    final isPremium = widget.room.premiumRows.contains(rowChar);
    final price = widget.room.seatPrice(seatId);
    if (isPremium) return 'Zona Preferente · \$$price MXN';
    if (rowIdx >= widget.room.rows.length ~/ 3) {
      return 'Ángulo óptimo · \$$price MXN';
    }
    return 'Vista cercana · \$$price MXN';
  }

  @override
  Widget build(BuildContext context) {
    final selectedSeat =
        widget.selectedSeats.isNotEmpty ? widget.selectedSeats.last : null;

    Widget buildStage() {
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.cinemaStageBg,
          borderRadius: BorderRadius.circular(widget.isFullscreen ? 18 : 14),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.34)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
            children: [
              // Lienzo 3D interactivo nativo (órbita + pellizco + tap en butacas)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _isPov ? null : _onTapUp,
                  onDoubleTap: () => _applyPreset(
                    _isPov ? CameraPreset.seats : CameraPreset.overview,
                  ),
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  child: CustomPaint(
                    painter: _Cinema3DPainter(
                      room: widget.room,
                      activeZone: widget.activeZone,
                      selectedSeats: widget.selectedSeats,
                      takenSeats: widget.takenSeats,
                      screenImage: _screenImage,
                      theta: _theta,
                      phi: _phi,
                      radius: _radius,
                      target: _target,
                      isPov: _isPov,
                      povPos: _povPos,
                      povLook: _povLook,
                      timeSec: _elapsed,
                      hitRegionsOut: _hitRegions,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),

              // HUD superior izquierdo: insignia 3D + sala
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB808080C),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PulsingBeaconDot(size: 6),
                      const SizedBox(width: 7),
                      Text(
                        'SALA 3D · ${widget.room.name.toUpperCase()}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // HUD superior derecho: Recorrido 3D + Háptico + Pantalla completa
              Positioned(
                top: 10,
                right: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (GyroscopeService.isSupported) ...[
                      _HudButton(
                        active: _gyroEnabled,
                        onTap: _toggleGyroscope,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _gyroEnabled
                                  ? Icons.screen_rotation_rounded
                                  : Icons.touch_app_rounded,
                              size: 13,
                              color: _gyroEnabled
                                  ? const Color(0xFFFF8893)
                                  : Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _gyroEnabled ? 'Giro' : 'Táctil',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _HudButton(
                      active: _tourActive,
                      onTap: () => _tourActive
                          ? setState(() => _stopTour())
                          : _startTour(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _tourActive
                                ? Icons.pause_rounded
                                : Icons.threed_rotation_rounded,
                            size: 13,
                            color: _tourActive
                                ? const Color(0xFFFF8893)
                                : Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _tourActive ? 'Pausar' : 'Recorrido',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _HudButton(
                      active: _hapticEnabled,
                      onTap: () =>
                          setState(() => _hapticEnabled = !_hapticEnabled),
                      child: Icon(
                        _hapticEnabled
                            ? Icons.vibration_rounded
                            : Icons.volume_off_rounded,
                        size: 14,
                        color: _hapticEnabled
                            ? const Color(0xFFFF8893)
                            : Colors.white70,
                      ),
                    ),
                    if (!widget.isFullscreen) ...[
                      const SizedBox(width: 6),
                      _HudButton(
                        active: false,
                        onTap: _openFullscreenPreview,
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Subtítulo cinematográfico durante el recorrido 3D
              if (_tourActive && _tourCaption.isNotEmpty)
                Positioned(
                  top: 46,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: CinemaMotion.fast,
                        child: Container(
                          key: ValueKey(_tourCaption),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xC809090E),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _tourCaption,
                            style: const TextStyle(
                              color: Color(0xFFFFB2BA),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Botón POV primera persona + ficha rápida de la butaca elegida
              if (selectedSeat != null)
                Positioned(
                  top: 44,
                  left: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HudButton(
                        active: _isPov,
                        onTap: () => _applyPreset(
                          _isPov ? CameraPreset.seats : CameraPreset.pov,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isPov
                                  ? Icons.grid_view_rounded
                                  : Icons.visibility_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isPov
                                  ? 'Salir de POV · $selectedSeat'
                                  : 'Ver vista desde $selectedSeat',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_lastTappedSeat != null &&
                          widget.selectedSeats.contains(_lastTappedSeat)) ...[
                        const SizedBox(height: 5),
                        IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xBA09090E),
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Text(
                              'Butaca $_lastTappedSeat · ${_seatQualityLabel(_lastTappedSeat!)}',
                              style: const TextStyle(
                                color: Color(0xFFE6DCE0),
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Controles rápidos de zoom (+ / - / Ver todos) en el borde derecho
              if (!_isPov)
                Positioned(
                  right: 10,
                  bottom: 54,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HudButton(
                        active: false,
                        onTap: () => _zoomBy(-1.8),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _HudButton(
                        active: false,
                        onTap: () => _zoomBy(1.8),
                        child: const Icon(
                          Icons.remove_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _HudButton(
                        active: _targetRadius >= 13.5,
                        onTap: _zoomFitAllSeats,
                        child: const Icon(
                          Icons.zoom_out_map_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

              // Barra inferior de ángulos de cámara 3D
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xC408080C),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final preset in const [
                            (CameraPreset.overview, 'Sala'),
                            (CameraPreset.screen, 'Pantalla'),
                            (CameraPreset.aisle, 'Pasillo'),
                            (CameraPreset.seats, 'Butacas'),
                          ])
                            GestureDetector(
                              onTap: () => _applyPreset(preset.$1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(5),
                                  color: !_isPov && _camera == preset.$1
                                      ? AppColors.accent.withValues(alpha: 0.34)
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: !_isPov && _camera == preset.$1
                                        ? AppColors.accent
                                            .withValues(alpha: 0.65)
                                        : Colors.transparent,
                                  ),
                                ),
                                child: Text(
                                  preset.$2,
                                  style: TextStyle(
                                    color: !_isPov && _camera == preset.$1
                                        ? Colors.white
                                        : const Color(0xFFD7CBD0),
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xB808080C),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Text(
                        _gyroEnabled
                            ? (_isPov
                                ? 'MUEVE EL TELÉFONO · POV'
                                : 'MUEVE EL TELÉFONO · 3D')
                            : (_isPov
                                ? 'ARRASTRA PARA MIRAR'
                                : 'GIRA 3D · PELLIZCA'),
                        style: const TextStyle(
                          color: Color(0xFFC5B9BE),
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }

    if (widget.expandStage || widget.isFullscreen) {
      return buildStage();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 390.0, child: buildStage()),
        const SizedBox(height: 10),
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Elegir asiento desde una lista',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  color: Colors.white.withValues(alpha: 0.03),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final row in widget.room.rows)
                      for (var num = 1; num <= widget.room.seatsPerRow; num++)
                        _AccessibleSeatChip(
                          id: '$row$num',
                          selected: widget.selectedSeats.contains('$row$num'),
                          disabled: widget.takenSeats.contains('$row$num') ||
                              (widget.activeZone.id != 'all' &&
                                  !widget.activeZone.rows.contains(row)),
                          onTap: () => _handleSeatTap('$row$num'),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FullscreenCinema3DModal extends StatefulWidget {
  final CinemaRoom room;
  final String? backdropPath;
  final String? posterPath;
  final SeatZone activeZone;
  final List<String> initialSelectedSeats;
  final List<String> takenSeats;
  final void Function(String seatId) onToggleSeat;

  const _FullscreenCinema3DModal({
    required this.room,
    this.backdropPath,
    this.posterPath,
    required this.activeZone,
    required this.initialSelectedSeats,
    required this.takenSeats,
    required this.onToggleSeat,
  });

  @override
  State<_FullscreenCinema3DModal> createState() =>
      _FullscreenCinema3DModalState();
}

class _FullscreenCinema3DModalState extends State<_FullscreenCinema3DModal> {
  late List<String> _seats;

  @override
  void initState() {
    super.initState();
    _seats = List<String>.from(widget.initialSelectedSeats);
  }

  void _toggle(String seatId) {
    widget.onToggleSeat(seatId);
    setState(() {
      if (_seats.contains(seatId)) {
        _seats.remove(seatId);
      } else if (_seats.length < 6) {
        _seats.add(seatId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF08090E) : AppColors.lightBg;
    final barBg = isDark ? const Color(0xFF0D0D12) : AppColors.lightSurface;
    final textColor = isDark ? Colors.white : AppColors.lightText;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: barBg,
        foregroundColor: textColor,
        title: Text(
          'VISTA PREVIA 3D · ${widget.room.name.toUpperCase()}',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Listo',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Expanded(
              child: CinemaRoomPerspective(
                room: widget.room,
                backdropPath: widget.backdropPath,
                posterPath: widget.posterPath,
                activeZone: widget.activeZone,
                selectedSeats: _seats,
                takenSeats: widget.takenSeats,
                onToggleSeat: _toggle,
                isFullscreen: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _seats.isEmpty
                      ? 'Toca cualquier butaca en el modelo 3D'
                      : 'Seleccionados: ${_seats.join(', ')}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${_seats.length}/6',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;
  final Widget child;

  const _HudButton({
    required this.active,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xCC8A182B) : const Color(0xB808080C),
      borderRadius: BorderRadius.circular(7),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: active
                  ? AppColors.accent.withValues(alpha: 0.72)
                  : Colors.white.withValues(alpha: 0.16),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _TourStop {
  final double at;
  final String caption;
  final double theta;
  final double phi;
  final double radius;
  final _Vec3 target;

  const _TourStop({
    required this.at,
    required this.caption,
    required this.theta,
    required this.phi,
    required this.radius,
    required this.target,
  });
}

class _Vec3 {
  final double x;
  final double y;
  final double z;

  const _Vec3(this.x, this.y, this.z);

  _Vec3 operator +(_Vec3 o) => _Vec3(x + o.x, y + o.y, z + o.z);
  _Vec3 operator -(_Vec3 o) => _Vec3(x - o.x, y - o.y, z - o.z);
  _Vec3 operator *(double s) => _Vec3(x * s, y * s, z * s);

  double dot(_Vec3 o) => x * o.x + y * o.y + z * o.z;

  _Vec3 cross(_Vec3 o) => _Vec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double get length => math.sqrt(x * x + y * y + z * z);

  _Vec3 normalized() {
    final len = length;
    if (len < 1e-6) return const _Vec3(0, 0, -1);
    return _Vec3(x / len, y / len, z / len);
  }

  static _Vec3 lerp(_Vec3 a, _Vec3 b, double t) => _Vec3(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t,
      );
}

class _ProjectedPoint {
  final Offset offset;
  final double depth;

  const _ProjectedPoint(this.offset, this.depth);
}

class _SeatHitRegion {
  final String seatId;
  final Rect rect;
  final double depth;
  final bool disabled;

  const _SeatHitRegion({
    required this.seatId,
    required this.rect,
    required this.depth,
    required this.disabled,
  });
}

class _Camera3D {
  final _Vec3 eye;
  final _Vec3 right;
  final _Vec3 up;
  final _Vec3 forward;
  final double focal;
  final double cx;
  final double cy;

  _Camera3D({
    required this.eye,
    required _Vec3 lookAt,
    required Size size,
    double fovDeg = 46.0,
  })  : forward = (lookAt - eye).normalized(),
        right = (lookAt - eye).normalized().cross(const _Vec3(0, 1, 0)).normalized(),
        up = (lookAt - eye)
            .normalized()
            .cross(const _Vec3(0, 1, 0))
            .normalized()
            .cross((lookAt - eye).normalized())
            .normalized(),
        focal = (size.height * 0.5) / math.tan((fovDeg * math.pi / 180.0) * 0.5),
        cx = size.width * 0.5,
        cy = size.height * 0.52;

  _ProjectedPoint? project(_Vec3 p) {
    final rel = p - eye;
    final z = rel.dot(forward);
    if (z < 0.25) return null;
    final x = rel.dot(right);
    final y = rel.dot(up);
    final invZ = focal / z;
    return _ProjectedPoint(Offset(cx + x * invZ, cy - y * invZ), z);
  }
}

class _SeatDrawItem {
  final String id;
  final _Vec3 center;
  final double depth;
  final bool selected;
  final bool taken;
  final bool premium;
  final bool dimmed;

  const _SeatDrawItem({
    required this.id,
    required this.center,
    required this.depth,
    required this.selected,
    required this.taken,
    required this.premium,
    required this.dimmed,
  });
}

/// Motor de renderizado 3D nativo de la sala CIN SEVEN.
class _Cinema3DPainter extends CustomPainter {
  final CinemaRoom room;
  final SeatZone activeZone;
  final List<String> selectedSeats;
  final List<String> takenSeats;
  final ui.Image? screenImage;
  final double theta;
  final double phi;
  final double radius;
  final _Vec3 target;
  final bool isPov;
  final _Vec3 povPos;
  final _Vec3 povLook;
  final double timeSec;
  final List<_SeatHitRegion> hitRegionsOut;

  _Cinema3DPainter({
    required this.room,
    required this.activeZone,
    required this.selectedSeats,
    required this.takenSeats,
    required this.screenImage,
    required this.theta,
    required this.phi,
    required this.radius,
    required this.target,
    required this.isPov,
    required this.povPos,
    required this.povLook,
    required this.timeSec,
    required this.hitRegionsOut,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Fondo atmosférico de sala oscura
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.35),
        radius: 1.05,
        colors: [Color(0xFF191018), Color(0xFF08090E)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // 2. Construir cámara 3D
    final _Vec3 eye;
    final _Vec3 lookAt;
    if (isPov) {
      eye = povPos;
      lookAt = povLook;
    } else {
      final sinPhi = math.sin(phi);
      // Mantener la cámara siempre dentro de los muros de la sala para evitar
      // que una pared lateral o el techo bloqueen la vista al ir a las orillas
      // o al alejar el zoom para ver todas las butacas.
      eye = _Vec3(
        (target.x + radius * sinPhi * math.sin(theta)).clamp(-8.2, 8.2),
        (target.y + radius * math.cos(phi)).clamp(1.0, 7.6),
        (target.z + radius * sinPhi * math.cos(theta)).clamp(-3.6, 13.8),
      );
      lookAt = target;
    }
    final cam = _Camera3D(eye: eye, lookAt: lookAt, size: size);

    // 3. Arquitectura 3D de la sala (paredes, techo, piso, paneles acústicos)
    _drawRoomArchitecture(canvas, cam);

    // 4. Pantalla 4K con telones carmesí, brillo ambiental y haz del proyector
    _drawCinemaScreen(canvas, cam);

    // 5. Escalonado de gradas, alfombra roja central y tiras LED de pasillo
    _drawTiersAndCarpet(canvas, cam);

    // 6. Butacas 3D ordenadas de atrás hacia adelante (Painter's algorithm)
    _drawSeats3D(canvas, cam);
  }

  void _drawQuad(
    Canvas canvas,
    _Camera3D cam,
    List<_Vec3> pts,
    Paint paint, {
    Paint? stroke,
  }) {
    final proj = <Offset>[];
    for (final p in pts) {
      final pr = cam.project(p);
      if (pr == null) return;
      proj.add(pr.offset);
    }
    final path = Path()..addPolygon(proj, true);
    canvas.drawPath(path, paint);
    if (stroke != null) canvas.drawPath(path, stroke);
  }

  void _drawRoomArchitecture(Canvas canvas, _Camera3D cam) {
    // Piso principal ampliado para permitir zoom out completo
    _drawQuad(
      canvas,
      cam,
      const [
        _Vec3(-9.6, -0.05, -7.4),
        _Vec3(9.6, -0.05, -7.4),
        _Vec3(9.6, -0.05, 14.8),
        _Vec3(-9.6, -0.05, 14.8),
      ],
      Paint()..color = const Color(0xFF121016),
    );

    // Pared frontal detrás de pantalla
    _drawQuad(
      canvas,
      cam,
      const [
        _Vec3(-9.6, -0.05, -7.4),
        _Vec3(9.6, -0.05, -7.4),
        _Vec3(9.6, 8.4, -7.4),
        _Vec3(-9.6, 8.4, -7.4),
      ],
      Paint()..color = const Color(0xFF1A0E15),
    );

    // Paredes laterales con backface culling (solo se dibujan desde el interior)
    final sideWallPaint = Paint()..color = const Color(0xFF131017);
    if (cam.eye.x > -9.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          _Vec3(-9.6, -0.05, -7.4),
          _Vec3(-9.6, -0.05, 14.8),
          _Vec3(-9.6, 8.4, 14.8),
          _Vec3(-9.6, 8.4, -7.4),
        ],
        sideWallPaint,
      );
    }
    if (cam.eye.x < 9.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          _Vec3(9.6, -0.05, -7.4),
          _Vec3(9.6, -0.05, 14.8),
          _Vec3(9.6, 8.4, 14.8),
          _Vec3(9.6, 8.4, -7.4),
        ],
        sideWallPaint,
      );
    }

    // Techo (solo visible desde dentro de la sala)
    if (cam.eye.y < 8.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          _Vec3(-9.6, 8.4, -7.4),
          _Vec3(9.6, 8.4, -7.4),
          _Vec3(9.6, 8.4, 14.8),
          _Vec3(-9.6, 8.4, 14.8),
        ],
        Paint()..color = const Color(0xFF0D0B11),
      );
    }

    // Paneles acústicos laterales en 3D con acento carmesí sutil
    const panelColors = [
      Color(0xFF281922),
      Color(0xFF1F161E),
      Color(0xFF331B24),
    ];
    for (final side in const [-1.0, 1.0]) {
      if (side < 0 && cam.eye.x <= -8.6) continue;
      if (side > 0 && cam.eye.x >= 8.6) continue;
      final x = side * 9.35;
      for (int i = 0; i < 6; i++) {
        final z0 = -5.6 + i * 2.1;
        final z1 = z0 + 1.1;
        _drawQuad(
          canvas,
          cam,
          [
            _Vec3(x, 1.8, z0),
            _Vec3(x, 1.8, z1),
            _Vec3(x, 4.4, z1),
            _Vec3(x, 4.4, z0),
          ],
          Paint()..color = panelColors[i % panelColors.length],
          stroke: Paint()
            ..color = const Color(0x33E12D39)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
      }
      // Riel luminoso lateral carmesí
      _drawQuad(
        canvas,
        cam,
        [
          _Vec3(side * 6.5, 0.14, -6.2),
          _Vec3(side * 6.38, 0.14, -6.2),
          _Vec3(side * 6.38, 0.14, 7.0),
          _Vec3(side * 6.5, 0.14, 7.0),
        ],
        Paint()..color = const Color(0xAA9E2031),
      );
    }
  }

  void _drawCinemaScreen(Canvas canvas, _Camera3D cam) {
    // Marco metálico 3D de la pantalla
    _drawQuad(
      canvas,
      cam,
      const [
        _Vec3(-5.25, 1.35, -6.95),
        _Vec3(5.25, 1.35, -6.95),
        _Vec3(5.25, 6.25, -6.95),
        _Vec3(-5.25, 6.25, -6.95),
      ],
      Paint()..color = const Color(0xFF231C21),
      stroke: Paint()
        ..color = const Color(0xFF5D1824)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Telones plegados carmesí a ambos lados de la pantalla
    for (final side in const [-1.0, 1.0]) {
      for (int fold = 0; fold < 4; fold++) {
        final x0 = side * (5.25 + fold * 0.34);
        final x1 = side * (5.25 + (fold + 1) * 0.34);
        final zDepth = -6.75 + (fold.isEven ? 0.12 : 0.0);
        _drawQuad(
          canvas,
          cam,
          [
            _Vec3(x0, 1.25, zDepth),
            _Vec3(x1, 1.25, -6.85),
            _Vec3(x1, 6.35, -6.85),
            _Vec3(x0, 6.35, zDepth),
          ],
          Paint()
            ..color = fold.isEven
                ? const Color(0xFF7A1427)
                : const Color(0xFF550E1C),
        );
      }
    }

    // Quad proyectado de la pantalla 4K
    final tl = cam.project(const _Vec3(-4.95, 6.0, -6.82));
    final tr = cam.project(const _Vec3(4.95, 6.0, -6.82));
    final br = cam.project(const _Vec3(4.95, 1.6, -6.82));
    final bl = cam.project(const _Vec3(-4.95, 1.6, -6.82));
    if (tl == null || tr == null || br == null || bl == null) return;

    final screenPath = Path()
      ..moveTo(tl.offset.dx, tl.offset.dy)
      ..lineTo(tr.offset.dx, tr.offset.dy)
      ..lineTo(br.offset.dx, br.offset.dy)
      ..lineTo(bl.offset.dx, bl.offset.dy)
      ..close();

    // Halo de luz proyectada alrededor de la pantalla
    final glowPulse = 0.24 + 0.06 * math.sin(timeSec * 1.8);
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = AppColors.accent.withValues(alpha: glowPulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

    // Imagen de la película mapeada en perspectiva 3D real (fija sobre el plano de la pantalla)
    if (screenImage != null) {
      _drawPerspectiveScreenImage(canvas, cam, screenImage!);
      canvas.save();
      canvas.clipPath(screenPath);
      final bounds = screenPath.getBounds();
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.24),
            ],
            radius: 0.95,
          ).createShader(bounds),
      );
      canvas.restore();
    } else {
      canvas.save();
      canvas.clipPath(screenPath);
      final bounds = screenPath.getBounds();
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A121C), Color(0xFF17080D)],
          ).createShader(bounds),
      );
      canvas.restore();
    }

    // Borde nítido de la pantalla
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Haz volumétrico sutil del proyector hacia la pantalla
    final projectorOrigin = cam.project(const _Vec3(0, 6.4, 7.6));
    if (projectorOrigin != null && !isPov) {
      final beamPath = Path()
        ..moveTo(projectorOrigin.offset.dx, projectorOrigin.offset.dy)
        ..lineTo(tl.offset.dx, tl.offset.dy)
        ..lineTo(tr.offset.dx, tr.offset.dy)
        ..close();
      canvas.drawPath(
        beamPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.05),
              AppColors.accent.withValues(alpha: 0.025),
              Colors.transparent,
            ],
          ).createShader(beamPath.getBounds()),
      );
    }
  }

  /// Proyecta la textura de la película sobre una malla subdividida en el plano
  /// 3D de la pantalla (`z = -6.82`) para que permanezca fija y sin deslizamiento
  /// al girar o acercar la cámara.
  void _drawPerspectiveScreenImage(
    Canvas canvas,
    _Camera3D cam,
    ui.Image image,
  ) {
    const double minX = -4.95;
    const double maxX = 4.95;
    const double minY = 1.60;
    const double maxY = 6.00;
    const double z = -6.82;
    const int cols = 8;
    const int rows = 5;

    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final imgAspect = imgW / imgH;
    const screenAspect = (maxX - minX) / (maxY - minY);

    double uMin = 0.0;
    double uMax = imgW;
    double vMin = 0.0;
    double vMax = imgH;
    if (imgAspect > screenAspect) {
      final croppedW = imgH * screenAspect;
      uMin = (imgW - croppedW) * 0.5;
      uMax = uMin + croppedW;
    } else {
      final croppedH = imgW / screenAspect;
      vMin = (imgH - croppedH) * 0.5;
      vMax = vMin + croppedH;
    }

    final gridPos = List<List<Offset?>>.generate(
      rows + 1,
      (r) {
        final vFrac = r / rows;
        final worldY = maxY - vFrac * (maxY - minY);
        return List<Offset?>.generate(cols + 1, (c) {
          final uFrac = c / cols;
          final worldX = minX + uFrac * (maxX - minX);
          return cam.project(_Vec3(worldX, worldY, z))?.offset;
        });
      },
    );

    final gridUv = List<List<Offset>>.generate(
      rows + 1,
      (r) {
        final v = vMin + (r / rows) * (vMax - vMin);
        return List<Offset>.generate(cols + 1, (c) {
          final u = uMin + (c / cols) * (uMax - uMin);
          return Offset(u, v);
        });
      },
    );

    final positions = <Offset>[];
    final texCoords = <Offset>[];

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p00 = gridPos[r][c];
        final p10 = gridPos[r][c + 1];
        final p11 = gridPos[r + 1][c + 1];
        final p01 = gridPos[r + 1][c];
        if (p00 == null || p10 == null || p11 == null || p01 == null) continue;

        final t00 = gridUv[r][c];
        final t10 = gridUv[r][c + 1];
        final t11 = gridUv[r + 1][c + 1];
        final t01 = gridUv[r + 1][c];

        // Triángulo 1
        positions.addAll([p00, p10, p11]);
        texCoords.addAll([t00, t10, t11]);
        // Triángulo 2
        positions.addAll([p00, p11, p01]);
        texCoords.addAll([t00, t11, t01]);
      }
    }

    if (positions.isEmpty) return;

    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: texCoords,
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
    );
    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint()
        ..shader = shader
        ..filterQuality = FilterQuality.medium,
    );
  }

  void _drawTiersAndCarpet(Canvas canvas, _Camera3D cam) {
    final rowCount = room.rows.length;

    // Gradas escalonadas y tiras LED rojas en el borde de cada fila
    for (int i = 0; i < rowCount; i++) {
      final z = -3.2 + i * 1.32;
      final y = i * 0.22;
      // Superficie de la grada
      _drawQuad(
        canvas,
        cam,
        [
          _Vec3(-5.6, y, z - 0.62),
          _Vec3(5.6, y, z - 0.62),
          _Vec3(5.6, y, z + 0.70),
          _Vec3(-5.6, y, z + 0.70),
        ],
        Paint()
          ..color = i.isEven
              ? const Color(0xFF1B151D)
              : const Color(0xFF171219),
      );
      // Tira LED carmesí en el escalón
      _drawQuad(
        canvas,
        cam,
        [
          _Vec3(-5.4, y + 0.015, z - 0.62),
          _Vec3(5.4, y + 0.015, z - 0.62),
          _Vec3(5.4, y + 0.015, z - 0.56),
          _Vec3(-5.4, y + 0.015, z - 0.56),
        ],
        Paint()..color = const Color(0x99C42437),
      );

      // Etiqueta de letra de fila a ambos lados del pasillo exterior
      for (final side in const [-1.0, 1.0]) {
        final marker = cam.project(_Vec3(side * 5.35, y + 0.32, z));
        if (marker != null && marker.depth < 18) {
          final isPrem = room.premiumRows.contains(room.rows[i]);
          final tp = TextPainter(
            text: TextSpan(
              text: room.rows[i],
              style: TextStyle(
                color: isPrem
                    ? const Color(0xFFFF8893)
                    : const Color(0xFFACA2B0),
                fontSize: (95 / marker.depth).clamp(7.5, 13.0),
                fontWeight: FontWeight.w800,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(
            canvas,
            marker.offset - Offset(tp.width * 0.5, tp.height * 0.5),
          );
        }
      }
    }

    // Alfombra roja central del pasillo siguiendo la inclinación
    final lastZ = -3.2 + (rowCount - 1) * 1.32 + 0.7;
    final lastY = (rowCount - 1) * 0.22 + 0.02;
    _drawQuad(
      canvas,
      cam,
      [
        const _Vec3(-0.32, 0.02, -4.2),
        const _Vec3(0.32, 0.02, -4.2),
        _Vec3(0.32, lastY, lastZ),
        _Vec3(-0.32, lastY, lastZ),
      ],
      Paint()..color = const Color(0xCC5A1220),
    );
  }

  void _drawSeats3D(Canvas canvas, _Camera3D cam) {
    final aisleAfter = room.seatsPerRow ~/ 2;
    final items = <_SeatDrawItem>[];

    for (int rIdx = 0; rIdx < room.rows.length; rIdx++) {
      final row = room.rows[rIdx];
      final outsideZone =
          activeZone.id != 'all' && !activeZone.rows.contains(row);
      final isPremium = room.premiumRows.contains(row);
      final y = 0.12 + rIdx * 0.22;
      final z = -3.2 + rIdx * 1.32;

      for (int num = 1; num <= room.seatsPerRow; num++) {
        final id = '$row$num';
        final baseX = (num - (room.seatsPerRow + 1) / 2.0) * 0.78;
        final x = baseX + (num > aisleAfter ? 0.48 : -0.48) * 0.65;
        final center = _Vec3(x, y, z);
        final rel = center - cam.eye;
        final depth = rel.dot(cam.forward);
        if (depth < 0.35) continue;

        items.add(
          _SeatDrawItem(
            id: id,
            center: center,
            depth: depth,
            selected: selectedSeats.contains(id),
            taken: takenSeats.contains(id),
            premium: isPremium,
            dimmed: outsideZone,
          ),
        );
      }
    }

    // Ordenar de más lejano a más cercano para oclusión 3D correcta
    items.sort((a, b) => b.depth.compareTo(a.depth));

    hitRegionsOut.clear();
    final tempHits = <_SeatHitRegion>[];

    for (final s in items) {
      final hitRect = _drawSingleSeat3D(canvas, cam, s);
      if (hitRect != null) {
        tempHits.add(
          _SeatHitRegion(
            seatId: s.id,
            rect: hitRect,
            depth: s.depth,
            disabled: s.taken || s.dimmed,
          ),
        );
      }
    }

    // Guardar hitboxes de más cercana a más lejana para el toque del usuario
    tempHits.sort((a, b) => a.depth.compareTo(b.depth));
    hitRegionsOut.addAll(tempHits);
  }

  Rect? _drawSingleSeat3D(Canvas canvas, _Camera3D cam, _SeatDrawItem s) {
    final c = s.center;
    final disabled = s.taken || s.dimmed;

    // Paleta de materiales 3D (cara frontal, cara superior iluminada, lateral oscuro)
    final Color baseColor;
    final Color topColor;
    final Color sideColor;
    if (s.taken) {
      baseColor = const Color(0xFF262329);
      topColor = const Color(0xFF332F38);
      sideColor = const Color(0xFF1A181D);
    } else if (s.selected) {
      baseColor = AppColors.accent;
      topColor = const Color(0xFFFF6E7B);
      sideColor = const Color(0xFF9C1625);
    } else if (s.dimmed) {
      baseColor = const Color(0xFF312B33);
      topColor = const Color(0xFF3E3741);
      sideColor = const Color(0xFF231F25);
    } else if (s.premium) {
      baseColor = const Color(0xFF6B1E30);
      topColor = const Color(0xFF8F2940);
      sideColor = const Color(0xFF471220);
    } else {
      baseColor = const Color(0xFF872934);
      topColor = const Color(0xFFA73845);
      sideColor = const Color(0xFF5D1922);
    }

    const hw = 0.28; // medio ancho de la butaca
    const backY0 = 0.28;
    const backY1 = 0.88;
    const backZ = 0.16;

    // 1. Cojín inferior 3D (superficie superior + frente)
    _drawQuad(
      canvas,
      cam,
      [
        _Vec3(c.x - hw, c.y + 0.28, c.z - 0.24),
        _Vec3(c.x + hw, c.y + 0.28, c.z - 0.24),
        _Vec3(c.x + hw, c.y + 0.28, c.z + 0.14),
        _Vec3(c.x - hw, c.y + 0.28, c.z + 0.14),
      ],
      Paint()..color = topColor,
    );
    _drawQuad(
      canvas,
      cam,
      [
        _Vec3(c.x - hw, c.y + 0.14, c.z - 0.24),
        _Vec3(c.x + hw, c.y + 0.14, c.z - 0.24),
        _Vec3(c.x + hw, c.y + 0.28, c.z - 0.24),
        _Vec3(c.x - hw, c.y + 0.28, c.z - 0.24),
      ],
      Paint()..color = sideColor,
    );

    // 2. Respaldo 3D inclinado (frente hacia la pantalla + cara trasera + borde superior)
    final bTL = cam.project(_Vec3(c.x - hw, c.y + backY1, c.z + backZ + 0.06));
    final bTR = cam.project(_Vec3(c.x + hw, c.y + backY1, c.z + backZ + 0.06));
    final bBR = cam.project(_Vec3(c.x + hw, c.y + backY0, c.z + backZ));
    final bBL = cam.project(_Vec3(c.x - hw, c.y + backY0, c.z + backZ));
    if (bTL == null || bTR == null || bBR == null || bBL == null) return null;

    final backPath = Path()
      ..moveTo(bTL.offset.dx, bTL.offset.dy)
      ..lineTo(bTR.offset.dx, bTR.offset.dy)
      ..lineTo(bBR.offset.dx, bBR.offset.dy)
      ..lineTo(bBL.offset.dx, bBL.offset.dy)
      ..close();

    if (s.selected) {
      canvas.drawPath(
        backPath,
        Paint()
          ..color = AppColors.accent.withValues(alpha: 0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }

    canvas.drawPath(backPath, Paint()..color = baseColor);
    canvas.drawPath(
      backPath,
      Paint()
        ..color = s.selected
            ? const Color(0xFFFFA3AC)
            : (s.premium && !disabled
                ? const Color(0xCCEB4B57)
                : Colors.white.withValues(alpha: 0.12))
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.selected ? 1.5 : 0.7,
    );

    // 3. Cabecera 3D (headrest)
    _drawQuad(
      canvas,
      cam,
      [
        _Vec3(c.x - 0.20, c.y + backY1, c.z + backZ + 0.06),
        _Vec3(c.x + 0.20, c.y + backY1, c.z + backZ + 0.06),
        _Vec3(c.x + 0.20, c.y + backY1 + 0.14, c.z + backZ + 0.10),
        _Vec3(c.x - 0.20, c.y + backY1 + 0.14, c.z + backZ + 0.10),
      ],
      Paint()..color = topColor,
    );

    // 4. Descansabrazos izquierdo y derecho 3D
    for (final side in const [-1.0, 1.0]) {
      final ax = c.x + side * (hw + 0.04);
      _drawQuad(
        canvas,
        cam,
        [
          _Vec3(ax - 0.04, c.y + 0.42, c.z - 0.18),
          _Vec3(ax + 0.04, c.y + 0.42, c.z - 0.18),
          _Vec3(ax + 0.04, c.y + 0.42, c.z + 0.18),
          _Vec3(ax - 0.04, c.y + 0.42, c.z + 0.18),
        ],
        Paint()..color = sideColor,
      );
    }

    final bounds = backPath.getBounds().inflate(3.5);

    // 5. Etiqueta sobre butacas seleccionadas o cercanas
    if (s.selected || (!disabled && s.depth < 10.2 && bounds.width > 16)) {
      final centerPt = bounds.center;
      final tp = TextPainter(
        text: TextSpan(
          text: s.selected ? s.id : s.id.substring(1),
          style: TextStyle(
            color: s.selected ? Colors.white : Colors.white.withValues(alpha: 0.82),
            fontSize: s.selected
                ? (82 / s.depth).clamp(8.5, 12.5)
                : (64 / s.depth).clamp(6.5, 9.5),
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centerPt - Offset(tp.width * 0.5, tp.height * 0.5));
    }

    return bounds;
  }

  @override
  bool shouldRepaint(covariant _Cinema3DPainter oldDelegate) => true;
}

class _AccessibleSeatChip extends StatelessWidget {
  final String id;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  const _AccessibleSeatChip({
    required this.id,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        constraints: const BoxConstraints(minWidth: 36),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: selected
              ? const Color(0xFFBD2335)
              : (disabled
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFF21191E)),
          border: Border.all(
            color: selected
                ? const Color(0xFFFF5262)
                : Colors.white.withValues(alpha: 0.17),
          ),
        ),
        child: Text(
          id,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: disabled
                ? Colors.white30
                : (selected ? Colors.white : const Color(0xFFE0D9E2)),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
