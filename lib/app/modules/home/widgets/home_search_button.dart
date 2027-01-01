import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/motion.dart';

/// Looks like a search box and opens the real one in Browse. It suggests the
/// [hints] in turn.
class HomeSearchButton extends StatefulWidget {
  const HomeSearchButton({
    super.key,
    required this.onTap,
    this.hints = const [],
    this.radius = 14,
  });

  final VoidCallback onTap;
  final List<String> hints;
  final double radius;

  @override
  State<HomeSearchButton> createState() => _HomeSearchButtonState();
}

class _HomeSearchButtonState extends State<HomeSearchButton> {
  static const _label = 'Search restaurants or dishes';
  late final Timer _timer;
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      // Not while another tab or page is open, or with "Reduce Motion".
      if (!mounted || widget.hints.isEmpty || Motion.isOff(context)) return;
      if (!TickerMode.valuesOf(context).enabled) return;
      setState(() => _turn++);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = _turn % (widget.hints.length + 1);
    final text = index == 0 ? _label : 'Search for ${widget.hints[index - 1]}';
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      side: BorderSide(color: AppColors.border),
    );
    return Semantics(
      button: true,
      label: _label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: CardShadow(
        radius: widget.radius,
        child: Material(
          color: AppColors.card,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            customBorder: shape,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 22,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    // The old hint leaves upwards as the next comes up.
                    child: AnimatedSwitcher(
                      duration: Motion.of(context, Motion.normal),
                      switchInCurve: Motion.curve,
                      switchOutCurve: Motion.curve,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previous, ?current],
                      ),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: Offset(
                              0,
                              child.key == ValueKey(_turn) ? 0.8 : -0.8,
                            ),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        text,
                        key: ValueKey(_turn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
