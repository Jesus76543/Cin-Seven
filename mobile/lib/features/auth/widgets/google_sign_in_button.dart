import 'package:material_ui/material_ui.dart';

/// Botón oficial estilo Google Identity (logo "G" de 4 colores + tipografía limpia).
class GoogleSignInButton extends StatelessWidget {
  final bool isDark;
  final bool busy;
  final String label;
  final VoidCallback onPressed;

  const GoogleSignInButton({
    super.key,
    required this.isDark,
    required this.busy,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isDark ? const Color(0xFF131314) : Colors.white;
    final borderColor =
        isDark ? const Color(0xFF8E918F) : const Color(0xFFDADCE0);
    final textColor =
        isDark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        onTap: busy ? null : onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CustomPaint(painter: _GoogleLogoPainter()),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: busy ? textColor.withValues(alpha: 0.5) : textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final radius = s * 0.42;
    final stroke = s * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, -2.55, 1.95, false, arcPaint(const Color(0xFFEA4335)));
    canvas.drawArc(rect, 2.55, 1.18, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 0.60, 1.95, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, -0.05, 0.72, false, arcPaint(const Color(0xFF4285F4)));

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx,
        center.dy - stroke * 0.48,
        radius + stroke * 0.48,
        stroke * 0.96,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
