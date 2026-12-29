import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';

/// Animated promotional hero card row shown between the app bar and the sheet.
///
/// The cards come from the `home_banners` table, edited in the admin panel.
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
  static const _cacheKey = 'directbite.home_banners.v1';

  Timer? _timer;
  int _current = 0;
  List<_Promo> _promos = const [_welcome];
  RealtimeChannel? _channel;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_interval, (_) => _nextPage());
    // Show the last saved cards at once, then fetch the newest ones.
    final saved = GetStorage().read(_cacheKey);
    if (saved is List) _promos = _fromRows(saved);
    _load();
    _listenForChanges();
    _lifecycle = AppLifecycleListener(onResume: _load);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    final channel = _channel;
    if (channel != null) Supabase.instance.client.removeChannel(channel);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await Supabase.instance.client
          .from('home_banners')
          .select()
          .order('sort_order', ascending: true)
          .order('created_at', ascending: true);
      GetStorage().write(_cacheKey, rows);
      if (!mounted) return;
      setState(() {
        _promos = _fromRows(rows);
        if (_current >= _promos.length) _current = _promos.length - 1;
      });
    } catch (e) {
      debugPrint('Could not load home cards: $e');
    }
  }

  void _listenForChanges() {
    try {
      _channel = Supabase.instance.client
          .channel('home-banners-live')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'home_banners',
            callback: (_) => _load(),
          )
          .subscribe();
    } catch (_) {
      // Supabase is not configured: keep the welcome card.
    }
  }

  List<_Promo> _fromRows(List<dynamic> rows) {
    final cards = <_Promo>[
      for (final row in rows)
        if (row is Map && row['is_active'] == true) _Promo.fromRow(row),
    ];
    return cards.isEmpty ? const [_welcome] : cards;
  }

  void _nextPage() {
    if (!mounted || !_pageController.hasClients || _promos.length < 2) return;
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

  /// Shown before the first load, or when the admin has hidden every card.
  static const _welcome = _Promo(
    tag: 'DIRECTBITE',
    title: 'Order from\nlocal kitchens',
    subtitle: 'Fresh food, straight from the restaurant',
    icon: Icons.restaurant_rounded,
    start: AppColors.primary,
    end: Color(0xFFE26A32),
    glow: Color(0xFFFFD9C6),
  );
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
    this.imageUrl,
  });

  factory _Promo.fromRow(Map<dynamic, dynamic> row) {
    // These names must match the ones in the admin panel.
    const icons = <String, IconData>{
      'delivery': Icons.delivery_dining_rounded,
      'offer': Icons.local_offer_rounded,
      'bolt': Icons.bolt_rounded,
      'food': Icons.restaurant_rounded,
      'gift': Icons.card_giftcard_rounded,
      'star': Icons.star_rounded,
    };
    const themes = <String, List<Color>>{
      'orange': [AppColors.primary, Color(0xFFE26A32), Color(0xFFFFD9C6)],
      'green': [AppColors.accent, Color(0xFF56744F), Color(0xFFD8E8D2)],
      'brown': [AppColors.foreground, Color(0xFF5A4136), Color(0xFFFBE7DF)],
      'red': [Color(0xFF9F1D20), Color(0xFFD0453B), Color(0xFFFFD6D3)],
      'blue': [Color(0xFF1F3F73), Color(0xFF3B68A8), Color(0xFFD6E4FA)],
    };
    final colors = themes[row['theme']] ?? themes['orange']!;
    final image = row['image_url']?.toString().trim() ?? '';
    return _Promo(
      tag: row['tag']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      subtitle: row['subtitle']?.toString() ?? '',
      icon: icons[row['icon']] ?? Icons.delivery_dining_rounded,
      start: colors[0],
      end: colors[1],
      glow: colors[2],
      imageUrl: image.isEmpty ? null : image,
    );
  }

  final String tag;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color start;
  final Color end;
  final Color glow;
  final String? imageUrl;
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
              if (promo.imageUrl != null)
                Positioned.fill(
                  child: Image.network(
                    promo.imageUrl!,
                    fit: BoxFit.cover,
                    color: Colors.black.withValues(alpha: 0.45),
                    colorBlendMode: BlendMode.darken,
                    // A broken link simply leaves the coloured background.
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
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
                child: LayoutBuilder(
                  builder: (context, box) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: box.maxWidth,
                      child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (promo.tag.isNotEmpty)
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
                          fontSize: 11,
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
                  ),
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
