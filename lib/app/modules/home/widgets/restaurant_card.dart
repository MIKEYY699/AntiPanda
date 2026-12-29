import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/restaurant.dart';
import '../../../services/order_service.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/app_card.dart';

/// One restaurant, in Home and in Browse. It shows only what helps to choose;
/// minimum order, areas and opening hours are on the restaurant's own page.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    this.showOffer = false,
    this.isFavorite = false,
    this.onFavorite,
    this.heroTag,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final bool showOffer;
  final bool isFavorite;

  /// Leave out to hide the heart.
  final VoidCallback? onFavorite;
  final String? heroTag;

  static const double _verticalPadding = 8;

  double get _imageSize => onFavorite == null ? 76 : 92;

  /// Tall enough for all four lines at the phone's text size.
  static double gridHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(80).clamp(92, 400).toDouble() +
      _verticalPadding * 2;

  @override
  Widget build(BuildContext context) {
    final rating =
        Get.find<OrderService>().effectiveRating(
          restaurant.slug,
          restaurant.rating,
        ) ??
        restaurant.rating;
    // Say something about opening only when it affects ordering.
    final notice = restaurant.isClosed || restaurant.isBusy
        ? restaurant.statusLabel
        : null;
    final image = CardShadow(
      radius: 14,
      child: AppImage(
        url: restaurant.image,
        alt: restaurant.alt,
        width: _imageSize,
        height: _imageSize,
        borderRadius: BorderRadius.circular(14),
      ),
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: _verticalPadding,
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Opacity(
                  opacity: restaurant.isClosed ? 0.5 : 1,
                  child: heroTag == null
                      ? image
                      : Hero(tag: heroTag!, child: image),
                ),
                if (onFavorite != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _FavoriteButton(
                      isFavorite: isFavorite,
                      onTap: onFavorite!,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.name,
                        ),
                      ),
                      if (rating > 0) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.warning,
                          semanticLabel: 'Rating',
                        ),
                        const SizedBox(width: 2),
                        Text(
                          ratingText(rating),
                          style: AppText.name.copyWith(fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                  _line(restaurant.cuisines.take(2).join(', ')),
                  _line(
                    notice ?? '${restaurant.eta} · ${restaurant.feeLabel}',
                    color: notice == null ? null : AppColors.warning,
                  ),
                  if (showOffer && restaurant.hasOffer)
                    _line(restaurant.offer!.trim(), color: AppColors.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(String text, {Color? color}) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: color == null
        ? AppText.detail
        : AppText.detail.copyWith(color: color, fontWeight: FontWeight.w700),
  );
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isFavorite ? 'Remove from favourites' : 'Save to favourites',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // The area that reacts is larger than the circle that shows.
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 12),
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
            ),
            child: Pop(
              child: Icon(
                isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                key: ValueKey(isFavorite),
                size: 16,
                color: isFavorite ? AppColors.primary : AppColors.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
