import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Animated promotional hero card row shown between the app bar and the sheet.
///
/// The carousel advances on its own. Visibility is driven by the parent so the
/// hero can fade/lift away as the sheet expands.
class HomeHeroCarousel extends StatefulWidget {
  const HomeHeroCarousel({
    super.key,
    required this.visibility,
    this.bannerHeight = 178,
  });

  /// 1 = fully visible, 0 = fully hidden.
  final double visibility;
  final double bannerHeight;

  @override
  State<HomeHeroCarousel> createState() => _HomeHeroCarouselState();
}

class _HomeHeroCarouselState extends State<HomeHeroCarousel> {
  static const _interval = Duration(milliseconds: 2500);
  static const _slideDuration = Duration(milliseconds: 520);

  final PageController _pageController = PageController(viewportFraction: 0.91);
  Timer? _timer;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_interval, (_) => _nextPage());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (!mounted || !_pageController.hasClients) return;
    final next = (_current + 1) % _promos.length;
    _pageController.animateToPage(
      next,
      duration: _slideDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibility = widget.visibility.clamp(0.0, 1.0).toDouble();
    final lift = (1 - visibility) * 34;
    final scale = 0.97 + (0.03 * visibility);

    return RepaintBoundary(
      child: Opacity(
        opacity: visibility,
        child: Transform.translate(
          offset: Offset(0, -lift),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: widget.bannerHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _promos.length,
                    onPageChanged: (index) => setState(() => _current = index),
                    itemBuilder: (context, index) =>
                        _HeroBannerCard(promo: _promos[index]),
                  ),
                ),
                const SizedBox(height: 8),
                _CarouselDots(count: _promos.length, current: _current),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _promos = <_Promo>[
    _Promo(
      tag: 'FIRST ORDER',
      title: 'Free delivery\non your first order',
      subtitle: 'Use code DBFIRST at checkout',
      icon: Icons.delivery_dining_rounded,
      start: AppColors.primary,
      end: Color(0xFFE26A32),
      glow: Color(0xFFFFD9C6),
    ),
    _Promo(
      tag: 'LIMITED TIME',
      title: '20% off\nselected kitchens',
      subtitle: 'Discover deals from local favourites',
      icon: Icons.local_offer_rounded,
      start: AppColors.accent,
      end: Color(0xFF56744F),
      glow: Color(0xFFD8E8D2),
    ),
    _Promo(
      tag: 'QUICK BITES',
      title: 'Ready in\n25 minutes',
      subtitle: 'Fast picks when hunger hits',
      icon: Icons.bolt_rounded,
      start: AppColors.foreground,
      end: Color(0xFF5A4136),
      glow: Color(0xFFFBE7DF),
    ),
  ];
}

class _Promo {
  const _Promo({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.start,
    required this.end,
    required this.glow,
  });

  final String tag;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color start;
  final Color end;
  final Color glow;
}

class _HeroBannerCard extends StatelessWidget {
  const _HeroBannerCard({required this.promo});

  final _Promo promo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8, top: 2),
      child: ClipPath(
        clipper: const _WaveClipper(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [promo.start, promo.end],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -26,
                top: -34,
                child: Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    color: promo.glow.withValues(alpha: 0.24),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 36,
                bottom: -44,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.09),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 76, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        promo.tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      promo.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.14,
                        letterSpacing: -0.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      promo.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 11,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 20,
                top: 56,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Icon(promo.icon, size: 27, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarouselDots extends StatelessWidget {
  const _CarouselDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == current
                  ? AppColors.primary
                  : AppColors.border.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper();

  @override
  Path getClip(Size size) {
    final width = size.width;
    final height = size.height;
    const topRadius = 22.0;
    final dip = height * 0.1;

    return Path()
      ..moveTo(0, topRadius)
      ..quadraticBezierTo(0, 0, topRadius, 0)
      ..lineTo(width - topRadius, 0)
      ..quadraticBezierTo(width, 0, width, topRadius)
      ..lineTo(width, height - dip)
      ..quadraticBezierTo(
        width * 0.78,
        height + dip * 0.55,
        width * 0.5,
        height - dip * 0.35,
      )
      ..quadraticBezierTo(
        width * 0.22,
        height - dip * 1.15,
        0,
        height - dip * 0.5,
      )
      ..lineTo(0, topRadius)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
