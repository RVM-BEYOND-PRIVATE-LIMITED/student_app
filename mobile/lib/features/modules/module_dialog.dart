import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../widgets/headline_text.dart';
import '../../widgets/student_page.dart';

/// A dialog of the module screens (rvm-ds@1 draws none; the theme gives it
/// the page colour and radius 22): its title, [children] 12 apart (fields
/// with their labels above, a check row), then the two answers, Cancel as
/// the text button and [confirm] as the dark pill, at the end, 24 under the
/// content. It answers true for [confirm] and false for Cancel.
///
/// Large text on a small phone with the keyboard up: the whole dialog
/// scrolls, its answers with it (a dialog's own actions stay put, and at
/// three times text on a 320 x 568 phone they leave its fields no room).
/// It is a plain [Dialog], not an AlertDialog, because an AlertDialog asks
/// its content for its intrinsic width first, and the parts that keep
/// words whole at large text (a field's label, a check row) measure the
/// width they are given instead. The title's words are never split.
class ModuleDialog extends StatelessWidget {
  const ModuleDialog({
    super.key,
    required this.title,
    this.children = const [],
    required this.cancel,
    required this.confirm,
    this.canConfirm = true,
  });

  final String title;
  final List<Widget> children;
  final String cancel;
  final String confirm;

  /// False greys [confirm] out (a tick not yet given).
  final bool canConfirm;

  /// The space around the dialog's parts (Material's dialog padding).
  static const padding = 24.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              namesRoute: true,
              child: WholeWordsText(
                title,
                style: theme.dialogTheme.titleTextStyle,
              ),
            ),
            if (children.isNotEmpty) ...[
              const SizedBox(height: RvmSpacing.md),
              DefaultTextStyle.merge(
                style: theme.dialogTheme.contentTextStyle,
                child: StudentStack(children: children),
              ),
            ],
            const SizedBox(height: padding),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: RvmSpacing.sm,
              overflowSpacing: RvmSpacing.sm,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: WholeWordsText(cancel, textAlign: TextAlign.center),
                ),
                FilledButton(
                  onPressed: canConfirm
                      ? () => Navigator.pop(context, true)
                      : null,
                  child: WholeWordsText(confirm, textAlign: TextAlign.center),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
