import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/models.dart';
import '../../core/async/observed_future.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';

/// The server's device refusal (#8, item 4): a plain reason and the centre's
/// number. The app's own hints never decide this; the server's verdict does.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, the reason as
/// the page's line, then the centres that have a number as rows in one card
/// (the call icon in its box, the centre, its number); a row calls. A grey
/// block stands in while the centres load.
class DeviceRefusedScreen extends StatefulWidget {
  const DeviceRefusedScreen({super.key, this.reason});
  final String? reason;

  @override
  State<DeviceRefusedScreen> createState() => _DeviceRefusedScreenState();
}

class _DeviceRefusedScreenState extends State<DeviceRefusedScreen> {
  late final Future<List<Branch>> _branches = getIt<StudentApi>()
      .branches()
      .observed();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            context,
            'This phone cannot open videos',
            'यह फ़ोन वीडियो नहीं खोल सकता',
          ),
        ),
      ),
      body: FutureBuilder<List<Branch>>(
        future: _branches,
        builder: (context, snapshot) {
          final waiting = snapshot.connectionState == ConnectionState.waiting;
          final callable = [
            for (final branch in snapshot.data ?? const <Branch>[])
              if (branch.phoneUri != null) branch,
          ];
          final names = [for (final branch in callable) branch.name];
          final numbers = [
            for (final branch in callable) branch.callNumber ?? '',
          ];
          return StudentPageBody(
            children: [
              StudentParagraph(
                widget.reason ??
                    tr(
                      context,
                      'Your phone did not pass the security check. Use your registered phone, or ask your centre.',
                      'आपका फ़ोन सुरक्षा जाँच में सफल नहीं हुआ। अपना पंजीकृत फ़ोन इस्तेमाल करें या सेंटर से पूछें।',
                    ),
              ),
              if (waiting)
                Semantics(
                  label: context.l10n.loading,
                  liveRegion: true,
                  child: const ExcludeSemantics(
                    child: ShimmerBox(height: 88, radius: StudentRadii.card),
                  ),
                )
              else if (callable.isNotEmpty)
                StudentCard(
                  padding: const EdgeInsets.all(RvmSpacing.sm),
                  child: Column(
                    children: [
                      for (final (i, branch) in callable.indexed)
                        StudentModuleTile(
                          icon: Icons.call_rounded,
                          title: branch.name,
                          detail: branch.callNumber,
                          onTap: () => launchUrl(branch.phoneUri!),
                          showDivider: i < callable.length - 1,
                          fitTitlesWith: names,
                          fitDetailsWith: numbers,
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
