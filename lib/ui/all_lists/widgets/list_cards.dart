import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../domain/models/task_list.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/themes/colors.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/pn_icon.dart';

/// Space between two list cards.
const _gap = 8.0;

/// How far a swiped card moves aside, uncovering "Delete".
const _swipe = 96.0;

/// The Lists page's cards, one per list, 8 px apart.
///
/// A long press picks a card up: the others wiggle, and it goes where it
/// is dropped, an empty dashed place showing where. Letting go stops the
/// wiggle. A swipe to the left uncovers "Delete": letting go deletes
/// nothing, only a tap on "Delete" does; a tap anywhere else closes it.
class ListCards extends StatefulWidget {
  const ListCards({
    super.key,
    required this.lists,
    required this.subtitle,
    required this.onOpen,
    required this.onReorder,
    required this.onDelete,
  });

  final List<TaskList> lists;
  final String Function(TaskList list) subtitle;
  final ValueChanged<TaskList> onOpen;

  /// Every list's id, in the new order.
  final ValueChanged<List<String>> onReorder;

  /// Once its card has closed up.
  final ValueChanged<TaskList> onDelete;

  @override
  State<ListCards> createState() => _ListCardsState();
}

class _ListCardsState extends State<ListCards> with SingleTickerProviderStateMixin {
  /// While a card is held: where each one stands now.
  List<String>? _order;

  /// The card swiped open, showing "Delete".
  String? _open;

  /// Each card keeps its state as it moves to another place.
  final _keys = <String, GlobalKey>{};

  /// The size of the card picked up, for its copy under the finger.
  Size? _liftedSize;

  late final _wiggle = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  List<String> get _ids => _order ?? [for (final l in widget.lists) l.id];

  void _lift(String id) {
    _liftedSize = _keys[id]?.currentContext?.size;
    if (!MediaQuery.disableAnimationsOf(context)) _wiggle.repeat();
    setState(() {
      _open = null;
      _order = _ids;
    });
  }

  /// The card held, [id], takes the place of the card at [index].
  void _moveTo(String id, int index) {
    final order = _order;
    if (order == null) return;
    final from = order.indexOf(id);
    if (from < 0 || from == index) return;
    setState(() => order.insert(index, order.removeAt(from)));
  }

  /// Let go: the order is saved and the cards stop wiggling.
  void _drop() {
    _wiggle
      ..stop()
      ..value = 0;
    final order = _order;
    if (order == null) return;
    final before = [for (final l in widget.lists) l.id];
    // Saved first: the lists come back in their new order, with no jump.
    if (order.join() != before.join()) widget.onReorder(order);
    setState(() => _order = null);
  }

  void _setOpen(String? id) {
    if (_open != id) setState(() => _open = id);
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final l in widget.lists) l.id: l};
    final shown = [for (final id in _ids) ?byId[id]];
    return TapRegion(
      onTapOutside: _open != null ? (_) => _setOpen(null) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final (i, list) in shown.indexed) _slot(list, i)],
      ),
    );
  }

  Widget _slot(TaskList list, int index) {
    final key = _keys.putIfAbsent(list.id, GlobalKey.new);
    final held = _order != null;
    final card = _ListCard(list: list, subtitle: widget.subtitle(list));
    return KeyedSubtree(
      key: key,
      child: DragTarget<String>(
        onWillAcceptWithDetails: (details) {
          _moveTo(details.data, index);
          return true;
        },
        builder: (context, _, _) => Padding(
          padding: EdgeInsets.only(top: index == 0 ? 0 : _gap),
          child: LongPressDraggable<String>(
            data: list.id,
            axis: Axis.vertical,
            hapticFeedbackOnStart: true,
            onDragStarted: () => _lift(list.id),
            onDragEnd: (_) => _drop(),
            feedback: _Lifted(size: () => _liftedSize, child: card),
            childWhenDragging: _Place(child: card),
            child: _Wiggle(
              animation: _wiggle,
              index: index,
              child: _Swipeable(
                open: _open == list.id,
                enabled: !held,
                deleteLabel: AppLocalizations.of(context).delete,
                onOpen: () => _setOpen(list.id),
                onClose: () => _setOpen(_open == list.id ? null : _open),
                onTap: () => _open != null ? _setOpen(null) : widget.onOpen(list),
                onDelete: () => widget.onDelete(list),
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A list's card: its icon on its colors, its name, what is left, a
/// chevron.
class _ListCard extends StatelessWidget {
  const _ListCard({required this.list, required this.subtitle});

  final TaskList list;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = ListTheme.of(list.color);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: PnColors.snow, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: t.bg, borderRadius: BorderRadius.circular(16)),
            child: PnIcon.list(list.icon, color: t.fg, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, height: 1.25, color: PnColors.ink),
                ),
                const SizedBox(height: 4),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: PnText.meta.copyWith(height: 1.33)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const PnIcon(PnIcons.chevronRight, color: PnColors.muted, size: 18),
        ],
      ),
    );
  }
}

/// A card tilting back and forth while another is held, each a little out
/// of step with the one above.
class _Wiggle extends StatelessWidget {
  const _Wiggle({required this.animation, required this.index, required this.child});

  final Animation<double> animation;
  final int index;
  final Widget child;

  /// 0.7°.
  static const _angle = 0.7 * math.pi / 180;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) => Transform.rotate(
      // 140 ms later than the card above, a quarter of the 560 ms swing.
      angle: animation.isAnimating ? _angle * math.sin(2 * math.pi * (animation.value - index * 0.25)) : 0,
      child: child,
    ),
    child: child,
  );
}

/// The card under the finger: a little bigger, tilted, raised by a shadow,
/// the size it had in the column.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.size, required this.child});

  /// Read once the drag has started.
  final Size? Function() size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = this.size();
    return Transform.rotate(
      angle: -1.5 * math.pi / 180,
      child: Transform.scale(
        scale: 1.03,
        child: SizedBox(
          width: size?.width,
          height: size?.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(color: Color(0x4D583727), blurRadius: 36, offset: Offset(0, 18), spreadRadius: -14),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Where the card held will land: an empty place its size, dashed.
class _Place extends StatelessWidget {
  const _Place({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _DashedOutline(color: Color(0x59AF5C3C), radius: 20, width: 2),
    child: Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: child),
  );
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color, required this.radius, required this.width});

  final Color color;
  final double radius;
  final double width;

  static const _dash = 6.0;
  static const _space = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final rect = (Offset.zero & size).deflate(width / 2);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius - width / 2)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _space) {
        canvas.drawPath(metric.extractPath(d, math.min(d + _dash, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.color != color || old.radius != radius || old.width != width;
}

/// A card that slides left to uncover a red "Delete", and stays open when
/// let go. Deleting closes the gap it leaves, then calls [onDelete].
class _Swipeable extends StatefulWidget {
  const _Swipeable({
    required this.open,
    required this.enabled,
    required this.deleteLabel,
    required this.onOpen,
    required this.onClose,
    required this.onTap,
    required this.onDelete,
    required this.child,
  });

  final bool open;
  final bool enabled;
  final String deleteLabel;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_Swipeable> createState() => _SwipeableState();
}

class _SwipeableState extends State<_Swipeable> with TickerProviderStateMixin {
  /// 0 closed, 1 open.
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: widget.open ? 1 : 0,
  );

  /// 1 shown, 0 closed up after "Delete".
  late final _size = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), value: 1);

  static const _curve = Cubic(0.2, 0.8, 0.3, 1);

  @override
  void didUpdateWidget(_Swipeable old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) _settle(widget.open);
  }

  @override
  void dispose() {
    _slide.dispose();
    _size.dispose();
    super.dispose();
  }

  void _settle(bool open) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _slide.value = open ? 1 : 0;
    } else {
      _slide.animateTo(open ? 1 : 0, curve: _curve);
    }
  }

  void _update(DragUpdateDetails d) {
    _slide.value = (_slide.value - d.primaryDelta! / _swipe).clamp(0.0, 1.0);
  }

  void _end(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    final open = v < -300 || (v <= 300 && _slide.value > 0.5);
    _settle(open);
    open ? widget.onOpen() : widget.onClose();
  }

  Future<void> _delete() async {
    if (!MediaQuery.disableAnimationsOf(context)) await _size.animateTo(0, curve: Curves.easeInOutCubic);
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final drag = widget.enabled
        ? <Type, GestureRecognizerFactory>{
            _LeftDrag: GestureRecognizerFactoryWithHandlers<_LeftDrag>(
              () => _LeftDrag(canGoRight: () => _slide.value > 0),
              (r) => r
                // The device's own slop, as the tabs' pager has: with the
                // default, larger one, the pager would take every swipe.
                ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
                ..onUpdate = _update
                ..onEnd = _end,
            ),
          }
        : const <Type, GestureRecognizerFactory>{};
    final card = Stack(
      // The card slides past the page's margin, to the screen's edge.
      clipBehavior: Clip.none,
      children: [
        // Only there once the card moves aside.
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: 88,
          child: AnimatedBuilder(
            animation: _slide,
            builder: (context, _) => _slide.value == 0
                ? const SizedBox.shrink()
                : Opacity(
                    opacity: _slide.value,
                    child: _DeleteButton(label: widget.deleteLabel, onTap: _delete),
                  ),
          ),
        ),
        RawGestureDetector(
          gestures: drag,
          child: AnimatedBuilder(
            animation: _slide,
            builder: (context, child) => Transform.translate(offset: Offset(-_swipe * _slide.value, 0), child: child),
            child: Pressable(onTap: widget.onTap, scale: 0.99, child: widget.child),
          ),
        ),
      ],
    );
    // Clipped only while closing up after "Delete".
    return AnimatedBuilder(
      animation: _size,
      builder: (context, child) => _size.value == 1
          ? child!
          : SizeTransition(
              sizeFactor: _size,
              axisAlignment: -1,
              child: FadeTransition(opacity: _size, child: child),
            ),
      child: card,
    );
  }
}

/// A sideways drag that only starts to the left, unless [canGoRight]:
/// a swipe to the right on a closed card still goes to the previous tab.
class _LeftDrag extends HorizontalDragGestureRecognizer {
  _LeftDrag({required this.canGoRight});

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

/// "Delete" behind a swiped card: red, the card's height, a bin above the
/// word.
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
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PnIcon(PnIcons.trash, color: PnColors.snow, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: PnColors.snow),
          ),
        ],
      ),
    ),
  );
}
