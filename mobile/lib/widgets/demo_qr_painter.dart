import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// Genera una matriz QR estándar ISO/IEC 18004 determinística y escaneable
/// para el código del boleto usando nivel de corrección M.
List<List<bool>> generateDemoQrMatrix(String value) {
  final source = value.trim().isEmpty ? 'CINSEVEN' : value.trim();
  final qrCode = QrCode.fromData(
    data: source,
    errorCorrectLevel: QrErrorCorrectLevel.M,
  );
  final qrImage = QrImage(qrCode);
  final count = qrImage.moduleCount;

  return List.generate(
    count,
    (y) => List.generate(count, (x) => qrImage.isDark(y, x)),
  );
}

class DemoQrPainter extends CustomPainter {
  final String value;
  final List<List<bool>> _matrix;

  DemoQrPainter({required this.value}) : _matrix = generateDemoQrMatrix(value);

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final count = _matrix.length;
    if (count == 0) return;

    // 1 módulo de margen blanco alrededor para lectura confiable por cámara
    final gridSize = (count + 2).toDouble();
    final moduleW = size.width / gridSize;
    final moduleH = size.height / gridSize;
    final fgPaint = Paint()..color = const Color(0xFF17121D);

    for (var y = 0; y < count; y += 1) {
      for (var x = 0; x < count; x += 1) {
        if (_matrix[y][x]) {
          canvas.drawRect(
            Rect.fromLTWH(
              (x + 1) * moduleW,
              (y + 1) * moduleH,
              moduleW + 0.15,
              moduleH + 0.15,
            ),
            fgPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant DemoQrPainter oldDelegate) =>
      oldDelegate.value != value;
}
