Pitfalls seen in this wave (apply to every task):
- Material comes from `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
- A test-first task writes tests and stubs only; the implementation belongs to the next task.
- Text styles: `tyLogTheme(...).textTheme.x` has no size or weight until `Theme.of(context)` merges the typography. In a test compare with `Theme.of(tester.element(finder)).textTheme.x`, or compare `fontSize` and `fontWeight`.
- After pumping a different theme or any animated change, `await tester.pumpAndSettle()` before reading colours or sizes.
- Value classes (`FilterCondition`, `SortKey`, `DatabaseView`, records) have no `==`: compare their `toJson()` or their fields.
- Table sources: load and save through the SAME source instance; a source that never loaded cannot save. Entity rows are sorted by title, so give test notes titles that sort in the order the test expects.
- An expectation must follow from the stated rules: a view without a sort keeps file order.
- Design guards (`test/design_tokens_test.dart`): no raw numbers, colours or `fontSize`; fields in dialogs use `border: kFieldBorder`; never write `OutlineInputBorder(`; `Icons.notes` is reserved for note kinds (text fields use `Icons.short_text`); glyphs owned by `AppIcons` (settings, more, close, warning, edit, delete, sync, folder_open, link) are used through `AppIcons`; sheets through `showAppSheet`; snacks through `showSnack`.
- Tap targets are at least 48 dp; one scrollable per screen; a bar that appears and disappears sits in an `AnimatedSize` or floats, so content never jumps.
