import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/motion.dart';
import '../../shell/controllers/shell_controller.dart';

/// A small burger that peeks out of an empty basket. It comes up each time the
/// cart opens, and again when it is tapped.
class HungryBasket extends StatefulWidget {
  const HungryBasket({super.key});

  @override
  State<HungryBasket> createState() => _HungryBasketState();
}

class _HungryBasketState extends State<HungryBasket>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _rise = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 1, curve: Curves.easeOutBack),
  );
  Worker? _tabs;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<ShellController>()) {
      _tabs = ever(Get.find<ShellController>().currentIndex, (tab) {
        if (tab == ShellController.cartTab) _peek();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _peek());
  }

  void _peek() {
    if (!mounted) return;
    if (Motion.isOff(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _tabs?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      onTap: _peek,
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(220, 200),
          painter: _BasketPainter(
            rise: _rise,
            basket: AppColors.primaryFill,
            dark: AppColors.isDark,
          ),
        ),
      ),
    ),
  );
}

class _BasketPainter extends CustomPainter {
  _BasketPainter({required this.rise, required this.basket, required this.dark})
    : super(repaint: rise);

  /// 0 is hidden in the basket, 1 is looking out.
  final Animation<double> rise;
  final Color basket;
  final bool dark;

  static const _bun = Color(0xFFE9A54B);
  static const _bunShade = Color(0xFFD48A31);
  static const _ink = Color(0xFF2A1F1A);

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(34, 182, 152, 13),
      fill..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
    );
    _handle(canvas);

    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(0, -40, 220, 106));
    canvas.translate(0, 84 * (1 - rise.value));
    _burger(canvas);
    canvas.restore();

    _basket(canvas);
    // The hands hold on to the edge once it is up.
    final grip = rise.value.clamp(0.0, 1.0);
    for (final x in const [90.0, 158.0]) {
      final hand = Rect.fromCenter(
        center: Offset(x, 103),
        width: 17 * grip,
        height: 21 * grip,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(hand, const Radius.circular(9)),
        fill..color = _bunShade,
      );
    }
  }

  void _handle(Canvas canvas) => canvas.drawPath(
    Path()
      ..moveTo(44, 104)
      ..lineTo(58, 56)
      ..quadraticBezierTo(61, 46, 71, 46)
      ..lineTo(84, 46)
      ..quadraticBezierTo(94, 46, 97, 56)
      ..lineTo(110, 104),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = dark ? const Color(0xFF8A776B) : const Color(0xFF4A3B33),
  );

  void _burger(Canvas canvas) {
    final fill = Paint();
    void layer(double top, double height, double inset, Color color) =>
        canvas.drawRRect(
          RRect.fromLTRBR(
            76 + inset,
            top,
            172 - inset,
            top + height,
            Radius.circular(height / 2),
          ),
          fill..color = color,
        );
    layer(94, 18, 3, const Color(0xFF6B3A22)); // the patty
    layer(88, 10, 0, const Color(0xFFF6C445)); // cheese
    final lettuce = Path()..moveTo(73, 84);
    for (var x = 73.0; x < 175; x += 17) {
      lettuce.quadraticBezierTo(x + 8.5, 101, x + 17, 84);
    }
    canvas.drawPath(lettuce..close(), fill..color = const Color(0xFF6FAE4E));

    // The top bun is its face.
    canvas.drawPath(
      Path()
        ..moveTo(76, 80)
        ..cubicTo(76, 38, 98, 18, 124, 18)
        ..cubicTo(150, 18, 172, 38, 172, 80)
        ..quadraticBezierTo(172, 88, 163, 88)
        ..lineTo(85, 88)
        ..quadraticBezierTo(76, 88, 76, 80)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bun, _bunShade],
        ).createShader(const Rect.fromLTRB(76, 18, 172, 100)),
    );
    for (final (x, y, turn) in const [
      (104.0, 35.0, -0.6),
      (120.0, 27.0, 0.2),
      (137.0, 31.0, 0.7),
      (150.0, 43.0, 0.9),
      (128.0, 41.0, -0.2),
      (93.0, 48.0, -0.9),
    ]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(turn);
      canvas.drawOval(
        const Rect.fromLTWH(-2, -3.5, 4, 7),
        fill..color = const Color(0xFFFFF1D6),
      );
      canvas.restore();
    }
    for (final x in const [107.0, 141.0]) {
      canvas.drawCircle(Offset(x, 62), 6.2, fill..color = _ink);
      canvas.drawCircle(Offset(x + 2, 59.8), 2.1, fill..color = Colors.white);
    }
    for (final x in const [95.0, 153.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 72), width: 12, height: 7),
        fill..color = const Color(0x80E8603C),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(124, 74), width: 8, height: 9),
      fill..color = _ink,
    );
  }

  void _basket(Canvas canvas) {
    final shade = Color.lerp(basket, Colors.black, 0.22)!;
    final light = Color.lerp(basket, Colors.white, 0.16)!;
    const left = 40.0, right = 180.0, top = 110.0, bottom = 187.0, taper = 13.0;
    canvas.drawPath(
      Path()
        ..moveTo(left, top)
        ..lineTo(right, top)
        ..lineTo(right - taper + 1, bottom - 8)
        ..quadraticBezierTo(right - taper, bottom, right - taper - 8, bottom)
        ..lineTo(left + taper + 8, bottom)
        ..quadraticBezierTo(left + taper, bottom, left + taper - 1, bottom - 8)
        ..close(),
      Paint()
        ..shader = LinearGradient(colors: [light, basket, shade])
            .createShader(const Rect.fromLTRB(left, top, right, bottom)),
    );
    // The gaps lean inwards with the sides.
    double at(double x, double y) {
      final squeeze = 1 - (y - top) / (bottom - top) * taper * 2 / 140;
      return 110 + (x - 110) * squeeze;
    }

    final gap = Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(basket, Colors.black, 0.45)!;
    for (var i = 0; i < 10; i++) {
      final x = 54 + i * 12.4;
      for (final (from, to) in const [(124.0, 142.0), (155.0, 173.0)]) {
        canvas.drawLine(Offset(at(x, from), from), Offset(at(x, to), to), gap);
      }
    }
    canvas.drawRRect(
      RRect.fromLTRBR(30, 101, 190, 115, const Radius.circular(7)),
      Paint()..color = light,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(30, 110, 190, 115, const Radius.circular(3)),
      Paint()..color = basket,
    );
  }

  @override
  bool shouldRepaint(_BasketPainter old) =>
      old.dark != dark || old.basket != basket;
}
