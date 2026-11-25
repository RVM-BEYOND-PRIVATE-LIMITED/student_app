import 'dart:math' as math;

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/states.dart';
import '../../widgets/student_page.dart';
import '../connectivity/offline_banner.dart';

/// The shared states, one per tab, so they can be checked on a real phone
/// (student_app #1, check 8): the skeleton, the empty state, the error with
/// its request id and retry, and the offline bar.
///
/// The rvm-ds@1 template look (#102): the dark app bar with the screen's
/// name, then the tabs in the working area (`.tabs`: a grey pill track,
/// the chosen tab the page colour), and under them the chosen state. A
/// swipe changes the tab too.
class StatesGalleryScreen extends StatelessWidget {
  const StatesGalleryScreen({super.key});

  /// Shown in the error preview. It is a placeholder, not a server's id.
  static const sampleRequestId = 'sample-request-id';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.devSharedStates)),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final sides = StudentPageBody.sidesFor(constraints.maxWidth);
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      sides,
                      StudentPageBody.side,
                      sides,
                      0,
                    ),
                    child: _GalleryTabs(
                      labels: [
                        l10n.gallerySkeleton,
                        l10n.galleryEmpty,
                        l10n.galleryError,
                        l10n.galleryOffline,
                      ],
                    ),
                  );
                },
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    const SkeletonList(),
                    StudentEmptyState(
                      icon: Icons.inbox_outlined,
                      title: l10n.emptyTitle,
                      message: l10n.emptyBody,
                    ),
                    StudentErrorState(
                      failure: const ServerFailure.status(
                        503,
                        requestId: sampleRequestId,
                      ),
                      onRetry: () {},
                    ),
                    Column(
                      children: [
                        const OfflineBar(),
                        Expanded(
                          child: StudentEmptyState(
                            icon: Icons.inbox_outlined,
                            title: l10n.emptyTitle,
                            message: l10n.emptyBody,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tabs as the design system draws them (`.tabs`): a grey pill track
/// with a 4 px inset, the tabs sharing its width evenly, each 40 high
/// (taller at large text) with its label at 14 and 700; the chosen tab is
/// the page colour. The others' labels are muted, so the choice does not
/// rest on the page colour alone (white on the card grey is 1.07:1; the
/// design draws every label in ink, plan question Q-S13). When a label
/// does not fit its even share (large text, the long-text locale, a long
/// Hindi label) the tabs take their labels' widths and the track scrolls.
class _GalleryTabs extends StatelessWidget {
  const _GalleryTabs({required this.labels});

  final List<String> labels;

  static const _inset = 4.0;
  static const _height = 40.0;

  /// The room each side of a label keeps: a little in an even share (the
  /// design's tabs have none), more when the tabs scroll, so the chosen
  /// pill does not hug its word.
  static const _evenPadding = RvmSpacing.sm;
  static const _scrollPadding = RvmSpacing.md;

  /// Whether every label fits its even share of [width] on one line.
  bool _fitEvenly(BuildContext context, TextStyle? style, double width) {
    final share = width / labels.length - 2 * _evenPadding;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final wide = painter.width;
      painter.dispose();
      if (wide > share) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 14, height: 20 / 14);
    // The tab grows with its label's line at large text.
    final line = MediaQuery.textScalerOf(context).scale(14) * 20 / 14;
    final height = math.max(_height, line + 2 * RvmSpacing.sm);
    final round = BorderRadius.circular(StudentRadii.full);
    return Container(
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(color: palette.surface, borderRadius: round),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final even = _fitEvenly(context, style, constraints.maxWidth);
          return TabBar(
            isScrollable: !even,
            tabAlignment: even ? TabAlignment.fill : TabAlignment.start,
            dividerHeight: 0,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(color: palette.bg, borderRadius: round),
            splashBorderRadius: round,
            labelColor: palette.fg1,
            unselectedLabelColor: palette.fg2,
            labelStyle: style,
            unselectedLabelStyle: style,
            labelPadding: EdgeInsets.symmetric(
              horizontal: even ? _evenPadding : _scrollPadding,
            ),
            tabs: [
              for (final label in labels)
                Tab(height: height, child: Text(label, maxLines: 1)),
            ],
          );
        },
      ),
    );
  }
}
