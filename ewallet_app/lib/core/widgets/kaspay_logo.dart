import 'package:flutter/material.dart';

class KaspayLogo extends StatelessWidget {
  final double size;
  final bool showBadge;

  const KaspayLogo({
    super.key,
    this.size = 72,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D5AFE), Color(0xFF651FFF), Color(0xFF00BFA5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3D5AFE).withOpacity(0.35),
            blurRadius: size * 0.24,
            offset: Offset(0, size * 0.1),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Aksen geometris halus di latar belakang
          CustomPaint(
            size: Size(size, size),
            painter: _KaspayPatternPainter(),
          ),
          // Huruf K modern bergaya tegas
          Text(
            'K',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.58,
              fontWeight: FontWeight.w900,
              height: 1,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.22),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          // Titik aksen blockchain di pojok kanan atas
          if (showBadge)
            Positioned(
              top: size * 0.14,
              right: size * 0.14,
              child: Container(
                width: size * 0.15,
                height: size * 0.15,
                decoration: BoxDecoration(
                  color: const Color(0xFF64FFDA),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: size * 0.025),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KaspayPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.03;

    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.25)
      ..lineTo(size.width * 0.5, size.height * 0.12)
      ..lineTo(size.width * 0.82, size.height * 0.28);

    canvas.drawPath(path, paint);

    final bottomArc = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.82),
      size.width * 0.22,
      bottomArc,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
