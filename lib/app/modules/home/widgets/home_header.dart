import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../services/app_state_service.dart';
import '../../../shared/widgets/app_top_bar.dart';
import 'home_search_button.dart';

/// The orange top of Home. While the page scrolls, the search box glides up
/// and shrinks into the app bar, the food drifts away and the curved edge
/// flattens. Pulling the page down stretches it.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.onSearch,
    this.hints = const [],
    this.collapsed = 0,
  });

  final VoidCallback onSearch;

  /// Cuisines the search box suggests in turn.
  final List<String> hints;

  /// 0 is fully open, 1 is a plain app bar.
  final double collapsed;

  static const _curve = 34.0;
  static const _side = 16.0;

  /// The two buttons on the right, with the space before them.
  static const _buttons = 38.0 * 2 + 4 + 12;

  static double minHeight(BuildContext context) =>
      MediaQuery.paddingOf(context).top + AppTopBar.heightWithAddress(context);

  static double _textHeight(BuildContext context) {
    final text = MediaQuery.textScalerOf(context);
    return text.scale(13.5) * 1.35 + text.scale(25) * 1.25;
  }

  static double _searchHeight(BuildContext context) =>
      math.max(MediaQuery.textScalerOf(context).scale(14.5) * 1.3, 22) + 30;

  static double maxHeight(BuildContext context) =>
      (minHeight(context) +
              6 +
              _textHeight(context) +
              14 +
              _searchHeight(context) +
              12 +
              _curve)
          .ceilToDouble();

  /// How far [collapsed] is between two points, from 0 to 1.
  double _between(double start, double end, [Curve curve = Curves.linear]) =>
      curve.transform(((collapsed - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bar = AppTopBar.heightWithAddress(context);
    final openSearch = _searchHeight(context);
    final barSearch = math.min(openSearch, bar - 22);
    final searchHeight = lerpDouble(openSearch, barSearch, collapsed)!;
    final textTop = top + bar + 6;
    final searchTop = lerpDouble(
      textTop + _textHeight(context) + 14,
      top + 10 + (48 - barSearch) / 2,
      collapsed,
    )!;
    // Narrow before it reaches the buttons, so it never slides under them.
    final room = _between(0.2, 0.62, Curves.easeInOut) * _buttons;
    final textGone = _between(0, 0.38);
    final addressGone = _between(0.3, 0.58);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Taller than usual while the page is being pulled down.
          final pull = math.max(
            0.0,
            constraints.maxHeight - maxHeight(context),
          );
          final depth = _curve * (1 - collapsed) + math.min(pull * 0.35, 40);
          return CustomPaint(
            painter: _BarPainter(
              depth: depth,
              shadow: _between(0.8, 1),
              start: AppColors.primaryFill,
              end: AppColors.primaryPressed,
            ),
            child: ClipPath(
              clipper: _CurveClipper(depth),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Stack(
                    children: [
                      if (collapsed < 1)
                        Positioned.fill(
                          child: _DriftingFood(
                            top: top,
                            gone: collapsed,
                            pull: pull,
                          ),
                        ),
                      Positioned(
                        left: _side,
                        right: _side,
                        top: textTop + pull * 0.4 - textGone * 22,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: 1 - textGone,
                            child: Transform.scale(
                              scale: 1 - textGone * 0.12,
                              alignment: Alignment.centerLeft,
                              child: const _Greeting(),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: top,
                        height: bar,
                        child: AppTopBar(
                          showAddress: true,
                          onColor: true,
                          addressGone: addressGone,
                        ),
                      ),
                      Positioned(
                        left: _side,
                        right: _side + room,
                        top: searchTop + pull * 0.6,
                        height: searchHeight,
                        // A new hint does not redraw the whole header.
                        child: RepaintBoundary(
                          child: HomeSearchButton(
                            onTap: onSearch,
                            hints: hints,
                            radius: lerpDouble(16, barSearch / 2, collapsed)!,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  static String _partOfDay(int hour) => switch (hour) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Obx(() {
        final name = Get.find<AppStateService>().customerName.value
            .trim()
            .split(RegExp(r'\s+'))
            .first;
        final hello = _partOfDay(DateTime.now().hour);
        return Text(
          name.isEmpty ? hello : '$hello, $name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            height: 1.35,
            fontWeight: FontWeight.w600,
          ),
        );
      }),
      Semantics(
        header: true,
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'What would you like to eat?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              height: 1.25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
        ),
      ),
    ],
  );
}

/// Faint food behind the text. Each piece moves at its own speed.
class _DriftingFood extends StatelessWidget {
  const _DriftingFood({
    required this.top,
    required this.gone,
    required this.pull,
  });

  final double top;
  final double gone;
  final double pull;

  /// Icon, place from the left (0 to 1), place below the status bar, size,
  /// speed, and how far it turns.
  static const _food = [
    (Icons.local_pizza_rounded, 0.86, 62.0, 84.0, 1.5, 1.1),
    (Icons.ramen_dining_rounded, 0.55, 20.0, 46.0, 0.8, -0.8),
    (Icons.lunch_dining_rounded, 0.30, 150.0, 58.0, 2.1, 0.9),
    (Icons.icecream_rounded, 0.68, 158.0, 48.0, 1.2, -1.2),
    (Icons.local_cafe_rounded, 0.02, 84.0, 50.0, 1.7, -0.7),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (index, (icon, x, y, size, speed, turn)) in _food.indexed)
            Positioned(
              left: x * constraints.maxWidth - size / 2,
              top: top + y - gone * 90 * speed + pull * 0.3 * speed,
              child: TweenAnimationBuilder<double>(
                // They pop in once, one after another.
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : Duration(milliseconds: 500 + index * 110),
                curve: Curves.easeOutBack,
                builder: (context, shown, child) => Transform.rotate(
                  angle:
                      -0.25 + turn * (gone + pull / 300) + (1 - shown) * turn,
                  child: Transform.scale(scale: shown, child: child),
                ),
                child: Icon(
                  icon,
                  size: size,
                  color: Colors.white.withValues(alpha: 0.13 * (1 - gone)),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// The edge is [depth] lower in the middle than at the sides.
Path _curvedEdge(Size size, double depth) => Path()
  ..lineTo(0, size.height - depth)
  ..quadraticBezierTo(
    size.width / 2,
    size.height + depth,
    size.width,
    size.height - depth,
  )
  ..lineTo(size.width, 0)
  ..close();

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.depth,
    required this.shadow,
    required this.start,
    required this.end,
  });

  final double depth;

  /// Only the closed bar floats above the page.
  final double shadow;
  final Color start;
  final Color end;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _curvedEdge(size, depth);
    if (shadow > 0) {
      canvas.drawShadow(path, Colors.black, 5 * shadow, false);
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.depth != depth || old.shadow != shadow;
}

class _CurveClipper extends CustomClipper<Path> {
  const _CurveClipper(this.depth);

  final double depth;

  @override
  Path getClip(Size size) => _curvedEdge(size, depth);

  @override
  bool shouldReclip(_CurveClipper old) => old.depth != depth;
}

/// Keeps [HomeHeader] at the top and closes it as the page scrolls.
class HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  HomeHeaderDelegate({
    required this.minExtent,
    required this.maxExtent,
    required this.onSearch,
    required this.hints,
    required this.isDark,
  });

  @override
  final double minExtent;
  @override
  final double maxExtent;
  final VoidCallback onSearch;
  final List<String> hints;
  final bool isDark;

  @override
  final stretchConfiguration = OverScrollHeaderStretchConfiguration();

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      SizedBox.expand(
        child: HomeHeader(
          onSearch: onSearch,
          hints: hints,
          collapsed: (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0),
        ),
      );

  @override
  bool shouldRebuild(HomeHeaderDelegate old) =>
      old.minExtent != minExtent ||
      old.maxExtent != maxExtent ||
      old.isDark != isDark ||
      old.hints.join() != hints.join();
}
