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
import 'cinema_3d/cinema_3d_fullscreen.dart';
import 'cinema_3d/cinema_3d_hud.dart';
import 'cinema_3d/cinema_3d_math.dart';
import 'cinema_3d/cinema_3d_painter.dart';

export 'cinema_3d/cinema_3d_math.dart' show CameraPreset;

/// Vista previa 3D interactiva de la sala de cine con motor de proyección en
/// perspectiva nativo: órbita 3D, giroscopio, zoom con pellizco, recorrido guiado,
/// POV real desde la butaca elegida y selección directa tocando las butacas 3D.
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

  double _theta = 0.06;
  double _targetTheta = 0.06;
  double _phi = 1.20;
  double _targetPhi = 1.20;
  double _radius = 10.6;
  double _targetRadius = 10.6;
  CinemaVec3 _target = const CinemaVec3(0, 1.55, -0.5);
  CinemaVec3 _desiredTarget = const CinemaVec3(0, 1.55, -0.5);

  bool _isPov = false;
  CinemaVec3 _povPos = const CinemaVec3(0, 1.6, 2.0);
  CinemaVec3 _desiredPovPos = const CinemaVec3(0, 1.6, 2.0);
  CinemaVec3 _povLook = const CinemaVec3(0, 3.8, -6.7);
  CinemaVec3 _desiredPovLook = const CinemaVec3(0, 3.8, -6.7);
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

  double _gestureStartRadius = 10.6;
  Offset _lastFocalPoint = Offset.zero;
  bool _didDrag = false;

  final List<SeatHitRegion> _hitRegions = [];

  ui.Image? _screenImage;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  String _loadedImageUrl = '';

  static const _tourStops = [
    CinemaTourStop(
      at: 0.0,
      caption: 'BIENVENIDO A CIN SEVEN',
      theta: 0.28,
      phi: 1.18,
      radius: 11.2,
      target: CinemaVec3(0, 1.6, -0.4),
    ),
    CinemaTourStop(
      at: 2.6,
      caption: 'RECORRE EL PASILLO',
      theta: -0.04,
      phi: 1.32,
      radius: 8.6,
      target: CinemaVec3(0, 1.35, -0.6),
    ),
    CinemaTourStop(
      at: 5.4,
      caption: 'PANTALLA 4K · SONIDO ENVOLVENTE',
      theta: 0.0,
      phi: 1.48,
      radius: 5.6,
      target: CinemaVec3(0, 3.7, -5.6),
    ),
    CinemaTourStop(
      at: 8.2,
      caption: 'ELIGE TU BUTACA EN 3D',
      theta: -0.22,
      phi: 1.08,
      radius: 10.2,
      target: CinemaVec3(0, 1.4, -0.2),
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
        _desiredTarget = CinemaVec3.lerp(a.target, b.target, eased);
        _tourCaption = a.caption;
      }
    }

    final smooth = 1.0 - math.exp(-7.5 * dt);
    _theta = ui.lerpDouble(_theta, _targetTheta, smooth)!;
    _phi = ui.lerpDouble(_phi, _targetPhi, smooth)!;
    _radius = ui.lerpDouble(_radius, _targetRadius, smooth)!;
    _target = CinemaVec3.lerp(_target, _desiredTarget, smooth);

    if (_isPov) {
      _povPos = CinemaVec3.lerp(_povPos, _desiredPovPos, smooth);
      _povLook = CinemaVec3.lerp(_povLook, _desiredPovLook, smooth);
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
      _desiredTarget = CinemaVec3(0, y, z);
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
        _desiredTarget = const CinemaVec3(0, 1.45, -0.3);
        break;
      case CameraPreset.screen:
        _targetTheta = 0.0;
        _targetPhi = 1.46;
        _targetRadius = 6.2;
        _desiredTarget = const CinemaVec3(0, 3.65, -5.2);
        break;
      case CameraPreset.aisle:
        _targetTheta = 0.0;
        _targetPhi = 1.38;
        _targetRadius = 8.4;
        _desiredTarget = const CinemaVec3(0, 1.65, -2.1);
        break;
      case CameraPreset.seats:
        _targetTheta = 0.0;
        _targetPhi = 0.88;
        _targetRadius = 13.4;
        _desiredTarget = const CinemaVec3(0, 0.95, 0.35);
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

  CinemaVec3 _seatWorldPosition(String seatId) {
    final rowChar = seatId.isNotEmpty ? seatId[0] : 'A';
    final num = int.tryParse(seatId.substring(1)) ?? 1;
    final rowIndex = widget.room.rows.indexOf(rowChar).clamp(0, 10);
    final aisleAfter = widget.room.seatsPerRow ~/ 2;
    final baseX = (num - (widget.room.seatsPerRow + 1) / 2.0) * 0.78;
    final x = baseX + (num > aisleAfter ? 0.48 : -0.48) * 0.65;
    final y = 0.16 + rowIndex * 0.22;
    final z = _rowZ(rowIndex.toDouble());
    return CinemaVec3(x, y, z);
  }

  void _updatePovForSeat(String seatId, {bool immediate = false}) {
    final seatPos = _seatWorldPosition(seatId);
    _desiredPovPos = CinemaVec3(seatPos.x, seatPos.y + 1.12, seatPos.z - 0.12);
    _desiredPovLook = CinemaVec3(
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
    if (_hapticEnabled) HapticFeedback.selectionClick();
    setState(() => _lastTappedSeat = seatId);
    widget.onToggleSeat(seatId);
  }

  void _onTapUp(TapUpDetails details) {
    final pos = details.localPosition;
    for (final region in _hitRegions) {
      if (region.rect.contains(pos)) {
        if (!region.disabled) _handleSeatTap(region.seatId);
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
      _desiredTarget = const CinemaVec3(0, 0.9, 0.4);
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
        builder: (ctx) => FullscreenCinema3DModal(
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
                  painter: Cinema3DPainter(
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
            Positioned(
              top: 10,
              right: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (GyroscopeService.isSupported) ...[
                    Cinema3DHudButton(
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
                  Cinema3DHudButton(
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
                  Cinema3DHudButton(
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
                    Cinema3DHudButton(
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
            if (selectedSeat != null)
              Positioned(
                top: 44,
                left: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Cinema3DHudButton(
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
            if (!_isPov)
              Positioned(
                right: 10,
                bottom: 54,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Cinema3DHudButton(
                      active: false,
                      onTap: () => _zoomBy(-1.8),
                      child: const Icon(
                        Icons.add_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Cinema3DHudButton(
                      active: false,
                      onTap: () => _zoomBy(1.8),
                      child: const Icon(
                        Icons.remove_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Cinema3DHudButton(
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
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Cinema3DCameraBar(
                activePreset: _camera,
                isPov: _isPov,
                gyroEnabled: _gyroEnabled,
                onSelectPreset: (p) => _applyPreset(p),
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
                        AccessibleSeatChip(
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
