import 'package:flutter_test/flutter_test.dart';
import 'package:picnote/domain/models/task_list.dart';
import 'package:picnote/ui/all_lists/view_models/all_lists_viewmodel.dart';

import '../../../../testing/fakes/repositories/fake_household_repository.dart';
import '../../../../testing/fakes/repositories/fake_list_repository.dart';
import '../../../../testing/models/task_list.dart';

void main() {
  group('AllListsViewModel', () {
    AllListsViewModel build(FakeListRepository lists) => AllListsViewModel(
      listRepository: lists,
      householdRepository: FakeHouseholdRepository(household: kDuo),
    );

    test('rearranges the lists, and keeps that order', () async {
      final lists = FakeListRepository(lists: manyLists(4, pinned: 2));
      final vm = build(lists);

      await vm.reorder(['l2', 'l0', 'l3', 'l1']);
      expect(vm.lists.map((l) => l.id), ['l2', 'l0', 'l3', 'l1']);
      // Favorites follow the same order on home.
      expect(pinnedInOrder(lists.lists).map((l) => l.id), ['l0', 'l1']);
    });

    test('a new list goes on top, the others keep their order', () async {
      final lists = FakeListRepository(lists: manyLists(3));
      final vm = build(lists);
      await vm.reorder(['l2', 'l0', 'l1']);

      await lists.createList(const TaskList(id: '', name: 'Nouvelle'));
      expect(vm.lists.map((l) => l.name), ['Nouvelle', 'List 2', 'List 0', 'List 1']);
    });

    test('deletes a list and puts it back in its place', () async {
      final vm = build(FakeListRepository(lists: manyLists(3)));

      final deleted = await vm.delete(vm.lists[1]);
      expect(vm.lists.map((l) => l.id), ['l0', 'l2']);

      await vm.restore(deleted!);
      expect(vm.lists.map((l) => l.id), ['l0', 'l1', 'l2']);
    });
  });

  test('favorites rearranged on home swap places among themselves only', () {
    final lists = [
      const TaskList(id: 'a', name: 'A', pinned: true),
      const TaskList(id: 'b', name: 'B'),
      const TaskList(id: 'c', name: 'C', pinned: true),
      const TaskList(id: 'd', name: 'D', pinned: true),
    ];
    expect(withFavoritesInOrder(lists, ['d', 'a', 'c']), ['d', 'b', 'a', 'c']);
  });

  test('a new list is not a favorite: that is done from its menu', () async {
    final lists = FakeListRepository(lists: manyLists(1, pinned: 1));
    final created = await lists.createList(const TaskList(id: '', name: 'Deux'));
    expect(lists.lists.firstWhere((l) => l.name == 'Deux').pinned, isFalse);
    expect(created, isNotNull);
  });
}
