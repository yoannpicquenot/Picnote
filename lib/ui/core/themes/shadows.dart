import 'package:flutter/painting.dart';

/// The app's only shadows: rare, soft, wide, tinted terracotta, kept under
/// the element by a negative spread. Nothing else casts one.
abstract final class PnShadows {
  /// The bottom tab bar.
  static const tabBar = [BoxShadow(color: Color(0x1AAF5C3C), blurRadius: 32, offset: Offset(0, 8), spreadRadius: -8)];

  /// Menus and popovers: the avatars' panel, floating menus.
  static const popover = [
    BoxShadow(color: Color(0x24AF5C3C), blurRadius: 40, offset: Offset(0, 12), spreadRadius: -12),
  ];

  /// A dark element floating over the page: the "Undo" toast.
  static const floatingDark = [
    BoxShadow(color: Color(0x47AF5C3C), blurRadius: 24, offset: Offset(0, 8), spreadRadius: -8),
  ];

  /// A card picked up and dragged (Lists page, home, a list's items).
  static const lifted = [BoxShadow(color: Color(0x33AF5C3C), blurRadius: 32, offset: Offset(0, 16), spreadRadius: -12)];

  /// A selected segment ("Me / Yoann / Both"), the hour wheel's band.
  static const selected = [BoxShadow(color: Color(0x1FAF5C3C), blurRadius: 8, offset: Offset(0, 2), spreadRadius: -2)];

  /// A switch's knob.
  static const knob = [BoxShadow(color: Color(0x2EAF5C3C), blurRadius: 4, offset: Offset(0, 1))];
}
