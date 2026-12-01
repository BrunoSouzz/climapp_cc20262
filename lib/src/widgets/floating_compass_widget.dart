import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Bússola flutuante estilo Google Maps; ao tocar, alinha o mapa ao Norte.
class FloatingCompassWidget extends StatelessWidget {
  const FloatingCompassWidget({
    required this.heading,
    this.onTap,
    super.key,
  });

  final double heading;
  final VoidCallback? onTap;

  static const List<String> _directions = [
    'N',
    'NE',
    'L',
    'SE',
    'S',
    'SO',
    'O',
    'NO',
  ];

  static String cardinalFromHeading(double heading) {
    final double normalized = (heading % 360 + 360) % 360;
    final int index = ((normalized + 22.5) ~/ 45) % 8;
    return _directions[index];
  }

  @override
  Widget build(BuildContext context) {
    final double normalizedHeading = (heading % 360 + 360) % 360;
    final double headingRadians = normalizedHeading * (math.pi / 180);
    final String cardinal = cardinalFromHeading(normalizedHeading);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: 'Alinhar mapa ao Norte',
          child: Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: <Color>[Color(0xFF00457D), Color(0xFF05051F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: const Color(0xFF7693FF).withValues(alpha: 0.75),
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'N',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Transform.rotate(
                    angle: -headingRadians,
                    child: CustomPaint(
                      painter: _CompassNeedlePainter(),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${normalizedHeading.toStringAsFixed(0)}° $cardinal',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompassNeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    final ringPaint = Paint()
      ..color = const Color(0xFF7693FF).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, radius - 1, ringPaint);

    // Ponta Norte (vermelha, aponta exatamente para cima em 0°)
    final northPath = Path()
      ..moveTo(center.dx, center.dy - radius + 2)
      ..lineTo(center.dx + radius * 0.28, center.dy)
      ..lineTo(center.dx - radius * 0.28, center.dy)
      ..close();
    canvas.drawPath(
      northPath,
      Paint()
        ..color = Colors.redAccent
        ..style = PaintingStyle.fill,
    );

    // Ponta Sul (azul clara/branca)
    final southPath = Path()
      ..moveTo(center.dx, center.dy + radius - 2)
      ..lineTo(center.dx + radius * 0.28, center.dy)
      ..lineTo(center.dx - radius * 0.28, center.dy)
      ..close();
    canvas.drawPath(
      southPath,
      Paint()
        ..color = const Color(0xFFDCE6FF)
        ..style = PaintingStyle.fill,
    );

    // Pivô central
    canvas.drawCircle(
      center,
      2.6,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
