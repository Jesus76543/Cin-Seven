import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_theme.dart';
import '../../models/cinema.dart';
import 'cinema_3d_math.dart';

/// Motor de renderizado 3D nativo de la sala CIN SEVEN.
class Cinema3DPainter extends CustomPainter {
  final CinemaRoom room;
  final SeatZone activeZone;
  final List<String> selectedSeats;
  final List<String> takenSeats;
  final ui.Image? screenImage;
  final double theta;
  final double phi;
  final double radius;
  final CinemaVec3 target;
  final bool isPov;
  final CinemaVec3 povPos;
  final CinemaVec3 povLook;
  final double timeSec;
  final List<SeatHitRegion> hitRegionsOut;

  Cinema3DPainter({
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
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.35),
        radius: 1.05,
        colors: [Color(0xFF191018), Color(0xFF08090E)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final CinemaVec3 eye;
    final CinemaVec3 lookAt;
    if (isPov) {
      eye = povPos;
      lookAt = povLook;
    } else {
      final sinPhi = math.sin(phi);
      eye = CinemaVec3(
        (target.x + radius * sinPhi * math.sin(theta)).clamp(-8.2, 8.2),
        (target.y + radius * math.cos(phi)).clamp(1.0, 7.6),
        (target.z + radius * sinPhi * math.cos(theta)).clamp(-3.6, 13.8),
      );
      lookAt = target;
    }
    final cam = CinemaCamera3D(eye: eye, lookAt: lookAt, size: size);

    _drawRoomArchitecture(canvas, cam);
    _drawCinemaScreen(canvas, cam);
    _drawTiersAndCarpet(canvas, cam);
    _drawSeats3D(canvas, cam);
  }

  void _drawQuad(
    Canvas canvas,
    CinemaCamera3D cam,
    List<CinemaVec3> pts,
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

  void _drawRoomArchitecture(Canvas canvas, CinemaCamera3D cam) {
    _drawQuad(
      canvas,
      cam,
      const [
        CinemaVec3(-9.6, -0.05, -7.4),
        CinemaVec3(9.6, -0.05, -7.4),
        CinemaVec3(9.6, -0.05, 14.8),
        CinemaVec3(-9.6, -0.05, 14.8),
      ],
      Paint()..color = const Color(0xFF121016),
    );

    _drawQuad(
      canvas,
      cam,
      const [
        CinemaVec3(-9.6, -0.05, -7.4),
        CinemaVec3(9.6, -0.05, -7.4),
        CinemaVec3(9.6, 8.4, -7.4),
        CinemaVec3(-9.6, 8.4, -7.4),
      ],
      Paint()..color = const Color(0xFF1A0E15),
    );

    final sideWallPaint = Paint()..color = const Color(0xFF131017);
    if (cam.eye.x > -9.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          CinemaVec3(-9.6, -0.05, -7.4),
          CinemaVec3(-9.6, -0.05, 14.8),
          CinemaVec3(-9.6, 8.4, 14.8),
          CinemaVec3(-9.6, 8.4, -7.4),
        ],
        sideWallPaint,
      );
    }
    if (cam.eye.x < 9.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          CinemaVec3(9.6, -0.05, -7.4),
          CinemaVec3(9.6, -0.05, 14.8),
          CinemaVec3(9.6, 8.4, 14.8),
          CinemaVec3(9.6, 8.4, -7.4),
        ],
        sideWallPaint,
      );
    }

    if (cam.eye.y < 8.0) {
      _drawQuad(
        canvas,
        cam,
        const [
          CinemaVec3(-9.6, 8.4, -7.4),
          CinemaVec3(9.6, 8.4, -7.4),
          CinemaVec3(9.6, 8.4, 14.8),
          CinemaVec3(-9.6, 8.4, 14.8),
        ],
        Paint()..color = const Color(0xFF0D0B11),
      );
    }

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
            CinemaVec3(x, 1.8, z0),
            CinemaVec3(x, 1.8, z1),
            CinemaVec3(x, 4.4, z1),
            CinemaVec3(x, 4.4, z0),
          ],
          Paint()..color = panelColors[i % panelColors.length],
          stroke: Paint()
            ..color = const Color(0x33E12D39)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8,
        );
      }
      _drawQuad(
        canvas,
        cam,
        [
          CinemaVec3(side * 6.5, 0.14, -6.2),
          CinemaVec3(side * 6.38, 0.14, -6.2),
          CinemaVec3(side * 6.38, 0.14, 7.0),
          CinemaVec3(side * 6.5, 0.14, 7.0),
        ],
        Paint()..color = const Color(0xAA9E2031),
      );
    }
  }

  void _drawCinemaScreen(Canvas canvas, CinemaCamera3D cam) {
    _drawQuad(
      canvas,
      cam,
      const [
        CinemaVec3(-5.25, 1.35, -6.95),
        CinemaVec3(5.25, 1.35, -6.95),
        CinemaVec3(5.25, 6.25, -6.95),
        CinemaVec3(-5.25, 6.25, -6.95),
      ],
      Paint()..color = const Color(0xFF231C21),
      stroke: Paint()
        ..color = const Color(0xFF5D1824)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    for (final side in const [-1.0, 1.0]) {
      for (int fold = 0; fold < 4; fold++) {
        final x0 = side * (5.25 + fold * 0.34);
        final x1 = side * (5.25 + (fold + 1) * 0.34);
        final zDepth = -6.75 + (fold.isEven ? 0.12 : 0.0);
        _drawQuad(
          canvas,
          cam,
          [
            CinemaVec3(x0, 1.25, zDepth),
            CinemaVec3(x1, 1.25, -6.85),
            CinemaVec3(x1, 6.35, -6.85),
            CinemaVec3(x0, 6.35, zDepth),
          ],
          Paint()
            ..color = fold.isEven
                ? const Color(0xFF7A1427)
                : const Color(0xFF550E1C),
        );
      }
    }

    final tl = cam.project(const CinemaVec3(-4.95, 6.0, -6.82));
    final tr = cam.project(const CinemaVec3(4.95, 6.0, -6.82));
    final br = cam.project(const CinemaVec3(4.95, 1.6, -6.82));
    final bl = cam.project(const CinemaVec3(-4.95, 1.6, -6.82));
    if (tl == null || tr == null || br == null || bl == null) return;

    final screenPath = Path()
      ..moveTo(tl.offset.dx, tl.offset.dy)
      ..lineTo(tr.offset.dx, tr.offset.dy)
      ..lineTo(br.offset.dx, br.offset.dy)
      ..lineTo(bl.offset.dx, bl.offset.dy)
      ..close();

    final glowPulse = 0.24 + 0.06 * math.sin(timeSec * 1.8);
    canvas.drawPath(
      screenPath,
      Paint()
        ..color = AppColors.accent.withValues(alpha: glowPulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26),
    );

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

    canvas.drawPath(
      screenPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final projectorOrigin = cam.project(const CinemaVec3(0, 6.4, 7.6));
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

  void _drawPerspectiveScreenImage(
    Canvas canvas,
    CinemaCamera3D cam,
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
          return cam.project(CinemaVec3(worldX, worldY, z))?.offset;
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

        positions.addAll([p00, p10, p11]);
        texCoords.addAll([t00, t10, t11]);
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

  void _drawTiersAndCarpet(Canvas canvas, CinemaCamera3D cam) {
    final rowCount = room.rows.length;

    for (int i = 0; i < rowCount; i++) {
      final z = -3.2 + i * 1.32;
      final y = i * 0.22;
      _drawQuad(
        canvas,
        cam,
        [
          CinemaVec3(-5.6, y, z - 0.62),
          CinemaVec3(5.6, y, z - 0.62),
          CinemaVec3(5.6, y, z + 0.70),
          CinemaVec3(-5.6, y, z + 0.70),
        ],
        Paint()
          ..color = i.isEven
              ? const Color(0xFF1B151D)
              : const Color(0xFF171219),
      );
      _drawQuad(
        canvas,
        cam,
        [
          CinemaVec3(-5.4, y + 0.015, z - 0.62),
          CinemaVec3(5.4, y + 0.015, z - 0.62),
          CinemaVec3(5.4, y + 0.015, z - 0.56),
          CinemaVec3(-5.4, y + 0.015, z - 0.56),
        ],
        Paint()..color = const Color(0x99C42437),
      );

      for (final side in const [-1.0, 1.0]) {
        final marker = cam.project(CinemaVec3(side * 5.35, y + 0.32, z));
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

    final lastZ = -3.2 + (rowCount - 1) * 1.32 + 0.7;
    final lastY = (rowCount - 1) * 0.22 + 0.02;
    _drawQuad(
      canvas,
      cam,
      [
        const CinemaVec3(-0.32, 0.02, -4.2),
        const CinemaVec3(0.32, 0.02, -4.2),
        CinemaVec3(0.32, lastY, lastZ),
        CinemaVec3(-0.32, lastY, lastZ),
      ],
      Paint()..color = const Color(0xCC5A1220),
    );
  }

  void _drawSeats3D(Canvas canvas, CinemaCamera3D cam) {
    final aisleAfter = room.seatsPerRow ~/ 2;
    final items = <SeatDrawItem>[];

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
        final center = CinemaVec3(x, y, z);
        final rel = center - cam.eye;
        final depth = rel.dot(cam.forward);
        if (depth < 0.35) continue;

        items.add(
          SeatDrawItem(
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

    items.sort((a, b) => b.depth.compareTo(a.depth));

    hitRegionsOut.clear();
    final tempHits = <SeatHitRegion>[];

    for (final s in items) {
      final hitRect = _drawSingleSeat3D(canvas, cam, s);
      if (hitRect != null) {
        tempHits.add(
          SeatHitRegion(
            seatId: s.id,
            rect: hitRect,
            depth: s.depth,
            disabled: s.taken || s.dimmed,
          ),
        );
      }
    }

    tempHits.sort((a, b) => a.depth.compareTo(b.depth));
    hitRegionsOut.addAll(tempHits);
  }

  Rect? _drawSingleSeat3D(Canvas canvas, CinemaCamera3D cam, SeatDrawItem s) {
    final c = s.center;
    final disabled = s.taken || s.dimmed;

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

    const hw = 0.28;
    const backY0 = 0.28;
    const backY1 = 0.88;
    const backZ = 0.16;

    _drawQuad(
      canvas,
      cam,
      [
        CinemaVec3(c.x - hw, c.y + 0.28, c.z - 0.24),
        CinemaVec3(c.x + hw, c.y + 0.28, c.z - 0.24),
        CinemaVec3(c.x + hw, c.y + 0.28, c.z + 0.14),
        CinemaVec3(c.x - hw, c.y + 0.28, c.z + 0.14),
      ],
      Paint()..color = topColor,
    );
    _drawQuad(
      canvas,
      cam,
      [
        CinemaVec3(c.x - hw, c.y + 0.14, c.z - 0.24),
        CinemaVec3(c.x + hw, c.y + 0.14, c.z - 0.24),
        CinemaVec3(c.x + hw, c.y + 0.28, c.z - 0.24),
        CinemaVec3(c.x - hw, c.y + 0.28, c.z - 0.24),
      ],
      Paint()..color = sideColor,
    );

    final bTL = cam.project(CinemaVec3(c.x - hw, c.y + backY1, c.z + backZ + 0.06));
    final bTR = cam.project(CinemaVec3(c.x + hw, c.y + backY1, c.z + backZ + 0.06));
    final bBR = cam.project(CinemaVec3(c.x + hw, c.y + backY0, c.z + backZ));
    final bBL = cam.project(CinemaVec3(c.x - hw, c.y + backY0, c.z + backZ));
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

    _drawQuad(
      canvas,
      cam,
      [
        CinemaVec3(c.x - 0.20, c.y + backY1, c.z + backZ + 0.06),
        CinemaVec3(c.x + 0.20, c.y + backY1, c.z + backZ + 0.06),
        CinemaVec3(c.x + 0.20, c.y + backY1 + 0.14, c.z + backZ + 0.10),
        CinemaVec3(c.x - 0.20, c.y + backY1 + 0.14, c.z + backZ + 0.10),
      ],
      Paint()..color = topColor,
    );

    for (final side in const [-1.0, 1.0]) {
      final ax = c.x + side * (hw + 0.04);
      _drawQuad(
        canvas,
        cam,
        [
          CinemaVec3(ax - 0.04, c.y + 0.42, c.z - 0.18),
          CinemaVec3(ax + 0.04, c.y + 0.42, c.z - 0.18),
          CinemaVec3(ax + 0.04, c.y + 0.42, c.z + 0.18),
          CinemaVec3(ax - 0.04, c.y + 0.42, c.z + 0.18),
        ],
        Paint()..color = sideColor,
      );
    }

    final bounds = backPath.getBounds().inflate(3.5);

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
  bool shouldRepaint(covariant Cinema3DPainter oldDelegate) => true;
}
