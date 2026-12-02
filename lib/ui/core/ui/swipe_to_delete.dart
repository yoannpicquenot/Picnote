import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;

import '../themes/colors.dart';
import 'buttons.dart';

/// A row of a list or of the Pense-bête that slides left to uncover a red
/// "Delete", as the Lists page's cards do (11a).
///
/// The row reaches the screen's edges: it slides 116 px, its right edge
/// rounding off, and the button (88 px, 2 px shorter than the row at top
/// and bottom) stands against the page's margin, 8 px from it. Letting go
/// deletes nothing: only a tap on "Delete" does, after the row closes up.
/// A tap anywhere else, or opening another row, closes it.
class SwipeToDelete extends StatefulWidget {
  const SwipeToDelete({
    super.key,
    required this.label,
    required this.onDelete,
    required this.child,
    this.openBackground = PnColors.cream,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onDelete;
  final Widget child;

  /// The row's once it moves aside, from edge to edge, hiding the button
  /// behind it. Closed, the row paints nothing past the page's margin.
  final Color openBackground;
  final bool enabled;

  /// The page's side margin, which the row reaches past.
  static const margin = 20.0;

  /// The row open at the moment, so that opening another closes it.
  static final _open = ValueNotifier<State?>(null);

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete> with TickerProviderStateMixin {
  static const _slide = 116.0;
  static const _button = 88.0;
  static const _curve = Cubic(0.2, 0.8, 0.3, 1);

  /// 0 closed, 1 open.
  late final _offset = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));

  /// 1 shown, 0 closed up after "Delete".
  late final _size = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), value: 1);

  @override
  void initState() {
    super.initState();
    SwipeToDelete._open.addListener(_otherOpened);
  }

  @override
  void dispose() {
    SwipeToDelete._open.removeListener(_otherOpened);
    if (SwipeToDelete._open.value == this) SwipeToDelete._open.value = null;
    _offset.dispose();
    _size.dispose();
    super.dispose();
  }

  void _otherOpened() {
    if (SwipeToDelete._open.value != this && _offset.value > 0) _settle(false);
  }

  void _settle(bool open) {
    if (open) {
      SwipeToDelete._open.value = this;
    } else if (SwipeToDelete._open.value == this) {
      SwipeToDelete._open.value = null;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _offset.value = open ? 1 : 0;
    } else {
      _offset.animateTo(open ? 1 : 0, curve: _curve);
    }
  }

  void _update(DragUpdateDetails d) => _offset.value = (_offset.value - d.primaryDelta! / _slide).clamp(0.0, 1.0);

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    _settle(v < -300 || (v <= 300 && _offset.value > 0.5));
  }

  Future<void> _delete() async {
    if (SwipeToDelete._open.value == this) SwipeToDelete._open.value = null;
    if (!MediaQuery.disableAnimationsOf(context)) await _size.animateTo(0, curve: Curves.easeInOutCubic);
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    const m = SwipeToDelete.margin;
    final gestures = widget.enabled
        ? <Type, GestureRecognizerFactory>{
            LeftSwipeRecognizer: GestureRecognizerFactoryWithHandlers<LeftSwipeRecognizer>(
              () => LeftSwipeRecognizer(canGoRight: () => _offset.value > 0),
              (r) => r
                // The device's own slop, as the tabs' pager has: with the
                // default, larger one, the pager would take every swipe.
                ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
                ..onUpdate = _update
                ..onEnd = _end,
            ),
          }
        : const <Type, GestureRecognizerFactory>{};
    final row = LayoutBuilder(
      // Wider than the page by its margins, to reach the screen's edges.
      builder: (context, c) => OverflowBox(
        minWidth: c.maxWidth + 2 * m,
        maxWidth: c.maxWidth + 2 * m,
        alignment: Alignment.center,
        // As tall as the row, as wide as the page.
        fit: OverflowBoxFit.deferToChild,
        child: Stack(
          children: [
            // Only there once the row moves aside.
            Positioned(
              top: 2,
              bottom: 2,
              right: m,
              width: _button,
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, _) => _offset.value == 0
                    ? const SizedBox.shrink()
                    : Opacity(
                        opacity: _offset.value.clamp(0.0, 1.0),
                        child: _DeleteButton(label: widget.label, onTap: _delete),
                      ),
              ),
            ),
            RawGestureDetector(
              gestures: gestures,
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, child) => Transform.translate(
                  offset: Offset(-_slide * _offset.value, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _offset.value == 0 ? null : widget.openBackground,
                      borderRadius: BorderRadius.horizontal(right: Radius.circular(16 * _offset.value)),
                    ),
                    child: child,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: m),
                  child: widget.child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return TapRegion(
      onTapOutside: (_) {
        if (_offset.value > 0) _settle(false);
      },
      child: AnimatedBuilder(
        animation: _size,
        // Clipped only while closing up after "Delete".
        builder: (context, child) => _size.value == 1
            ? child!
            : SizeTransition(
                sizeFactor: _size,
                axisAlignment: -1,
                child: FadeTransition(opacity: _size, child: child),
              ),
        child: row,
      ),
    );
  }
}

/// A sideways drag that only starts to the left, unless [canGoRight]: a
/// swipe to the right on a closed row still goes to the previous tab.
class LeftSwipeRecognizer extends HorizontalDragGestureRecognizer {
  LeftSwipeRecognizer({required this.canGoRight});

  final bool Function() canGoRight;

  double _dx = 0;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _dx = 0;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _dx += event.delta.dx;
      if (_dx > 4 && !canGoRight()) {
        resolve(GestureDisposition.rejected);
        stopTrackingPointer(event.pointer);
        return;
      }
    }
    super.handleEvent(event);
  }
}

/// "Delete" behind a swiped row: red, the word alone.
class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.96,
    semanticLabel: label,
    builder: (context, pressed) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: pressed ? PnColors.dangerPressed : PnColors.danger,
        borderRadius: BorderRadius.circular(16),
      ),
      // The word alone: the row is too low for the bin above it (the
      // Lists page's taller cards keep it).
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: PnColors.snow),
      ),
    ),
  );
}
