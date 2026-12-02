import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import '../util.dart';
import 'baobab.dart';
import 'retro.dart';

/// Le radar : le baobab au centre, les gens autour.
///
/// ATTENTION : la place de chaque point est décorative. Nearby ne mesure pas
/// la distance. Un point reste toujours au même endroit pour la même personne.
class RadarView extends StatelessWidget {
  const RadarView({super.key, required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    return RetroBox(
      padding: const EdgeInsets.symmetric(vertical: 6),
      radius: 22,
      shadow: 5,
      child: AspectRatio(
        aspectRatio: 320 / 230,
        child: CustomPaint(painter: _RadarPainter(ids, PTheme.stamp)),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.ids, this.stamp);

  final List<String> ids;

  /// Numéro du thème au moment du dessin (pour redessiner si le thème change).
  final int stamp;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height / 2);
    final double maxR = math.min(size.width, size.height) / 2 - 8;

    _dotRing(canvas, c, maxR, 40);
    _dotRing(canvas, c, maxR * 0.66, 28);

    // Le baobab au centre.
    final double iconSize = maxR * 0.62;
    canvas.save();
    canvas.translate(c.dx - iconSize / 2, c.dy - iconSize / 2);
    BaobabPainter(PTheme.stamp).paint(canvas, Size(iconSize, iconSize));
    canvas.restore();

    // Les gens.
    for (final String id in ids) {
      final int h = stableHash(id);
      final double angle = (h % 360) * math.pi / 180;
      final double fraction = 0.55 + ((h ~/ 360) % 40) / 100; // 0.55 à 0.94
      final Offset p = c +
          Offset(math.cos(angle), math.sin(angle)) * (maxR * fraction);
      canvas.drawCircle(p, 9, Paint()..color = PColors.sunset);
      canvas.drawCircle(
        p,
        9,
        Paint()
          ..color = PColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _dotRing(Canvas canvas, Offset c, double r, int count) {
    final Paint paint = Paint()..color = PColors.sunset;
    for (int i = 0; i < count; i++) {
      final double a = 2 * math.pi * i / count;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, 1.8, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    if (oldDelegate.stamp != stamp) {
      return true;
    }
    if (oldDelegate.ids.length != ids.length) {
      return true;
    }
    for (int i = 0; i < ids.length; i++) {
      if (oldDelegate.ids[i] != ids[i]) {
        return true;
      }
    }
    return false;
  }
}
