import 'package:material_ui/material_ui.dart';

/// Genera una matriz QR determinística 25x25 fiel a DemoQr del frontend web.
List<List<bool>> generateDemoQrMatrix(String value) {
  const size = 25;
  final source = value.isEmpty ? 'CINSEVEN' : value;
  var seed = 17;
  for (final unit in source.codeUnits) {
    seed = ((seed * 31) + unit) & 0xFFFFFFFF;
  }

  final matrix = List.generate(size, (_) => List.filled(size, false));
  final reserved = List.generate(size, (_) => List.filled(size, false));

  void finder(int top, int left) {
    for (var y = -1; y <= 7; y += 1) {
      for (var x = -1; x <= 7; x += 1) {
        final row = top + y;
        final col = left + x;
        if (row < 0 || col < 0 || row >= size || col >= size) continue;
        reserved[row][col] = true;
        matrix[row][col] = y >= 0 &&
            y <= 6 &&
            x >= 0 &&
            x <= 6 &&
            (y == 0 ||
                y == 6 ||
                x == 0 ||
                x == 6 ||
                (x >= 2 && x <= 4 && y >= 2 && y <= 4));
      }
    }
  }

  finder(1, 1);
  finder(1, size - 8);
  finder(size - 8, 1);

  for (var index = 9; index < size - 9; index += 1) {
    reserved[7][index] = true;
    reserved[index][7] = true;
    matrix[7][index] = index % 2 == 0;
    matrix[index][7] = index % 2 == 0;
  }

  for (var col = size - 1; col >= 0; col -= 1) {
    for (var row = size - 1; row >= 0; row -= 1) {
      if (!reserved[row][col]) {
        seed ^= (seed << 13) & 0xFFFFFFFF;
        seed ^= (seed >> 17) & 0xFFFFFFFF;
        seed ^= (seed << 5) & 0xFFFFFFFF;
        matrix[row][col] = (seed & 1) == 1;
      }
    }
  }
  return matrix;
}

class DemoQrPainter extends CustomPainter {
  final String value;
  final List<List<bool>> _matrix;

  DemoQrPainter({required this.value}) : _matrix = generateDemoQrMatrix(value);

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = Colors.white;
    canvas.drawRect(Offset.zero & size, bgPaint);

    const gridSize = 27.0; // 25 módulos + 1 de margen por lado
    final moduleW = size.width / gridSize;
    final moduleH = size.height / gridSize;
    final fgPaint = Paint()..color = const Color(0xFF17121D);

    for (var y = 0; y < _matrix.length; y += 1) {
      for (var x = 0; x < _matrix[y].length; x += 1) {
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
