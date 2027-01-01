import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Photos are often far larger than their place on the screen. Opened in full,
/// a single one can take 100 MB of memory, so each is opened just large enough.
class PhotoSize {
  PhotoSize._();

  /// The width to open a photo in, in real pixels. Wide photos are cropped to
  /// the height, so they need more. Rounded up, so similar places share one.
  static int widthFor(BuildContext context, {double? width, double? height}) {
    final screen = MediaQuery.sizeOf(context).width;
    final shownWidth = width != null && width.isFinite ? width : screen;
    final shownHeight = height != null && height.isFinite ? height : 0.0;
    final needed = math.max(shownWidth, shownHeight * 1.8);
    final pixels = needed * MediaQuery.devicePixelRatioOf(context);
    return (pixels / 200).ceil().clamp(1, 8) * 200;
  }

  /// Unsplash can send a smaller photo, which also saves mobile data.
  static String url(String url, int width) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host != 'images.unsplash.com') return url;
    return uri
        .replace(
          queryParameters: {
            ...uri.queryParameters,
            'w': '$width',
            'q': '75',
            'auto': 'format',
            'fit': 'max',
          }..removeWhere((name, _) => name == 'h' || name == 'dpr'),
        )
        .toString();
  }
}
