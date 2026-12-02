import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/list_stats.dart';
import '../../../domain/models/memo_task.dart';
import '../../../domain/models/task.dart';
import '../../../domain/models/task_list.dart';
import '../../../l10n/app_localizations.dart';
import '../../../routing/routes.dart';
import '../../core/themes/colors.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/controls.dart';
import '../../core/ui/home_header.dart';
import '../../core/ui/invite_form.dart';
import '../../core/ui/layout.dart';
import '../../core/ui/rise_in.dart';
import '../../core/ui/memo_parts.dart';
import '../../core/ui/tab_stagger.dart';
import '../../core/ui/toast.dart';
import '../../core/ui/task_row.dart';
import '../../invite/widgets/invite_sheet.dart';
import '../view_models/home_viewmodel.dart';
import 'invite_card.dart';
import 'list_card.dart';
import 'pinned_grid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.viewModel, this.onCreateList});

  final HomeViewModel viewModel;

  /// Opens the "New list" sheet (from the empty-state card).
  final VoidCallback? onCreateList;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.viewModel.load,
      builder: (context, child) {
        final vm = widget.viewModel;
        // Data already on screen stays there while it refreshes.
        if (vm.load.running && vm.isEmpty) return const Center(child: CircularProgressIndicator(color: PnColors.terra));
        if (vm.load.error && vm.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.homeLoadError, style: PnText.sub),
                const SizedBox(height: 8),
                LinkButton(label: l10n.tryAgain, onPressed: widget.viewModel.load.execute),
              ],
            ),
          );
        }
        return child!;
      },
      child: ListenableBuilder(listenable: widget.viewModel, builder: (context, _) => _content(context, l10n)),
    );
  }

  Widget _content(BuildContext context, AppLocalizations l10n) {
    final vm = widget.viewModel;
    final day = isDaytime();
    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + homeHeaderTop, bottom: bottomBarClearance),
          child: ContentWidth(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HomeHeaderGap(),
                    Gap(
                      gap: tabBlockGap,
                      children: [
                        Gap(
                          gap: 8,
                          children: [
                            Text(l10n.greeting(vm.name), style: PnText.greeting),
                            Text(
                              vm.isEmpty ? l10n.shallWeStart : (day ? l10n.goodDay : l10n.goodNight),
                              style: PnText.lede,
                            ),
                          ],
                        ),
                        // While swiping, the blocks trail the title, one after another.
                        TabStagger(
                          depth: 1,
                          child: MemoCard(
                            count: vm.memoCount,
                            partner: vm.partner,
                            onTap: () => context.push(Routes.memos),
                          ),
                        ),
                        TabStagger(depth: 1, child: _lists(context, l10n)),
                        // Only once they have something in them.
                        if (vm.today.isNotEmpty || vm.memosToday.isNotEmpty)
                          TabStagger(
                            depth: 2,
                            child: _section(context, l10n, l10n.todayTitle, vm.today, vm.memosToday),
                          ),
                        if (vm.tomorrow.isNotEmpty || vm.memosTomorrow.isNotEmpty)
                          TabStagger(
                            depth: 3,
                            child: _section(context, l10n, l10n.tomorrowTitle, vm.tomorrow, vm.memosTomorrow),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _lists(BuildContext context, AppLocalizations l10n) {
    final vm = widget.viewModel;
    final shown = vm.visibleLists;
    return Gap(
      gap: 16,
      children: [
        if (shown.isNotEmpty)
          // A long press on a card lets the cards be rearranged.
          PinnedGrid(
            lists: shown,
            onReorder: vm.reorderPinned,
            // Pushed, so that going back pops it and the card shrinks back.
            onOpen: (list) => context.push(Routes.list(list.id)),
            cardBuilder: (list, i, onTap, {rise = true}) => ListCard(
              list: list,
              index: i,
              rise: rise,
              showPerso: !vm.isSolo,
              subtitle: _progress(l10n, vm.stats(list)),
              onTap: onTap,
            ),
          ),
        // The invite card first, then "Your first list." 120 ms later.
        if (vm.showInviteCard)
          RiseIn(
            child: InviteCard(me: vm.me, onInvite: () => showInviteSheet(context), onLater: vm.dismissInviteCard),
          )
        // Sent by email: the pending invitation instead, until they join.
        else if (vm.pendingInvite case final invite?)
          RiseIn(
            child: InviteRow(
              invite: invite,
              onResend: () {
                vm.resendInvite();
                showToast(context, l10n.invitationResent);
              },
              onCancel: () {
                vm.cancelInvite();
                showToast(context, l10n.invitationCancelled);
              },
            ),
          ),
        if (vm.listCount == 0)
          RiseIn(
            delay: Duration(milliseconds: vm.showInviteCard ? 120 : 0),
            child: FirstListCard(onCreate: widget.onCreateList),
          ),
      ],
    );
  }

  /// Today or Tomorrow: the Pense-bête's reminders first, then the lists'
  /// tasks, all counted together.
  Widget _section(BuildContext context, AppLocalizations l10n, String title, List<Task> tasks, List<MemoTask> memos) {
    final vm = widget.viewModel;
    final total = tasks.length + memos.length;
    final open = tasks.where((t) => !t.done).length + memos.where((t) => !t.done).length;
    return Gap(
      gap: 8,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(title, style: PnText.section)),
            Text(
              _progress(l10n, ListStats(total: total, open: open)),
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: PnColors.muted),
            ),
          ],
        ),
        for (final m in memos)
          TaskRow(
            key: ValueKey('memo-${m.id}'),
            // Shown as a list item, checked as one.
            task: Task(id: m.id, listId: '', title: m.title, done: m.done),
            tag: MemoTag(hour: m.remindHour, minute: m.remindMinute, onTap: () => context.push(Routes.memos)),
            onToggle: () => vm.toggleMemo(m),
          ),
        for (final t in tasks)
          TaskRow(
            key: ValueKey(t.id),
            task: t,
            tag: _tag(vm.listOf(t)),
            // Checked from here, renamed or deleted from the list itself:
            // a swipe here goes to Notes.
            onToggle: () => vm.toggle(t),
          ),
      ],
    );
  }

  /// The task's list: opens it. Long names are cut short, so the task's
  /// title keeps the room.
  Widget? _tag(TaskList? list) {
    if (list == null) return null;
    final theme = ListTheme.of(list.color);
    return Pressable(
      // Pushed, as from its card: going back comes here.
      onTap: () => context.push(Routes.list(list.id)),
      semanticLabel: list.name,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 120),
        child: InfoPill(text: list.name, color: theme.fg, background: theme.bg),
      ),
    );
  }
}

String _progress(AppLocalizations l10n, ListStats s) => s.total == 0 ? l10n.listEmpty : l10n.listRemaining(s.open);
