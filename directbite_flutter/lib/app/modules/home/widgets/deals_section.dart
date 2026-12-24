import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../data/models/menu_content.dart';
import '../../../data/models/menu_models.dart';
import '../../../data/models/restaurant.dart';
import '../controllers/home_controller.dart';

class DealsSection extends StatefulWidget {
  const DealsSection({super.key, required this.controller});

  final HomeController controller;

  @override
  State<DealsSection> createState() => _DealsSectionState();
}

class _DealsSectionState extends State<DealsSection> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final hero = controller.heroRestaurant;
    final heroOffer = controller.heroOffer;
    final deals = controller.dealRestaurants
        .where((restaurant) => restaurant.id != hero?.id)
        .take(4)
        .toList(growable: false);
    final codeOffers = controller.repo.offers
        .where((offer) => offer.code?.trim().isNotEmpty ?? false)
        .toList(growable: false);

    final hasRestaurantDeals =
        (hero != null && heroOffer != null) || deals.isNotEmpty;
    if (!hasRestaurantDeals && codeOffers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasRestaurantDeals) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SectionHeader(
              title: 'Today’s deals',
              subtitle:
                  '${controller.liveOfferCount} live offers · prices in PKR',
              actionLabel: 'Explore',
              onAction: controller.goToBrowse,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 210,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (hero != null && heroOffer != null)
                  _DealHero(
                    restaurant: hero,
                    offer: heroOffer.title,
                    description: heroOffer.description,
                    countdown: countdownToMidnight(),
                    onTap: () => controller.openRestaurant(hero),
                  ),
                for (var i = 0; i < deals.length; i++) ...[
                  const SizedBox(width: 10),
                  _DealCard(
                    restaurant: deals[i],
                    specialItem: _specialItemFor(controller, deals[i]),
                    palette: _palettes[i % _palettes.length],
                    onTap: () => controller.openRestaurant(deals[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (codeOffers.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Promo codes',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.foreground,
              ),
            ),
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 128,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: codeOffers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) =>
                  _PromoCodeCard(offer: codeOffers[index]),
            ),
          ),
        ],
      ],
    );
  }

  MenuItemModel? _specialItemFor(
    HomeController controller,
    Restaurant restaurant,
  ) {
    if (restaurant.id != controller.repo.haveli?.id) return null;
    return controller.repo
        .menuFor(restaurant.id)
        .items
        .firstWhereOrNull(
          (item) => item.name.toLowerCase().contains('family karahi'),
        );
  }

  static const _palettes = [
    _DealPalette(AppColors.accentSoft, AppColors.accent),
    _DealPalette(AppColors.warningSoft, Color(0xFF8A6410)),
    _DealPalette(AppColors.primarySoft, AppColors.primary),
    _DealPalette(AppColors.secondary, AppColors.secondaryForeground),
  ];
}

class _PromoCodeCard extends StatelessWidget {
  const _PromoCodeCard({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final code = offer.code!;
    return SizedBox(
      width: 250,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              offer.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.foreground,
              ),
            ),
            const SizedBox(height: 3),
            Expanded(
              child: Text(
                offer.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9.5,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.4,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Copy $code',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    AppFeedback.success('Copied $code');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DealPalette {
  const _DealPalette(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

class _DealHero extends StatelessWidget {
  const _DealHero({
    required this.restaurant,
    required this.offer,
    required this.description,
    required this.countdown,
    required this.onTap,
  });

  final Restaurant restaurant;
  final String offer;
  final String description;
  final String countdown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 316,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(
                  url: restaurant.image,
                  alt: restaurant.alt,
                  fit: BoxFit.cover,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0x1F000000), Color(0xE62A1F1A)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              restaurant.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const StatusPill(
                            label: 'Ends tonight',
                            tone: StatusTone.warning,
                            icon: Icons.bolt_rounded,
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        offer,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          height: 1.13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 10.5,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.32),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 13,
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  countdown,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: onTap,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.foreground,
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                              ),
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            child: const Text('Order now'),
                          ),
                        ],
                      ),
                    ],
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

class _DealCard extends StatelessWidget {
  const _DealCard({
    required this.restaurant,
    required this.palette,
    required this.onTap,
    this.specialItem,
  });

  final Restaurant restaurant;
  final _DealPalette palette;
  final VoidCallback onTap;
  final MenuItemModel? specialItem;

  @override
  Widget build(BuildContext context) {
    final item = specialItem;
    return SizedBox(
      width: 240,
      child: Material(
        color: palette.background,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: AppImage(
                        url: restaurant.image,
                        alt: restaurant.alt,
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            restaurant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${restaurant.eta} · ${deliveryFeeLabel(restaurant.deliveryFee)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: palette.foreground.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  restaurant.offer ?? 'Offer available',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: palette.foreground,
                  ),
                ),
                if (item != null) ...[
                  const SizedBox(height: 7),
                  Text(
                    money(item.effectivePrice),
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: palette.foreground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Save ${money(item.saving)} · ${item.stockLeft ?? 0} left today',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: palette.foreground.withValues(alpha: 0.74),
                    ),
                  ),
                ],
                const Spacer(),
                Row(
                  children: [
                    Text(
                      'View deal',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: palette.foreground,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
