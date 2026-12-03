import 'package:flutter/material.dart';

class FeatureIconBadge extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  final double size;

  const FeatureIconBadge({
    super.key,
    required this.icon,
    required this.colors,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.32),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Kilau halus di sudut kiri atas (efek glossy)
          Positioned(
            top: 4,
            left: 6,
            right: 6,
            child: Container(
              height: size * 0.28,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * 0.25),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.35),
                    Colors.white.withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Icon(icon, color: Colors.white, size: size * 0.5),
        ],
      ),
    );
  }
}
