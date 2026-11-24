import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';

/// A small list screen over one JSON list in the Student API contract. It
/// shares the transport, the palette, the error copy and the request id with
/// every other screen. Modules add their own item cards and actions.
class ApiListScreen extends StatefulWidget {
  const ApiListScreen({
    super.key,
    required this.title,
    required this.path,
    required this.listKey,
    required this.emptyText,
    required this.itemBuilder,
    this.header,
    this.refreshPath,
    this.actions,
  });

  final String title;
  final String path;
  final String listKey;
  final String emptyText;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;
  final Widget? header;
  final String? refreshPath;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: widget.actions),
      body: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 4);
          }
          final (data, failure) = snapshot.data ?? (null, null);
          if (failure != null) {
            return StudentErrorState(failure: failure, onRetry: _reload);
          }
          final json = data ?? const <String, dynamic>{};
          final items = (json[widget.listKey] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
          return RefreshIndicator(
            onRefresh: () async {
              _reload();
              // The FutureBuilder shows a failed reload; consuming the error
              // here keeps it from escaping as an uncaught failure.
              try {
                await _future;
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.all(RvmSpacing.lg),
              children: [
                if (widget.header != null) ...[
                  widget.header!,
                  const SizedBox(height: RvmSpacing.md),
                ],
                if (items.isEmpty)
                  StudentEmptyState(
                    icon: Icons.inbox_outlined,
                    title: widget.emptyText,
                  )
                else
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: RvmSpacing.sm + 2),
                      child: widget.itemBuilder(context, item),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The card every module list uses (rvm-ds@1 `list`, rows in a card): the
/// card grey at radius 18, no border, 16 inside. A card that opens
/// something ends in a chevron, as a list row does.
class ModuleCard extends StatelessWidget {
  const ModuleCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(StudentRadii.card);
    if (onTap == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(RvmSpacing.md),
        decoration: BoxDecoration(color: palette.surface, borderRadius: radius),
        child: child,
      );
    }
    // The Material carries the colour, so the tap's ripple shows on it.
    return Material(
      color: palette.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RvmSpacing.md),
          child: Row(
            children: [
              Expanded(child: child),
              const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
              Icon(Icons.chevron_right_rounded, size: 18, color: palette.fg2),
            ],
          ),
        ),
      ),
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
