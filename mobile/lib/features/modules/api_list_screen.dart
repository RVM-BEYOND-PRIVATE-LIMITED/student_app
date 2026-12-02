import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';

/// A small list screen over one JSON list in the Student API contract. It
/// shares the transport, the palette, the error copy and the request id with
/// every other screen. Modules add their own items and actions.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, grey blocks
/// while the list loads, then the working area (StudentPageBody) with the
/// parts [listBuilder] makes of the items (the rows in one card, or a card
/// for each), or the empty state in the middle of the screen, each faded in
/// as it comes; a pull reads the list again.
class ApiListScreen extends StatefulWidget {
  const ApiListScreen({
    super.key,
    required this.title,
    required this.path,
    required this.listKey,
    required this.emptyText,
    required this.listBuilder,
    this.emptyIcon = Icons.inbox_outlined,
    this.actions,
    this.embedded = false,
  });

  final String title;
  final String path;
  final String listKey;
  final String emptyText;
  final IconData emptyIcon;

  /// Draws the list as a tab body under the shell's app bar, with no
  /// Scaffold or app bar of its own (the pack's Community tab).
  final bool embedded;

  /// The working area's parts for the list's items, which are never empty.
  final List<Widget> Function(
    BuildContext context,
    List<Map<String, dynamic>> items,
  )
  listBuilder;

  final List<Widget>? actions;

  @override
  State<ApiListScreen> createState() => _ApiListScreenState();
}

class _ApiListScreenState extends State<ApiListScreen> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load().observed();

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult(widget.path);

  void _reload() => setState(() {
    _future = _load().observed();
  });

  Future<void> _refresh() async {
    _reload();
    // The FutureBuilder shows a failed reload; consuming the error here
    // keeps it from escaping as an uncaught failure.
    try {
      await _future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _future,
      builder: (context, snapshot) {
        final (data, failure) = snapshot.data ?? (null, null);
        final json = data ?? const <String, dynamic>{};
        final items = (json[widget.listKey] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        final (String state, Widget shown) = switch (snapshot) {
          _ when snapshot.connectionState == ConnectionState.waiting => (
            'loading',
            const SkeletonList(count: 4),
          ),
          _ when failure != null => (
            'failure',
            StudentErrorState(failure: failure, onRetry: _reload),
          ),
          _ when items.isEmpty => (
            'empty',
            RefreshIndicator(
              onRefresh: _refresh,
              child: StudentEmptyState(
                icon: widget.emptyIcon,
                title: widget.emptyText,
              ),
            ),
          ),
          _ => (
            'list',
            RefreshIndicator(
              onRefresh: _refresh,
              child: StudentPageBody(
                physics: const AlwaysScrollableScrollPhysics(),
                children: widget.listBuilder(context, items),
              ),
            ),
          ),
        };
        return StudentReveal(stateKey: state, child: shown);
      },
    );
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      body: body,
    );
  }
}

/// A module's item on its own card (rvm-ds@1 `ModuleCard`: a list row in
/// a card, `.card.tight` with its `.row`): the card grey at radius 18 with
/// no border, 16 around its content (the tight card's 8 and the row's 8
/// above and below), at least 72 high (the row's 56 in the card), the
/// content centred on that height. A card that opens something ends in a
/// chevron, as a list row does, and shows its press and focus on the card.
class ModuleCard extends StatelessWidget {
  const ModuleCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  /// The card's least height: a list row (56) in the tight card.
  static const minHeight = 56.0 + 2 * RvmSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(StudentRadii.card);
    Widget content = Padding(
      padding: const EdgeInsets.all(RvmSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: minHeight - 2 * RvmSpacing.md,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          child: onTap == null
              ? child
              : Row(
                  children: [
                    Expanded(child: child),
                    const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.fg2,
                    ),
                  ],
                ),
        ),
      ),
    );
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: radius, child: content);
    }
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(color: palette.surface, borderRadius: radius),
      // The press and the focus show on this Material, over the fill.
      child: Material(type: MaterialType.transparency, child: content),
    );
  }
}

String money(int paise) {
  final rupees = paise / 100;
  return '₹${rupees.toStringAsFixed(rupees == rupees.roundToDouble() ? 0 : 2)}';
}

String? textOf(Map<String, dynamic> json, String key) {
  final value = json[key];
  return value == null ? null : '$value';
}

String dateText(String? iso) {
  if (iso == null) return '';
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  return '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}
