# flutter_quill 11.6.0, patched for Picnote

A copy of [flutter_quill](https://pub.dev/packages/flutter_quill) 11.6.0
(MIT, see LICENSE), with `lib/` and `pubspec.yaml` only, plus one patch.

## Why

flutter_quill gives every list the same spacing, around the list and between
its lines. Picnote's mockups space checkbox items (44 px from one checkbox to
the next) far more than bullets, and a checked item and an unchecked one are
two lists for flutter_quill, so the spacing around a list matters between
them too.

## The patch

`DefaultListBlockStyle.spacingBuilder` gives the spacing of one list, by its
kind; flutter_quill reads it where it read `verticalSpacing` and
`lineSpacing`. Used in `lib/ui/note/widgets/note_editor.dart`.

## Updating flutter_quill

Replace `lib/` with the new version's, apply the diff below again, and keep
`pubspec.yaml` as here (no screenshots, no dev dependencies), with the new
version number followed by `+picnote.1`.

```diff
--- a/lib/src/editor/widgets/default_styles.dart
+++ b/lib/src/editor/widgets/default_styles.dart
@@ -4,6 +4,7 @@
 import '../../common/structs/vertical_spacing.dart';
 import '../../common/utils/platform.dart';
 import '../../document/attribute.dart';
+import '../../document/nodes/block.dart';
 import '../../document/style.dart';
 import '../style_widgets/checkbox_point.dart';
 import 'text/utils/text_block_utils.dart';
@@ -186,12 +187,26 @@
     this.indentWidthBuilder = TextBlockUtils.defaultIndentWidthBuilder,
     this.numberPointWidthBuilder =
         TextBlockUtils.defaultNumberPointWidthBuilder,
+    this.spacingBuilder,
   });
 
   final QuillCheckboxBuilder? checkboxUIBuilder;
   final LeadingBlockIndentWidth indentWidthBuilder;
   final LeadingBlockNumberPointWidth numberPointWidthBuilder;
 
+  /// Picnote patch: the spacing of one list, around it and between its
+  /// lines, by kind of list (a checklist and a bullet list apart). Returns
+  /// null to keep [verticalSpacing] and [lineSpacing].
+  final ListSpacingBuilder? spacingBuilder;
+
+  /// The spacing around [block].
+  VerticalSpacing verticalSpacingOf(Block block) =>
+      spacingBuilder?.call(block)?.around ?? verticalSpacing;
+
+  /// The spacing between the lines of [block].
+  VerticalSpacing lineSpacingOf(Block block) =>
+      spacingBuilder?.call(block)?.lines ?? lineSpacing;
+
   @override
   DefaultListBlockStyle copyWith({
     TextStyle? style,
@@ -202,6 +217,7 @@
     QuillCheckboxBuilder? checkboxUIBuilder,
     LeadingBlockIndentWidth? indentWidthBuilder,
     LeadingBlockNumberPointWidth? numberPointWidthBuilder,
+    ListSpacingBuilder? spacingBuilder,
   }) {
     return DefaultListBlockStyle(
       style ?? this.style,
@@ -213,10 +229,15 @@
       indentWidthBuilder: indentWidthBuilder ?? this.indentWidthBuilder,
       numberPointWidthBuilder:
           numberPointWidthBuilder ?? this.numberPointWidthBuilder,
+      spacingBuilder: spacingBuilder ?? this.spacingBuilder,
     );
   }
 }
 
+/// Picnote patch: see [DefaultListBlockStyle.spacingBuilder].
+typedef ListSpacingBuilder =
+    ({VerticalSpacing around, VerticalSpacing lines})? Function(Block block);
+
 @immutable
 class DefaultStyles {
   const DefaultStyles({
--- a/lib/src/editor/raw_editor/raw_editor_state.dart
+++ b/lib/src/editor/raw_editor/raw_editor_state.dart
@@ -863,7 +863,7 @@
     } else if (attrs.containsKey(Attribute.indent.key)) {
       return defaultStyles!.indent!.verticalSpacing;
     } else if (attrs.containsKey(Attribute.list.key)) {
-      return defaultStyles!.lists!.verticalSpacing;
+      return defaultStyles!.lists!.verticalSpacingOf(node);
     } else if (attrs.containsKey(Attribute.align.key)) {
       return defaultStyles!.align!.verticalSpacing;
     }
--- a/lib/src/editor/widgets/text/text_block.dart
+++ b/lib/src/editor/widgets/text/text_block.dart
@@ -420,7 +420,7 @@
       } else if (attrs.containsKey(Attribute.indent.key)) {
         lineSpacing = defaultStyles!.indent!.lineSpacing;
       } else if (attrs.containsKey(Attribute.list.key)) {
-        lineSpacing = defaultStyles!.lists!.lineSpacing;
+        lineSpacing = defaultStyles!.lists!.lineSpacingOf(block);
       } else if (attrs.containsKey(Attribute.codeBlock.key)) {
         lineSpacing = defaultStyles!.code!.lineSpacing;
       } else if (attrs.containsKey(Attribute.align.key)) {
```
