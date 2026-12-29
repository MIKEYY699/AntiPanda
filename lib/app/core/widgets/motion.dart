import 'package:flutter/material.dart';

/// All movement in the app comes from here, so everything moves alike. With
/// "Reduce Motion" switched on in the phone's settings, nothing moves.
class Motion {
  Motion._();

  static const quick = Duration(milliseconds: 180);
  static const normal = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 600);
  static const curve = Curves.easeOutCubic;

  static bool isOff(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or nothing with "Reduce Motion".
  static Duration of(BuildContext context, [Duration duration = normal]) =>
      isOff(context) ? Duration.zero : duration;
}

/// Remembers what already faded in below it, so scrolling back up does not
/// play everything again.
class RevealScope extends StatefulWidget {
  const RevealScope({super.key, required this.child});

  final Widget child;

  @override
  State<RevealScope> createState() => _RevealScopeState();
}

class _RevealScopeState extends State<RevealScope> {
  final _seen = <Object>{};
  bool _opening = true;

  @override
  void initState() {
    super.initState();
    // Only the first screenful comes in one after another.
    WidgetsBinding.instance.addPostFrameCallback((_) => _opening = false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Fades in and rises a little when it first appears.
class Reveal extends StatefulWidget {
  const Reveal({super.key, this.id, this.index = 0, required this.child});

  /// Below a [RevealScope], the same id is shown only once.
  final Object? id;

  /// Its place on the page: later ones start slightly later.
  final int index;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  static const _length = 380;
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final scope = context.findAncestorStateOfType<_RevealScopeState>();
    final id = widget.id;
    final seen = id != null && scope != null && !scope._seen.add(id);
    final wait = scope == null || scope._opening
        ? widget.index.clamp(0, 7) * 45
        : 0;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: wait + _length),
      value: seen ? 1 : 0,
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(wait / (wait + _length), 1, curve: Motion.curve),
    );
    if (!seen) _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isOff(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Motion.isOff(context)) return widget.child;
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 16 * (1 - _progress.value)),
          // Taps count where the card is going to be, so none are missed.
          transformHitTests: false,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// The parts of a page, coming in one after another.
List<Widget> revealAll(List<Widget> children) => [
  for (final (index, child) in children.indexed)
    Reveal(key: child.key, index: index, child: child),
];

/// Text that does not jump when it changes: amounts count to the new value,
/// anything else fades over.
class LiveText extends StatefulWidget {
  const LiveText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.countUp = false,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Starts at zero when it first appears.
  final bool countUp;

  @override
  State<LiveText> createState() => _LiveTextState();
}

typedef _Amount = ({String before, int value, String after});

class _LiveTextState extends State<LiveText>
    with SingleTickerProviderStateMixin {
  static final _pattern = RegExp(r'^(\D*)(\d[\d,]*)(\D*)$');

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late String _from = widget.text;

  /// The first count is longer, and also counts small numbers.
  bool _opening = false;

  static _Amount? _read(String text) {
    final match = _pattern.firstMatch(text);
    final value = int.tryParse(match?[2]!.replaceAll(',', '') ?? '');
    return value == null
        ? null
        : (before: match![1]!, value: value, after: match[3]!);
  }

  @override
  void initState() {
    super.initState();
    final amount = widget.countUp ? _read(widget.text) : null;
    if (amount == null || amount.value == 0) return;
    _from = '${amount.before}0${amount.after}';
    _opening = true;
    _controller
      ..duration = const Duration(milliseconds: 800)
      ..forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.isOff(context)) _controller.value = 1;
  }

  @override
  void didUpdateWidget(LiveText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text || Motion.isOff(context)) return;
    // Changed again halfway: go on from the amount that is showing.
    _from = _controller.isAnimating
        ? _counted(_from, old.text) ?? old.text
        : old.text;
    _opening = false;
    _controller
      ..duration = const Duration(milliseconds: 420)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The amount between [from] and [to], or null when they do not count.
  String? _counted(String from, String to) {
    final a = _read(from), b = _read(to);
    if (a == null || b == null) return null;
    if (a.before != b.before || a.after != b.after) return null;
    final change = b.value - a.value;
    // From 2 to 3 there is nothing to count.
    if (change.abs() < 10 && !_opening) return null;
    final value =
        a.value + (change * Motion.curve.transform(_controller.value)).round();
    final grouped = from.contains(',') || to.contains(',');
    final digits = grouped
        ? '$value'.replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+$)'),
            (match) => '${match[1]},',
          )
        : '$value';
    return '${b.before}$digits${b.after}';
  }

  Widget _text(String text) => Text(
    text,
    style: widget.style,
    textAlign: widget.textAlign,
    maxLines: widget.maxLines,
    overflow: widget.overflow,
  );

  @override
  Widget build(BuildContext context) {
    if (Motion.isOff(context)) return _text(widget.text);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        if (t == 1) return _text(widget.text);
        final counted = _counted(_from, widget.text);
        if (counted != null) {
          return Opacity(
            opacity: 0.35 + 0.65 * Motion.curve.transform(t),
            child: _text(counted),
          );
        }
        final a = _read(_from)?.value, b = _read(widget.text)?.value;
        // More comes from below, less from above.
        final side = a != null && b != null && b < a ? -1 : 1;
        final into = Motion.curve.transform(t);
        final out = (1 - t * 2.5).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Opacity(
              opacity: into,
              child: Transform.translate(
                offset: Offset(0, side * 9 * (1 - into)),
                child: _text(widget.text),
              ),
            ),
            if (out > 0)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: out,
                    child: Transform.translate(
                      offset: Offset(0, -side * 9 * (1 - out)),
                      child: OverflowBox(
                        alignment: widget.textAlign == TextAlign.center
                            ? Alignment.topCenter
                            : Alignment.topLeft,
                        maxWidth: widget.maxLines == 1 ? null : double.infinity,
                        maxHeight: double.infinity,
                        child: Text(
                          _from,
                          style: widget.style,
                          maxLines: 1,
                          overflow: widget.overflow,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A column whose parts open when they are added and close when they are
/// removed. Every child needs a key of its own.
class LiveColumn extends StatefulWidget {
  const LiveColumn({super.key, required this.children, this.reveal = true});

  final List<Widget> children;

  /// The parts that are there from the start come in one after another.
  final bool reveal;

  @override
  State<LiveColumn> createState() => _LiveColumnState();
}

class _LivePart {
  _LivePart(this.child, {this.index});

  Widget child;

  /// Its place at the start; null when it was added later.
  final int? index;
  bool leaving = false;

  Key get key => child.key!;
}

class _LiveColumnState extends State<LiveColumn> {
  late var _parts = [
    for (final (index, child) in widget.children.indexed)
      _LivePart(child, index: index),
  ];

  @override
  void didUpdateWidget(LiveColumn old) {
    super.didUpdateWidget(old);
    final before = {for (final part in _parts) part.key: part};
    final next = <_LivePart>[
      for (final child in widget.children)
        (before.remove(child.key) ?? _LivePart(child))
          ..child = child
          ..leaving = false,
    ];
    // What left stays behind the part it followed, until it has closed.
    for (final (index, part) in _parts.indexed) {
      if (!before.containsKey(part.key)) continue;
      part.leaving = true;
      final at = index == 0
          ? -1
          : next.indexWhere((other) => other.key == _parts[index - 1].key);
      next.insert(at + 1, part);
    }
    _parts = next;
  }

  void _gone(_LivePart part) {
    if (mounted && part.leaving) setState(() => _parts.remove(part));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final part in _parts)
          _LiveItem(
            key: ValueKey(part.key),
            index: part.index,
            reveal: widget.reveal,
            leaving: part.leaving,
            onGone: () => _gone(part),
            child: part.child,
          ),
      ],
    );
  }
}

class _LiveItem extends StatefulWidget {
  const _LiveItem({
    super.key,
    required this.index,
    required this.reveal,
    required this.leaving,
    required this.onGone,
    required this.child,
  });

  final int? index;
  final bool reveal;
  final bool leaving;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_LiveItem> createState() => _LiveItemState();
}

class _LiveItemState extends State<_LiveItem>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(
        vsync: this,
        duration: Motion.normal,
        value: widget.index == null ? 0 : 1,
      )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed) widget.onGone();
      });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = Motion.of(context);
    if (_controller.value < 1 && !widget.leaving) _controller.forward();
  }

  @override
  void didUpdateWidget(_LiveItem old) {
    super.didUpdateWidget(old);
    if (widget.leaving == old.leaving) return;
    if (!widget.leaving) {
      _controller.forward();
    } else if (_controller.duration == Duration.zero) {
      // Not while the column is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onGone());
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    return IgnorePointer(
      ignoring: widget.leaving,
      child: ExcludeSemantics(
        excluding: widget.leaving,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, child) {
            final t = Curves.easeInOutCubic.transform(_controller.value);
            return ClipRect(
              clipBehavior: t == 1 ? Clip.none : Clip.hardEdge,
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: t,
                child: Opacity(opacity: t, child: child),
              ),
            );
          },
          child: SizedBox(
            width: double.infinity,
            child: index != null && widget.reveal
                ? Reveal(index: index, child: widget.child)
                : widget.child,
          ),
        ),
      ),
    );
  }
}

/// Fades from one child to the next. Give each a key that names it.
class FadeSwap extends StatelessWidget {
  const FadeSwap({super.key, required this.child, this.fill = false});

  final Widget child;

  /// For whole pages, which take all the room there is.
  final bool fill;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context),
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (current, previous) => Stack(
      fit: fill ? StackFit.expand : StackFit.loose,
      alignment: Alignment.center,
      children: [
        for (final child in previous) IgnorePointer(child: child),
        ?current,
      ],
    ),
    child: child,
  );
}

/// Grows in with a small bounce: badges, hearts, ticks. Give each a new key.
class Pop extends StatelessWidget {
  const Pop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context),
    reverseDuration: Motion.of(context, Motion.quick),
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: FadeTransition(
        // The bounce goes past 1, which a fade cannot.
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    ),
    child: child,
  );
}

/// A bar that slides open and closed. Null closes it.
class SlideOpen extends StatelessWidget {
  const SlideOpen({super.key, required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.of(context),
    switchInCurve: Motion.curve,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => SizeTransition(
      sizeFactor: animation,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: child == null
        ? const SizedBox(width: double.infinity)
        : KeyedSubtree(key: const ValueKey('open'), child: child!),
  );
}

/// Sinks in a little while pressed. Pass the callback on to the InkWell.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.builder});

  final Widget Function(ValueChanged<bool> onHighlightChanged) builder;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: _pressed ? 0.975 : 1,
    duration: Motion.of(context, Motion.quick),
    curve: Curves.easeOut,
    child: widget.builder((pressed) {
      if (mounted) setState(() => _pressed = pressed);
    }),
  );
}

/// Plays a short fade each time another tab is chosen.
class TabFade extends StatefulWidget {
  const TabFade({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<TabFade> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Motion.normal,
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );

  @override
  void didUpdateWidget(TabFade old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index && !Motion.isOff(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _progress,
    child: AnimatedBuilder(
      animation: _progress,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 12 * (1 - _progress.value)),
        child: child,
      ),
      child: widget.child,
    ),
  );
}
