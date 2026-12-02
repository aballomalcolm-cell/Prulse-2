import 'package:flutter/material.dart';

import '../theme.dart';

/// Le baobab de Prulse devant son soleil. Dessiné dans une boîte de 40 x 40.
class BaobabPainter extends CustomPainter {
  const BaobabPainter(this.stamp);

  /// Numéro du thème au moment du dessin (pour redessiner si le thème change).
  final int stamp;

  @override
  void paint(Canvas canvas, Size size) {
    final double k = size.width / 40;
    canvas.save();
    canvas.scale(k);

    canvas.drawCircle(const Offset(20, 18), 14, Paint()..color = PColors.sun);

    final Path trunk = Path()
      ..moveTo(17, 38)
      ..cubicTo(18, 31, 18, 27, 16, 22)
      ..lineTo(24, 22)
      ..cubicTo(22, 27, 22, 31, 23, 38)
      ..close();
    canvas.drawPath(trunk, Paint()..color = PColors.ink);

    void crown(double x, double y, double r) {
      canvas.drawCircle(Offset(x, y), r, Paint()..color = PColors.leaf);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = PColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    crown(12, 15, 6);
    crown(28, 15, 6);
    crown(20, 11, 7);
    crown(20, 18, 6);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BaobabPainter oldDelegate) =>
      oldDelegate.stamp != stamp;
}

/// Le petit logo, prêt à poser dans une page.
class BaobabIcon extends StatelessWidget {
  const BaobabIcon({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo Prulse',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: BaobabPainter(PTheme.stamp)),
      ),
    );
  }
}
