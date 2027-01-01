import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/photo_size.dart';
import '../../../core/theme/app_colors.dart';

/// Announcement cards from the `home_banners` table, edited in the admin panel.
/// They move on by themselves until the customer swipes.
class HomeBanner extends StatefulWidget {
  const HomeBanner({super.key});

  @override
  State<HomeBanner> createState() => _HomeBannerState();
}

class _HomeBannerState extends State<HomeBanner> {
  static const _interval = Duration(seconds: 6);
  static const _slideDuration = Duration(milliseconds: 450);

  final PageController _pageController = PageController();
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
    if (MediaQuery.disableAnimationsOf(context)) return;
    // Another tab or page is open.
    if (!TickerMode.valuesOf(context).enabled) return;
    final next = (_current + 1) % _promos.length;
    _pageController.animateToPage(
      next,
      duration: _slideDuration,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          SizedBox(
            // Taller when the phone's text size is larger.
            height: MediaQuery.textScalerOf(context).scale(128),
            child: Listener(
              onPointerDown: (_) => _timer?.cancel(),
              child: PageView.builder(
                controller: _pageController,
                itemCount: _promos.length,
                onPageChanged: (index) => setState(() => _current = index),
                itemBuilder: (context, index) => _BannerCard(_promos[index]),
              ),
            ),
          ),
          if (_promos.length > 1) ...[
            const SizedBox(height: 10),
            _CarouselDots(count: _promos.length, current: _current),
          ],
        ],
      ),
    );
  }

  /// Shown before the first load, or when the admin has hidden every card.
  static const _welcome = _Promo(
    tag: 'DIRECTBITE',
    title: 'Order from\nlocal kitchens',
    subtitle: 'Fresh food, straight from the restaurant',
    icon: Icons.restaurant_rounded,
    theme: 'orange',
  );
}

class _Promo {
  const _Promo({
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.theme,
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
    final image = row['image_url']?.toString().trim() ?? '';
    return _Promo(
      tag: row['tag']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      subtitle: row['subtitle']?.toString() ?? '',
      icon: icons[row['icon']] ?? Icons.delivery_dining_rounded,
      theme: row['theme']?.toString() ?? '',
      imageUrl: image.isEmpty ? null : image,
    );
  }

  final String tag;
  final String title;
  final String subtitle;
  final IconData icon;
  final String theme;
  final String? imageUrl;

  /// White text goes on top. The names must match the ones in the admin panel.
  Color get color => switch (theme) {
    'green' => AppColors.accentFill,
    'brown' => AppColors.inverse,
    'red' => const Color(0xFF9F1D20),
    'blue' => const Color(0xFF1F3F73),
    _ => AppColors.primaryFill,
  };
}

class _BannerCard extends StatelessWidget {
  const _BannerCard(this.promo);

  final _Promo promo;

  @override
  Widget build(BuildContext context) {
    final pixels = PhotoSize.widthFor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: promo.color,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (promo.imageUrl != null)
                Image.network(
                  PhotoSize.url(promo.imageUrl!, pixels),
                  cacheWidth: pixels,
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.5),
                  colorBlendMode: BlendMode.darken,
                  // A broken link simply leaves the coloured background.
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (promo.tag.isNotEmpty)
                            Text(
                              promo.tag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            promo.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              height: 1.2,
                              letterSpacing: -0.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (promo.subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              promo.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (promo.imageUrl == null) ...[
                      const SizedBox(width: 12),
                      Icon(promo.icon, size: 44, color: Colors.white),
                    ],
                  ],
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
