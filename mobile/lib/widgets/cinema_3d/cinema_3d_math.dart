import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

enum CameraPreset { overview, screen, aisle, seats, pov }

class CinemaVec3 {
  final double x;
  final double y;
  final double z;

  const CinemaVec3(this.x, this.y, this.z);

  CinemaVec3 operator +(CinemaVec3 o) => CinemaVec3(x + o.x, y + o.y, z + o.z);
  CinemaVec3 operator -(CinemaVec3 o) => CinemaVec3(x - o.x, y - o.y, z - o.z);
  CinemaVec3 operator *(double s) => CinemaVec3(x * s, y * s, z * s);

  double dot(CinemaVec3 o) => x * o.x + y * o.y + z * o.z;

  CinemaVec3 cross(CinemaVec3 o) => CinemaVec3(
        y * o.z - z * o.y,
        z * o.x - x * o.z,
        x * o.y - y * o.x,
      );

  double get length => math.sqrt(x * x + y * y + z * z);

  CinemaVec3 normalized() {
    final len = length;
    if (len < 1e-6) return const CinemaVec3(0, 0, -1);
    return CinemaVec3(x / len, y / len, z / len);
  }

  static CinemaVec3 lerp(CinemaVec3 a, CinemaVec3 b, double t) => CinemaVec3(
        a.x + (b.x - a.x) * t,
        a.y + (b.y - a.y) * t,
        a.z + (b.z - a.z) * t,
      );
}

class ProjectedPoint {
  final Offset offset;
  final double depth;

  const ProjectedPoint(this.offset, this.depth);
}

class SeatHitRegion {
  final String seatId;
  final Rect rect;
  final double depth;
  final bool disabled;

  const SeatHitRegion({
    required this.seatId,
    required this.rect,
    required this.depth,
    required this.disabled,
  });
}

class CinemaTourStop {
  final double at;
  final String caption;
  final double theta;
  final double phi;
  final double radius;
  final CinemaVec3 target;

  const CinemaTourStop({
    required this.at,
    required this.caption,
    required this.theta,
    required this.phi,
    required this.radius,
    required this.target,
  });
}

class CinemaCamera3D {
  final CinemaVec3 eye;
  final CinemaVec3 right;
  final CinemaVec3 up;
  final CinemaVec3 forward;
  final double focal;
  final double cx;
  final double cy;

  CinemaCamera3D({
    required this.eye,
    required CinemaVec3 lookAt,
    required Size size,
    double fovDeg = 46.0,
  })  : forward = (lookAt - eye).normalized(),
        right = (lookAt - eye)
            .normalized()
            .cross(const CinemaVec3(0, 1, 0))
            .normalized(),
        up = (lookAt - eye)
            .normalized()
            .cross(const CinemaVec3(0, 1, 0))
            .normalized()
            .cross((lookAt - eye).normalized())
            .normalized(),
        focal = (size.height * 0.5) / math.tan((fovDeg * math.pi / 180.0) * 0.5),
        cx = size.width * 0.5,
        cy = size.height * 0.52;

  ProjectedPoint? project(CinemaVec3 p) {
    final rel = p - eye;
    final z = rel.dot(forward);
    if (z < 0.25) return null;
    final x = rel.dot(right);
    final y = rel.dot(up);
    final invZ = focal / z;
    return ProjectedPoint(Offset(cx + x * invZ, cy - y * invZ), z);
  }
}

class SeatDrawItem {
  final String id;
  final CinemaVec3 center;
  final double depth;
  final bool selected;
  final bool taken;
  final bool premium;
  final bool dimmed;

  const SeatDrawItem({
    required this.id,
    required this.center,
    required this.depth,
    required this.selected,
    required this.taken,
    required this.premium,
    required this.dimmed,
  });
}
