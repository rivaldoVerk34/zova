import 'package:flutter/material.dart';

class NeonProgress extends StatelessWidget {
  final double progress;
  final Color color;
  final double height;
  final bool animate;

  const NeonProgress({
    super.key,
    required this.progress,
    this.color = const Color(0xFFFF6B6B),
    this.height = 8.0,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget progressBar(double value) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Container(
                  width: constraints.maxWidth * value.clamp(0.0, 1.0),
                  height: height,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(height / 2),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.6),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                      BoxShadow(
                        color: color.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    if (animate) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: progress),
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => progressBar(value),
      );
    }

    return progressBar(progress);
  }
}
