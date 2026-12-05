import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Smooth slide + fade entrance animation for cards and sections.
class AnimatedEntrance extends StatelessWidget {
  final Widget child;
  final int delayMs;
  final double offsetY;

  const AnimatedEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 18.0,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 380 + delayMs.clamp(0, 400)),
      curve: Curves.easeOutCubic,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1.0 - value)),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Live status badge with smooth initial pulse animation (test-safe, settles cleanly).
class PulsingLiveBadge extends StatelessWidget {
  final String label;
  final Color color;

  const PulsingLiveBadge({
    super.key,
    this.label = 'LIVE',
    this.color = AppColors.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.7, end: 1.0),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Transform.scale(scale: value, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Maps crop, category, or product names to bundled sample farm photos.
class FarmPhotoResolver {
  static String forText(String text, {String fallback = 'assets/images/hero_farm_help.jpg'}) {
    final q = text.toLowerCase();
    if (q.contains('tomato') || q.contains('capsicum') || q.contains('vegetable')) {
      return 'assets/images/farm_tomatoes.jpg';
    }
    if (q.contains('rice') || q.contains('paddy') || q.contains('masoori') || q.contains('grain')) {
      return 'assets/images/farm_rice_paddy.jpg';
    }
    if (q.contains('chilli') || q.contains('mirchi') || q.contains('turmeric') || q.contains('spice') || q.contains('onion') || q.contains('cotton') || q.contains('kapas')) {
      return 'assets/images/farm_onions_cotton.jpg';
    }
    if (q.contains('tractor') || q.contains('drone') || q.contains('harvester') || q.contains('storage') || q.contains('machinery') || q.contains('irrigation')) {
      return 'assets/images/tractor_drone.jpg';
    }
    if (q.contains('leaf') || q.contains('doctor') || q.contains('scan') || q.contains('disease')) {
      return 'assets/images/crop_doctor_scan.jpg';
    }
    return fallback;
  }

  /// Renders a bundled asset photo with graceful gradient fallback so tests or missing assets never crash.
  static Widget buildPhoto(
    String assetPath, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    BorderRadius? borderRadius,
  }) {
    final img = Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.greenSurface, Color(0xFFD8F3DC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: const Center(
          child: Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 36),
        ),
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius, child: img);
    }
    return img;
  }
}
