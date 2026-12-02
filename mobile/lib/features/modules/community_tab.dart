import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../core/api/student_api.dart';
import '../../core/async/observed_future.dart';
import '../../injection.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/student_page.dart';
import '../../widgets/student_reveal.dart';
import 'other_modules_screens.dart';

/// Community (Pack 03 `student.community`), the shell's Community tab: the
/// dark block with the tagline and one chip per group, then the selected
/// group's feed. The feed keeps the existing posts, reactions, polls,
/// comments, reports and moderation from `GroupPosts`; the server blocks
/// phone numbers and money requests, so nothing here sends them.
class CommunityTab extends StatefulWidget {
  const CommunityTab({super.key});

  @override
  State<CommunityTab> createState() => _CommunityTabState();
}

class _CommunityTabState extends State<CommunityTab> {
  late Future<(Map<String, dynamic>?, Failure?)> _future = _load().observed();
  int _selected = 0;

  Future<(Map<String, dynamic>?, Failure?)> _load() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/community/groups');

  void _reload() => setState(() => _future = _load().observed());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Map<String, dynamic>?, Failure?)>(
      future: _future,
      builder: (context, snapshot) {
        final (data, failure) = snapshot.data ?? (null, null);
        final groups = (data?['groups'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
        final (String state, Widget shown) = switch (snapshot) {
          _ when snapshot.connectionState == ConnectionState.waiting => (
            'loading',
            const SkeletonList(count: 3),
          ),
          _ when failure != null => (
            'failure',
            StudentErrorState(failure: failure, onRetry: _reload),
          ),
          _ when groups.isEmpty => (
            'empty',
            StudentEmptyState(
              icon: Icons.forum_outlined,
              title: tr(context, 'No groups yet.', 'अभी कोई समूह नहीं।'),
            ),
          ),
          _ => ('feed', _content(context, groups)),
        };
        return StudentReveal(stateKey: state, child: shown);
      },
    );
  }

  Widget _content(BuildContext context, List<Map<String, dynamic>> groups) {
    final index = _selected < groups.length ? _selected : 0;
    final group = groups[index];
    final name = '${group['name'] ?? ''}';
    final id = '${group['id'] ?? ''}';
    return Column(
      children: [
        _CommunityHero(
          groups: groups,
          selected: index,
          onSelected: (value) => setState(() => _selected = value),
        ),
        Expanded(
          child: GroupPosts(
            key: ValueKey(id),
            groupId: id,
            name: name,
            embedded: true,
          ),
        ),
      ],
    );
  }
}

/// The dark Community block with the tagline and the group chips.
class _CommunityHero extends StatelessWidget {
  const _CommunityHero({
    required this.groups,
    required this.selected,
    required this.onSelected,
  });

  final List<Map<String, dynamic>> groups;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        StudentPageBody.side,
        RvmSpacing.md,
        StudentPageBody.side,
        RvmSpacing.md,
      ),
      decoration: BoxDecoration(
        color: palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StudentPageBody.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  context,
                  'Apne bhaichare se judiye',
                  'अपने भाईचारे से जुड़िए',
                ),
                style: text.headlineMedium?.copyWith(color: palette.onShell),
              ),
              const SizedBox(height: RvmSpacing.xs),
              Text(
                tr(
                  context,
                  'Ask, answer, help each other. No phone numbers, no money '
                  'talk.',
                  'पूछें, जवाब दें, एक-दूसरे की मदद करें। कोई फ़ोन नंबर नहीं, '
                  'पैसों की बात नहीं।',
                ),
                style: text.bodySmall?.copyWith(color: palette.shellMuted),
              ),
              if (groups.length > 1) ...[
                const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
                Wrap(
                  spacing: RvmSpacing.sm,
                  runSpacing: RvmSpacing.xs,
                  children: [
                    for (var i = 0; i < groups.length; i++)
                      _GroupChip(
                        label: '${groups[i]['name'] ?? ''}',
                        selected: i == selected,
                        onTap: () => onSelected(i),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    return Material(
      color: selected ? palette.onShell : palette.shellSurface2,
      borderRadius: BorderRadius.circular(StudentRadii.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(StudentRadii.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.md,
            vertical: RvmSpacing.sm,
          ),
          child: Text(
            label,
            style: text.labelSmall?.copyWith(
              color: selected ? palette.shell : palette.onShell,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
