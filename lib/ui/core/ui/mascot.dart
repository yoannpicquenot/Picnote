import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../themes/colors.dart';
import 'mascot_data.dart';

export 'mascot_data.dart' show MascotMood;

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// A mascot face, as used for decoration (auth, empty states) and on lists.
/// [eyes] below 1 squashes the eyes alone, around their middle, to blink.
class Face extends StatelessWidget {
  const Face(
    this.mood, {
    super.key,
    required this.height,
    this.color = PnColors.terra,
    this.highlight = PnColors.peach,
    this.eyes = 1,
  });

  final MascotMood mood;
  final double height;
  final Color color;
  final Color highlight;
  final double eyes;

  @override
  Widget build(BuildContext context) {
    final svg = mascotSvgs[mood]!;
    final width = height * svg.width / svg.height;
    Widget layer(String body) => SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${svg.width} ${svg.height}" fill="none" overflow="visible">'
      '${body.replaceAll('currentColor', _hex(color)).replaceAll('HIGHLIGHT', _hex(highlight))}</svg>',
      height: height,
      width: width,
    );
    if (eyes == 1) return layer(svg.body);
    // The eyes on their own layer, squashed around their middle; the rest
    // of the face stays still.
    final middle = (svg.eyesTop + svg.eyesBottom) / 2 / svg.height;
    return Stack(
      children: [
        layer(svg.rest),
        Transform(
          alignment: Alignment(0, middle * 2 - 1),
          transform: Matrix4.diagonal3Values(1, eyes, 1),
          child: layer(svg.eyes),
        ),
      ],
    );
  }
}

/// The list mascot: crossfades between moods, blinks when [blinks] changes and
/// hops when [hops] changes.
class Mascot extends StatefulWidget {
  const Mascot({
    super.key,
    required this.mood,
    required this.color,
    required this.highlight,
    this.height = 30,
    this.blinks = 0,
    this.hops = 0,
    this.alignment = Alignment.centerRight,
  });

  final MascotMood mood;
  final Color color;
  final Color highlight;
  final double height;
  final int blinks;
  final int hops;
  final Alignment alignment;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
  late final _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));

  static final _blinkCurve = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 0.08), weight: 45),
    TweenSequenceItem(tween: ConstantTween(0.08), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 0.08, end: 1), weight: 45),
  ]);
  static final _hopCurve = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: -9), weight: 30),
    TweenSequenceItem(tween: Tween(begin: -9, end: 0), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 0, end: -3), weight: 20),
    TweenSequenceItem(tween: Tween(begin: -3, end: 0), weight: 25),
  ]);

  @override
  void didUpdateWidget(Mascot old) {
    super.didUpdateWidget(old);
    if (widget.blinks != old.blinks) _blink.forward(from: 0);
    if (widget.hops != old.hops) _hop.forward(from: 0);
  }

  @override
  void dispose() {
    _blink.dispose();
    _hop.dispose();
    super.dispose();
  }

  /// Blinks with its eyes only, as in the prototype: they close to 8 % of
  /// their height and open again, in 220 ms.
  Widget _face(MascotMood mood) => AnimatedBuilder(
    key: ValueKey(mood),
    animation: _blink,
    builder: (context, _) => Face(
      mood,
      height: widget.height,
      color: widget.color,
      highlight: widget.highlight,
      eyes: _blink.isAnimating ? _blinkCurve.transform(Curves.easeInOut.transform(_blink.value)) : 1,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hop,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, _hop.isAnimating ? _hopCurve.evaluate(_hop) : 0), child: child),
      child: SizedBox(
        width: widget.height * 1.9,
        height: widget.height,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutBack,
          layoutBuilder: (current, previous) => Stack(alignment: widget.alignment, children: [...previous, ?current]),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(animation), child: child),
          ),
          child: _face(widget.mood),
        ),
      ),
    );
  }
}
