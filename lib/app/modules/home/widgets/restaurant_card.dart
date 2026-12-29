import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/verified_badge.dart';
import '../../../data/models/restaurant.dart';
import '../../../services/order_service.dart';

class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.isFavorite,
    required this.onFavorite,
    required this.onTap,
    this.horizontal = false,
    this.heroTag,
  });

  final Restaurant restaurant;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onTap;
  final bool horizontal;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: horizontal ? _buildHorizontal(context) : _buildVertical(context),
    );
  }

  Widget _buildVertical(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 148,
          width: double.infinity,
          child: _imageStack(
            context,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titleRow(context),
                const SizedBox(height: 3),
                Text(
                  restaurant.cuisinesText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${restaurant.reviewLabel} · Min ${money(restaurant.minOrder)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 9),
                _metaRow(),
                if (restaurant.hasOffer) ...[
                  const SizedBox(height: 9),
                  _offerLine(context),
                ],
                const Spacer(),
                Row(
                  children: [
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: StatusPill(
                          label: restaurant.isOpen
                              ? 'Open now'
                              : restaurant.statusLabel,
                          tone: restaurant.isBusy
                              ? StatusTone.warning
                              : restaurant.isOpen
                              ? StatusTone.success
                              : StatusTone.danger,
                          showDot: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      restaurant.priceLevel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
                if (_deliverySummary.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    _deliverySummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontal(BuildContext context) {
    return SizedBox(
      // Taller when the phone's text size is larger.
      height: math.max(166, MediaQuery.textScalerOf(context).scale(166)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 124,
            child: _imageStack(
              context,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(20),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titleRow(context),
                  const SizedBox(height: 3),
                  Text(
                    restaurant.cuisinesText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${restaurant.reviewLabel} · Min ${money(restaurant.minOrder)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _metaRow(compact: true),
                  if (restaurant.hasOffer) ...[
                    const SizedBox(height: 7),
                    _offerLine(context),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: StatusPill(
                            label: restaurant.isOpen
                                ? 'Open now'
                                : restaurant.statusLabel,
                            tone: restaurant.isBusy
                                ? StatusTone.warning
                                : restaurant.isOpen
                                ? StatusTone.success
                                : StatusTone.danger,
                            showDot: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        restaurant.priceLevel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                  if (_deliverySummary.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      _deliverySummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _deliverySummary {
    final zones = restaurant.zones.take(2).join(', ');
    final moreZones = restaurant.zones.length > 2
        ? ' +${restaurant.zones.length - 2}'
        : '';
    final area = zones.isEmpty ? '' : 'Delivers to $zones$moreZones';
    final closing = restaurant.isClosed
        ? (restaurant.opensAt?.trim().isNotEmpty ?? false)
              ? 'Opens ${restaurant.opensAt}'
              : 'Closed now'
        : restaurant.closesAt.trim().isEmpty
        ? ''
        : 'Closes ${restaurant.closesAt}';
    return [closing, area].where((part) => part.isNotEmpty).join(' · ');
  }

  Widget _imageStack(
    BuildContext context, {
    required BorderRadius borderRadius,
  }) {
    final image = AppImage(
      url: restaurant.image,
      alt: restaurant.alt,
      fit: BoxFit.cover,
      borderRadius: borderRadius,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        heroTag == null ? image : Hero(tag: heroTag!, child: image),
        if (restaurant.isClosed)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: borderRadius,
              child: Container(
                color: Colors.black.withValues(alpha: 0.48),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(8),
                child: StatusPill(
                  label: restaurant.opensAt == null
                      ? 'Closed'
                      : 'Opens ${restaurant.opensAt}',
                  tone: StatusTone.warning,
                  icon: Icons.schedule_rounded,
                ),
              ),
            ),
          ),
        if (restaurant.hasOffer)
          Positioned(
            top: 9,
            left: 9,
            right: 36,
            child: Align(
              alignment: Alignment.topLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  restaurant.offer!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: 8,
          right: 8,
          child: _FavoriteButton(
            isFavorite: isFavorite,
            onTap: onFavorite,
            restaurantName: restaurant.name,
          ),
        ),
      ],
    );
  }

  Widget _titleRow(BuildContext context, {bool showFavorite = false}) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  restaurant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              if (restaurant.verified) ...[
                const SizedBox(width: 5),
                const VerifiedBadge(compact: true),
              ],
            ],
          ),
        ),
        if (showFavorite)
          _FavoriteButton(
            isFavorite: isFavorite,
            onTap: onFavorite,
            restaurantName: restaurant.name,
            small: true,
          ),
      ],
    );
  }

  Widget _metaRow({bool compact = false}) {
    final effective = Get.isRegistered<OrderService>()
        ? (Get.find<OrderService>().effectiveRating(
                restaurant.slug,
                restaurant.rating,
              ) ??
              restaurant.rating)
        : restaurant.rating;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MetaItem(
            icon: Icons.star_rounded,
            label: ratingText(effective),
            color: AppColors.warning,
            bold: true,
          ),
          const _Dot(),
          _MetaItem(
            icon: Icons.schedule_rounded,
            label: restaurant.eta,
            compact: compact,
          ),
          const _Dot(),
          _MetaItem(
            icon: Icons.delivery_dining_rounded,
            label: feeValueLabel(restaurant.deliveryFee),
            compact: compact,
          ),
        ],
      ),
    );
  }

  Widget _offerLine(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.local_offer_rounded,
          size: 12,
          color: AppColors.accent,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            restaurant.offer!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.isFavorite,
    required this.onTap,
    required this.restaurantName,
    this.small = false,
  });

  final bool isFavorite;
  final VoidCallback onTap;
  final String restaurantName;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 30.0 : 32.0;
    return Material(
      color: Colors.transparent,
      child: Tooltip(
        message: isFavorite ? 'Remove from favorites' : 'Save to favorites',
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: isFavorite
                  ? AppColors.primarySoft
                  : Colors.white.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: AnimatedScale(
              scale: isFavorite ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: small ? 15 : 16.5,
                color: isFavorite ? AppColors.primary : AppColors.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.label,
    this.color = AppColors.mutedForeground,
    this.bold = false,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool bold;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: compact ? 12.5 : 13.5, color: color),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? AppColors.foreground : AppColors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        width: 2.5,
        height: 2.5,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.border,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
