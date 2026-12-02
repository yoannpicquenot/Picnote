import 'reminder.dart';

/// Icons a list can wear, in picker order.
enum ListIcon {
  shoppingCart('InterfaceShoppingCart01'),
  house('NavigationHouse01'),
  paperPlane('CommunicationPaperPlane'),
  heart('InterfaceHeart01'),
  gift('InterfaceGift'),
  leaf('EnvironmentLeaf'),
  book('InterfaceBook'),
  coffee('EnvironmentCoffee'),
  suitcase('InterfaceSuitcase'),
  star('InterfaceStar'),
  calendar('ListCalendar'),
  apple('FoodApple'),

  /// No longer offered (the apple took its place); lists wearing it keep it.
  sun('EnvironmentSun');

  const ListIcon(this.asset);

  final String asset;

  /// The icons the picker offers, in order.
  static List<ListIcon> get pickable => [
    for (final i in values)
      if (i != sun) i,
  ];
}

/// The five list colors, in picker order: orange, green, yellow, red,
/// brown. Stored by name.
enum ListColor { peach, sage, mustard, rose, cocoa }

/// Home shows the favorite lists ([TaskList.pinned]), this many at most,
/// so "Today" stays visible without scrolling.
const maxPinnedLists = 4;

/// The favorites of [lists], in [lists]' order: home shows them as the
/// Lists page does.
List<TaskList> pinnedInOrder(Iterable<TaskList> lists) => [
  for (final l in lists)
    if (l.pinned) l,
];

/// The order of every list once the favorites [favoriteIds] are put in
/// that order on home: they swap places among themselves, the other lists
/// stay where they are.
List<String> withFavoritesInOrder(List<TaskList> lists, List<String> favoriteIds) {
  final ids = [for (final l in lists) l.id];
  final slots = [
    for (final (i, l) in lists.indexed)
      if (l.pinned) i,
  ];
  if (slots.length != favoriteIds.length) return ids;
  for (final (k, slot) in slots.indexed) {
    ids[slot] = favoriteIds[k];
  }
  return ids;
}

/// A checklist, personal by default or shared with the household.
///
/// [day] puts it in "Today" / "Tomorrow" on the home screen; [reminder] is
/// independent and optional. [pinned] lists are the favorites, shown on
/// home.
class TaskList {
  const TaskList({
    required this.id,
    required this.name,
    this.color = ListColor.rose,
    this.icon = ListIcon.heart,
    this.isShared = false,
    this.pinned = false,
    this.position,
    this.day,
    this.reminder,
    this.ownerId,
    this.createdAt,
  });

  final String id;
  final String name;
  final ListColor color;
  final ListIcon icon;
  final bool isShared;
  final bool pinned;

  /// Its place on the Lists page, smallest first, once lists have been
  /// arranged. Null before that, and for a list created since: those come
  /// first, the newest on top.
  final double? position;
  final DateTime? day;
  final Reminder? reminder;

  /// Who created it, and when: set by the server, so null on a list just
  /// created on this phone and not yet fetched back.
  final String? ownerId;
  final DateTime? createdAt;

  TaskList copyWith({
    String? name,
    ListColor? color,
    ListIcon? icon,
    bool? isShared,
    bool? pinned,
    double? Function()? position,
    DateTime? Function()? day,
    Reminder? Function()? reminder,
  }) => TaskList(
    id: id,
    name: name ?? this.name,
    color: color ?? this.color,
    icon: icon ?? this.icon,
    isShared: isShared ?? this.isShared,
    pinned: pinned ?? this.pinned,
    position: position != null ? position() : this.position,
    day: day != null ? day() : this.day,
    reminder: reminder != null ? reminder() : this.reminder,
    ownerId: ownerId,
    createdAt: createdAt,
  );
}
