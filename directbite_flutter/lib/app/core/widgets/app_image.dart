import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A network image with a soft, animated placeholder and a graceful fallback.
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.url,
    this.alt = '',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackIcon = Icons.restaurant_rounded,
    this.backgroundColor,
  });

  final String url;
  final String alt;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.zero;
    final fallback = _Fallback(
      icon: fallbackIcon,
      backgroundColor: backgroundColor,
    );

    return Semantics(
      label: alt,
      image: true,
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox(
          width: width,
          height: height,
          child: url.trim().isEmpty
              ? fallback
              : CachedNetworkImage(
                  imageUrl: url,
                  fit: fit,
                  width: width,
                  height: height,
                  fadeInDuration: const Duration(milliseconds: 240),
                  fadeOutDuration: const Duration(milliseconds: 120),
                  placeholder: (_, __) => PulseBox(
                    borderRadius: radius == BorderRadius.zero ? null : radius,
                  ),
                  errorWidget: (_, __, ___) => fallback,
                ),
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.icon, this.backgroundColor});

  final IconData icon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            backgroundColor ?? AppColors.secondary,
            backgroundColor ?? AppColors.muted,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 30, color: AppColors.mutedForeground),
    );
  }
}

/// Pulsing placeholder used while images and demo data load.
class PulseBox extends StatefulWidget {
  const PulseBox({super.key, this.borderRadius, this.height, this.width});

  final BorderRadius? borderRadius;
  final double? height;
  final double? width;

  @override
  State<PulseBox> createState() => _PulseBoxState();
}

class _PulseBoxState extends State<PulseBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            color: Color.lerp(
              AppColors.muted,
              AppColors.secondary,
              _controller.value,
            ),
          ),
        );
      },
    );
  }
}
