import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/task_list.dart';
import '../../../l10n/app_localizations.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../core/themes/theme.dart';
import '../../core/ui/date_fields.dart';
import '../../core/ui/home_header.dart';
import '../../core/ui/layout.dart';
import '../../core/ui/buttons.dart';
import '../../core/ui/tab_stagger.dart';
import '../../core/ui/toast.dart';
import '../view_models/all_lists_viewmodel.dart';
import 'list_cards.dart';

/// The Lists tab: "Lists." and "+ New list", then a card per list. A long
/// press rearranges them, a swipe to the left deletes one (with undo).
class AllListsScreen extends StatelessWidget {
  const AllListsScreen({super.key, required this.viewModel, this.onCreateList});

  final AllListsViewModel viewModel;

  /// Opens the "New list" sheet.
  final VoidCallback? onCreateList;

  Future<void> _delete(BuildContext context, TaskList list) async {
    final l10n = AppLocalizations.of(context);
    final deleted = await viewModel.delete(list);
    if (deleted == null || !context.mounted) return;
    showToast(context, l10n.listDeleted(l10n.quoted(list.name)), onUndo: () => viewModel.restore(deleted));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final vm = viewModel;
        return SingleChildScrollView(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + homeHeaderTop, bottom: bottomBarClearance),
          child: ContentWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const HomeHeaderGap(),
                TabTitle(
                  title: l10n.listsTabTitle,
                  action: NewPill(label: l10n.newList, onTap: onCreateList),
                ),
                const SizedBox(height: tabTitleGap),
                if (vm.lists.isEmpty)
                  Text(l10n.noListsYet, style: PnText.sub)
                else
                  // While swiping between tabs, the cards trail the title.
                  TabStagger(
                    depth: 1,
                    child: ListCards(
                      lists: vm.lists,
                      subtitle: (list) => _subtitle(context, l10n, vm, list),
                      onOpen: (list) => context.push(Routes.list(list.id)),
                      onReorder: vm.reorder,
                      onDelete: (list) => _delete(context, list),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// "4 restants, aujourd’hui".
  String _subtitle(BuildContext context, AppLocalizations l10n, AllListsViewModel vm, TaskList list) {
    final s = vm.stats(list);
    final progress = s.total == 0 ? l10n.listEmpty : l10n.listRemaining(s.open);
    final day = list.day;
    return day == null ? progress : '$progress, ${dateLabel(context, effectiveDay(day)).toLowerCase()}';
  }
}
