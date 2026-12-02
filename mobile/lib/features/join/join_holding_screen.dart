import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/async/observed_future.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';

/// "I want to join" until the joining flow lands in #3 (student_app #2,
/// item 4): the centres and their call buttons, from the server. No price and
/// no payment step is shown for jobs or joining here.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, the heading
/// and its line, then the centres as rows in one card; a centre with a
/// number shows "Call" and calls when tapped. Grey blocks while they load.
class JoinHoldingScreen extends StatefulWidget {
  const JoinHoldingScreen({super.key});

  @override
  State<JoinHoldingScreen> createState() => _JoinHoldingScreenState();
}

class _JoinHoldingScreenState extends State<JoinHoldingScreen> {
  late Future<List<Branch>> _branches = getIt<StudentApi>()
      .branches()
      .observed();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.doorJoinTitle)),
      body: FutureBuilder<List<Branch>>(
        future: _branches,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList(count: 3);
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return StudentErrorState(
              failure: error is Failure ? error : const UnknownFailure(),
              onRetry: () => setState(() {
                _branches = getIt<StudentApi>().branches().observed();
              }),
            );
          }
          final branches = snapshot.data ?? const <Branch>[];
          final names = [for (final branch in branches) branch.name];
          return StudentPageBody(
            children: [
              StudentHeading(l10n.joinHoldingTitle),
              StudentParagraph(l10n.joinHoldingBody),
              if (branches.isNotEmpty)
                StudentCard(
                  padding: const EdgeInsets.all(RvmSpacing.sm),
                  child: Column(
                    children: [
                      for (final (i, branch) in branches.indexed)
                        StudentModuleTile(
                          icon: branch.phoneUri == null
                              ? Icons.storefront_outlined
                              : Icons.call_rounded,
                          title: branch.name,
                          detail: branch.phoneUri == null
                              ? null
                              : l10n.alreadyPaidCall,
                          onTap: branch.phoneUri == null
                              ? null
                              : () => launchUrl(branch.phoneUri!),
                          showDivider: i < branches.length - 1,
                          fitTitlesWith: names,
                          fitDetailsWith: [l10n.alreadyPaidCall],
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
