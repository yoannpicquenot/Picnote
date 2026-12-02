import 'package:flutter/foundation.dart';

import '../../../data/repositories/household/household_repository.dart';
import '../../../data/repositories/list/list_repository.dart';
import '../../../domain/models/list_stats.dart';
import '../../../domain/models/task_list.dart';
import '../../../utils/result.dart';

/// Every list, one card each, in the order the user arranged them (the
/// newest on top until then). A long press rearranges them, a swipe to the
/// left offers to delete one. Favorites are set from a list's menu.
class AllListsViewModel extends ChangeNotifier {
  AllListsViewModel({required this._listRepository, required this._householdRepository}) {
    _listRepository.addListener(notifyListeners);
    _householdRepository.addListener(notifyListeners);
  }

  final ListRepository _listRepository;
  final HouseholdRepository _householdRepository;

  List<TaskList> get lists => _listRepository.lists;

  bool get isSolo => _householdRepository.household?.isSolo ?? true;

  ListStats stats(TaskList list) {
    final tasks = _listRepository.tasks.where((t) => t.listId == list.id);
    return ListStats(total: tasks.length, open: tasks.where((t) => !t.done).length);
  }

  /// The lists in the order of [ids], kept from now on.
  Future<void> reorder(List<String> ids) => _listRepository.reorderLists(ids);

  Future<DeletedList?> delete(TaskList list) async {
    final result = await _listRepository.deleteList(list.id);
    return result is Ok<DeletedList> ? result.value : null;
  }

  Future<void> restore(DeletedList deleted) => _listRepository.restoreList(deleted);

  @override
  void dispose() {
    _listRepository.removeListener(notifyListeners);
    _householdRepository.removeListener(notifyListeners);
    super.dispose();
  }
}
