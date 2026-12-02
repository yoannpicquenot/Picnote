import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show DateFormat, toBeginningOfSentenceCase;

import '../../../domain/models/reminder.dart';
import '../../../l10n/app_localizations.dart';
import '../../../utils/dates.dart';
import '../themes/colors.dart';
import '../themes/theme.dart';
import 'buttons.dart';
import 'date_fields.dart';
import 'pn_icon.dart';
import 'sheet.dart';

/// "Aujourd’hui", "Demain", "Mardi" within the week, else "10 déc.". A
/// missed reminder shows as today.
String reminderDayLabel(BuildContext context, DateTime day) {
  final locale = AppLocalizations.of(context).localeName;
  final l10n = AppLocalizations.of(context);
  final shown = effectiveDay(day);
  final n = daysFromToday(shown);
  if (n <= 0) return l10n.today;
  if (n == 1) return l10n.tomorrow;
  if (n < 7) return toBeginningOfSentenceCase(DateFormat.EEEE(locale).format(shown));
  return DateFormat.MMMd(locale).format(shown);
}

/// "20 h", "20 h 30"; "8 PM", "8:30 PM".
String reminderTimeLabel(BuildContext context, int hour, [int minute = 0]) {
  final locale = AppLocalizations.of(context).localeName;
  // The French pattern pads the hour ("09 h").
  if (locale.startsWith('fr')) return minute == 0 ? '$hour h' : '$hour h ${minute.toString().padLeft(2, '0')}';
  final at = DateTime(2000, 1, 1, hour, minute);
  return minute == 0 ? DateFormat.j(locale).format(at) : DateFormat.jm(locale).format(at);
}

/// "Demain à 9 h", "Mardi à 20 h", "10 déc. à 20 h 30".
String reminderWhenLabel(BuildContext context, Reminder r) =>
    AppLocalizations.of(context)
        .reminderAt(reminderDayLabel(context, r.date), reminderTimeLabel(context, r.hour, r.minute));

/// A reminder's day and time in three steps:
///
/// 1. the day, in peach buttons: None, Today, Tomorrow;
/// 2. the hour, once Today or Tomorrow is chosen: 9, 12, 18 or 20 h;
/// 3. "Other date or time", which opens "Date and time." over the sheet: a
///    calendar and an hour wheel. Once chosen, no day is selected and the
///    choice shows in a filled button that opens it again.
class ReminderPicker extends StatefulWidget {
  const ReminderPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.defaultHour,
    this.theme = DateTimeSheet.calendarTheme,
  });

  /// Null for none.
  final Reminder? value;
  final ValueChanged<Reminder?> onChanged;

  /// The hour Today and Tomorrow start with.
  final int defaultHour;

  /// The calendar's colors.
  final ListTheme theme;

  @override
  State<ReminderPicker> createState() => _ReminderPickerState();
}

class _ReminderPickerState extends State<ReminderPicker> {
  /// Chosen with "Other date or time", or anything the quick buttons can't
  /// say.
  late bool _custom = _isCustom(widget.value);

  static bool _isCustom(Reminder? r) {
    if (r == null) return false;
    final n = daysFromToday(r.date);
    return (n != 0 && n != 1) || r.minute != 0 || !reminderHours.contains(r.hour);
  }

  int get _hour {
    final r = widget.value;
    if (r != null && !_custom) return r.hour;
    return reminderHours.contains(widget.defaultHour) ? widget.defaultHour : 9;
  }

  void _day(DateTime? day) {
    setState(() => _custom = false);
    widget.onChanged(day == null ? null : Reminder.at(day, _hour, 0));
  }

  Future<void> _other() async {
    final r = widget.value;
    final picked = await showPnSheet<Reminder>(
      context,
      DateTimeSheet(initial: r ?? Reminder.at(today(), _hour, 0), theme: widget.theme),
    );
    if (picked == null || !mounted) return;
    setState(() => _custom = true);
    widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = widget.value;
    final day = r == null || _custom ? null : daysFromToday(r.date);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChipFill(
          children: [
            PeachChip(label: l10n.memoNone, selected: r == null, onTap: () => _day(null)),
            PeachChip(label: l10n.today, selected: day == 0, onTap: () => _day(today())),
            PeachChip(label: l10n.tomorrow, selected: day == 1, onTap: () => _day(inDays(1))),
          ],
        ),
        if (r != null && !_custom) ...[
          const SizedBox(height: 12),
          Semantics(
            label: l10n.time,
            container: true,
            child: Row(
              children: [
                for (final (i, h) in reminderHours.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _HourButton(
                      label: reminderTimeLabel(context, h),
                      selected: r.hour == h,
                      onTap: () => widget.onChanged(Reminder.at(r.date, h, 0)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (r != null && _custom)
          _ChosenButton(label: reminderWhenLabel(context, r), onTap: _other)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: UnderlinedLink(label: l10n.otherDateOrTime, icon: PnIcons.clock, onTap: _other),
          ),
      ],
    );
  }
}

/// An hour: outlined in peach, filled when chosen.
class _HourButton extends StatelessWidget {
  const _HourButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Pressable(
      onTap: onTap,
      scale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? PnColors.terraDark : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? PnColors.terraDark : PnColors.peach, width: 2),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: PnText.pill.copyWith(fontSize: 14, color: selected ? PnColors.snow : PnColors.terraDark),
        ),
      ),
    ),
  );
}

/// The date and time chosen in "Date and time.": a check, the choice, a
/// pencil. Opens it again.
class _ChosenButton extends StatelessWidget {
  const _ChosenButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: 0.98,
    semanticLabel: label,
    builder: (context, pressed) => AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: pressed ? PnColors.terraPressed : PnColors.terraDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const PnIcon(PnIcons.check, color: PnColors.snow, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PnText.pill.copyWith(fontSize: 14, color: PnColors.snow),
            ),
          ),
          const SizedBox(width: 8),
          const PnIcon(PnIcons.pencil, color: PnColors.snow, size: 16),
        ],
      ),
    ),
  );
}

/// A terracotta text link, underlined, with an icon after it ("Other date
/// or time", "Edit").
class UnderlinedLink extends StatelessWidget {
  const UnderlinedLink({super.key, required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 32),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: PnColors.terraDark,
              decoration: TextDecoration.underline,
              decorationColor: PnColors.terraDark,
              decorationThickness: 1.5,
            ),
          ),
          if (icon case final icon?) ...[const SizedBox(width: 4), PnIcon(icon, color: PnColors.terraDark, size: 16)],
        ],
      ),
    ),
  );
}

/// "Date and time.": a calendar, then an hour wheel (hours 0 to 23,
/// minutes 5 by 5), then "Confirm". Pops the reminder chosen.
class DateTimeSheet extends StatefulWidget {
  const DateTimeSheet({super.key, required this.initial, this.theme = calendarTheme});

  /// The chosen day in night on peach, today ringed in peach.
  static const calendarTheme = ListTheme(PnColors.peach, PnColors.night);

  final Reminder initial;
  final ListTheme theme;

  @override
  State<DateTimeSheet> createState() => _DateTimeSheetState();
}

class _DateTimeSheetState extends State<DateTimeSheet> {
  late DateTime _date = daysFromToday(widget.initial.date) < 0 ? today() : dateOnly(widget.initial.date);
  late int _hour = widget.initial.hour;
  late int _minute = (widget.initial.minute ~/ 5) * 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PnSheet(
      title: l10n.dateAndTimeTitle,
      footer: PnButton(
        label: l10n.calendarDone,
        onPressed: () => Navigator.pop(context, Reminder.at(_date, _hour, _minute)),
      ),
      children: [
        MonthCalendar(value: _date, theme: widget.theme, onChanged: (d) => setState(() => _date = d)),
        TimeWheel(
          hour: _hour,
          minute: _minute,
          onChanged: (h, m) => setState(() {
            _hour = h;
            _minute = m;
          }),
        ),
      ],
    );
  }
}

/// Hours and minutes on two wheels, the middle line on a raised band:
/// 160 px tall.
class TimeWheel extends StatefulWidget {
  const TimeWheel({super.key, required this.hour, required this.minute, required this.onChanged});

  final int hour;

  /// A multiple of 5.
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  State<TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<TimeWheel> {
  /// A line of the wheel, and the band behind the chosen one: 48 px, a
  /// little taller than the mockup's 40 so the wheel reads well at phone
  /// width. Three lines show.
  static const _item = 48.0;

  late final _hours = FixedExtentScrollController(initialItem: widget.hour);
  late final _minutes = FixedExtentScrollController(initialItem: widget.minute ~/ 5);

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Widget _wheel({
    required String label,
    required FixedExtentScrollController controller,
    required int count,
    required int selected,
    required String Function(int i) text,
    required ValueChanged<int> onSelected,
  }) => Semantics(
    label: label,
    value: text(selected),
    child: SizedBox(
      width: 64,
      height: _item * 3,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: _item,
        physics: const FixedExtentScrollPhysics(),
        // Flat, as a column of buttons.
        perspective: 0.0001,
        diameterRatio: 100,
        // A light tick for each hour or minute that passes the band.
        onSelectedItemChanged: (i) {
          HapticFeedback.selectionClick();
          onSelected(i);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: count,
          builder: (context, i) {
            final on = i == selected;
            return Center(
              child: Text(
                text(i),
                style: TextStyle(
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  fontSize: on ? 20 : 16,
                  color: on ? PnColors.ink : PnColors.muted.withValues(alpha: 0.6),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fr = l10n.localeName.startsWith('fr');
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: PnColors.cream, borderRadius: BorderRadius.circular(16)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The middle line.
          Container(
            height: _item,
            decoration: BoxDecoration(
              color: PnColors.snow,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Color(0x24583727), blurRadius: 4, offset: Offset(0, 1))],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _wheel(
                label: l10n.hourWheel,
                controller: _hours,
                count: 24,
                selected: widget.hour,
                text: (i) => '$i',
                onSelected: (i) => widget.onChanged(i, widget.minute),
              ),
              const SizedBox(width: 4),
              Text(
                fr ? 'h' : ':',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 20, color: PnColors.ink),
              ),
              const SizedBox(width: 4),
              _wheel(
                label: l10n.minuteWheel,
                controller: _minutes,
                count: 12,
                selected: widget.minute ~/ 5,
                text: (i) => (i * 5).toString().padLeft(2, '0'),
                onSelected: (i) => widget.onChanged(widget.hour, i * 5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chips at their own width, packed in rows, each row's leftover width
/// shared equally between its chips (as CSS `flex: 1 1 auto` would). A
/// chip never breaks over two lines.
class ChipFill extends StatelessWidget {
  const ChipFill({super.key, required this.children});

  final List<PeachChip> children;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final widths = [for (final chip in children) chip.naturalWidth(context)];
        final rows = <List<int>>[];
        var used = 0.0;
        for (final (i, w) in widths.indexed) {
          if (rows.isEmpty || used + _gap + w > c.maxWidth) {
            rows.add([i]);
            used = w;
          } else {
            rows.last.add(i);
            used += _gap + w;
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (r, row) in rows.indexed) ...[
              if (r > 0) const SizedBox(height: _gap),
              Builder(
                builder: (context) {
                  final natural = row.fold<double>(0, (sum, i) => sum + widths[i]) + _gap * (row.length - 1);
                  final share = ((c.maxWidth - natural) / row.length).clamp(0.0, double.infinity);
                  return Row(
                    children: [
                      for (final (k, i) in row.indexed) ...[
                        if (k > 0) const SizedBox(width: _gap),
                        // The last one takes what is left, rounding included.
                        if (k == row.length - 1)
                          Expanded(child: children[i])
                        else
                          SizedBox(width: widths[i] + share, child: children[i]),
                      ],
                    ],
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

/// A 44 px chip: night when chosen, peach otherwise.
class PeachChip extends StatelessWidget {
  const PeachChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _padding = 12.0;

  static final _style = PnText.pill.copyWith(fontSize: 14);

  /// Its width before any share of the row's leftover.
  double naturalWidth(BuildContext context) {
    final text = TextPainter(
      // With the app's font, as drawn.
      text: TextSpan(text: label, style: DefaultTextStyle.of(context).style.merge(_style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = text.width + 2 * _padding + 1;
    text.dispose();
    return width < 44 ? 44 : width;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: onTap,
        scale: 0.96,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          constraints: const BoxConstraints(minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? PnColors.night : PnColors.peach,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: _style.copyWith(color: selected ? PnColors.peach : PnColors.terraDark),
          ),
        ),
      ),
    );
  }
}
