import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/student_theme.dart';
import '../theme/student_tokens.dart';
import 'data_text.dart';
import 'headline_text.dart';
import 'student_cards.dart';
import 'student_page.dart';

/// Centres [child] in the space it has (the design system's centred state,
/// `.center`, fills its working area and centres its parts), and scrolls
/// when that space is too short (a small phone, the keyboard open, large
/// text), so a message never overflows. Inside a parent that already
/// scrolls it just centres.
class ScrollableCenter extends StatelessWidget {
  const ScrollableCenter({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) return Center(child: child);
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

/// A grey block (surface-2) while content loads (rvm-ds@1 `.sk`: "grey
/// blocks pulse while data arrives"): it pulses gently, fading to half and
/// back every 1.6 s on the design system's easing. When the phone asks for
/// less motion it is the plain grey block and nothing moves.
///
/// [onShell] draws it for the near-black summary block: the shell's own
/// grey (shell-surface-2), so a loading line there is neither page grey
/// nor a hole.
///
/// The pulse is an opacity animation over a block drawn once, so a frame
/// costs no rebuild. Blocks shown together start together and pulse as
/// one.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.radius = StudentRadii.sm,
    this.onShell = false,
  });

  final double width;
  final double height;
  final double radius;
  final bool onShell;

  /// Each half of the pulse: to [dimmest] and back.
  static const halfPulse = Duration(milliseconds: 800);

  /// The block's opacity at the faint end of the pulse.
  static const dimmest = 0.5;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: ShimmerBox.halfPulse,
  );

  late final Animation<double> _opacity = Tween<double>(
    begin: 1,
    end: ShimmerBox.dimmest,
  ).animate(CurvedAnimation(parent: _controller, curve: StudentMotion.easing));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final block = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: widget.onShell ? palette.shellSurface2 : palette.surface2,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return block;
    return FadeTransition(opacity: _opacity, child: block);
  }
}

/// One loading placeholder (rvm-ds@1 `state` loading): a short line, a
/// card-sized block and a longer line, grey on the page. A line (`.sk`) is
/// 16 high at radius 8, the block (`.sk.big`) 88 high at the card radius,
/// and they sit 16 apart, as the design system's loading state lays its
/// blocks in the working area (`.body`, 16 between its parts).
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 0.55,
          child: ShimmerBox(height: 16),
        ),
        SizedBox(height: StudentPageBody.gap),
        ShimmerBox(height: 88, radius: StudentRadii.card),
        SizedBox(height: StudentPageBody.gap),
        FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 0.8,
          child: ShimmerBox(height: 16),
        ),
      ],
    );
  }
}

/// The loading state of a screen (rvm-ds@1 `state` loading, "grey blocks
/// pulse while data arrives. No spinner."): [count] card placeholders in
/// the working area (StudentPageBody's 20 around and 16 between, kept to
/// its width on a tablet), read out once as "Loading".
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) => ListView.separated(
            padding: EdgeInsets.symmetric(
              horizontal: StudentPageBody.sidesFor(constraints.maxWidth),
              vertical: StudentPageBody.side,
            ),
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count,
            separatorBuilder: (_, _) =>
                const SizedBox(height: StudentPageBody.gap),
            itemBuilder: (_, _) => const SkeletonCard(),
          ),
        ),
      ),
    );
  }
}

/// The design system's centred state (`.center`), shared by the empty and
/// the error state: the icon in a 64 round on the card grey, the title as
/// the h2 (a heading), a muted line, then [children] (the actions), 12
/// apart, centred in the space there is (ScrollableCenter) and kept to 420
/// on a tablet. It sits where the working area would, so its sides are the
/// page's 20 and the state's own 16, and 20 + 32 above and below.
///
/// The words wrap between them, never through one, at any text size
/// (WholeWordsText).
class _CentredState extends StatelessWidget {
  const _CentredState({
    required this.icon,
    required this.title,
    this.message,
    this.children = const [],
    this.titleLive = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final List<Widget> children;

  /// The title is read out when it appears (an error).
  final bool titleLive;

  static const _round = 64.0;
  static const _sides = StudentPageBody.side + RvmSpacing.md;
  static const _ends = StudentPageBody.side + RvmSpacing.xl;
  static const _gap = SizedBox(height: StudentStack.gap);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sides, vertical: _ends),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: StudentEmptyState.maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: _round,
                height: _round,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: palette.fg1, size: StudentSizes.iconLg),
              ),
              _gap,
              Semantics(
                header: true,
                liveRegion: titleLive,
                child: WholeWordsText(
                  title,
                  textAlign: TextAlign.center,
                  style: text.headlineSmall,
                ),
              ),
              if (message != null) ...[
                _gap,
                WholeWordsText(
                  message!,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ],
              for (final child in children) ...[_gap, child],
            ],
          ),
        ),
      ),
    );
  }
}

/// A screen or a list with nothing in it (rvm-ds@1 `state` empty, `.center`):
/// the icon in a 64 round on the card grey, the title as the h2, the muted
/// line and the screen's own [action] under them.
class StudentEmptyState extends StatelessWidget {
  const StudentEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  /// The widest the centred state grows (a tablet).
  static const maxWidth = 420.0;

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => _CentredState(
    icon: icon,
    title: title,
    message: message,
    children: [?action],
  );
}

/// The words and icon for a [Failure], in the student's language.
///
/// Every failure type has its own wording, so the screen says the real cause
/// (no internet, a slow network, a server fault) instead of a generic line.
/// The app's own words are used rather than [Failure.message], which
/// core_network writes in English.
class FailureCopy {
  const FailureCopy({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  static FailureCopy of(Failure failure, AppLocalizations l10n) {
    // A module the server has switched off is not a server fault. The same
    // wording covers every screen, so no screen turns a 503 MODULE_OFF into
    // "Server problem".
    if (failure is ServerFailure) {
      if (failure.code == 'MODULE_OFF') {
        return FailureCopy(
          icon: Icons.lock_clock_rounded,
          title: l10n.errorNotOpenTitle,
          body: l10n.errorNotOpenBody,
        );
      }
      if (failure.code == 'NOT_READY') {
        return FailureCopy(
          icon: Icons.hourglass_bottom_rounded,
          title: l10n.errorStartingTitle,
          body: l10n.errorStartingBody,
        );
      }
    }
    // The server answers `NOT_LINKED` with a 404 for an unlinked account, so
    // the check is on the code, not on the class: a 404 would otherwise read
    // as a plain "not found".
    if (failure.code == 'NOT_LINKED') {
      return FailureCopy(
        icon: Icons.link_off_rounded,
        title: l10n.errorNotLinkedTitle,
        body: l10n.errorNotLinkedBody,
      );
    }
    if (failure is ForbiddenFailure &&
        (failure.code == 'NOT_ELIGIBLE' ||
            failure.code == 'STAGE_REQUIRED' ||
            failure.code == 'NOT_MODERATOR')) {
      return FailureCopy(
        icon: Icons.lock_outline_rounded,
        title: l10n.errorNotEligibleTitle,
        body: l10n.errorNotEligibleBody,
      );
    }
    return switch (failure) {
      NoConnectionFailure() => FailureCopy(
        icon: Icons.wifi_off_rounded,
        title: l10n.errorNoConnectionTitle,
        body: l10n.errorNoConnectionBody,
      ),
      TimeoutFailure() => FailureCopy(
        icon: Icons.hourglass_bottom_rounded,
        title: l10n.errorTimeoutTitle,
        body: l10n.errorTimeoutBody,
      ),
      UnauthorizedFailure() => FailureCopy(
        icon: Icons.lock_outline_rounded,
        title: l10n.errorSessionTitle,
        body: l10n.errorSessionBody,
      ),
      ForbiddenFailure() => FailureCopy(
        icon: Icons.block_rounded,
        title: l10n.errorForbiddenTitle,
        body: l10n.errorForbiddenBody,
      ),
      NotFoundFailure() => FailureCopy(
        icon: Icons.search_off_rounded,
        title: l10n.errorNotFoundTitle,
        body: l10n.errorNotFoundBody,
      ),
      TooManyRequestsFailure() => FailureCopy(
        icon: Icons.schedule_rounded,
        title: l10n.errorTooManyTitle,
        body: l10n.errorTooManyBody,
      ),
      ServerFailure() => FailureCopy(
        icon: Icons.cloud_off_rounded,
        title: l10n.errorServerTitle,
        body: l10n.errorServerBody,
      ),
      BadResponseFailure() => FailureCopy(
        icon: Icons.error_outline_rounded,
        title: l10n.errorRequestTitle,
        body: l10n.errorRequestBody,
      ),
      ParseFailure() => FailureCopy(
        icon: Icons.help_outline_rounded,
        title: l10n.errorParseTitle,
        body: l10n.errorParseBody,
      ),
      UnknownFailure() => FailureCopy(
        icon: Icons.error_outline_rounded,
        title: l10n.errorUnknownTitle,
        body: l10n.errorUnknownBody,
      ),
    };
  }
}

/// The app's own line for a [Failure], never the server's English message.
String failureLine(Failure failure, AppLocalizations l10n) =>
    FailureCopy.of(failure, l10n).body;

/// A load that failed (student_app #1, item 7; rvm-ds@1 `state` error,
/// `.center`): the real cause, with its icon in a 64 round on the card
/// grey, its title as the h2 (read out as it appears) and its line muted;
/// the server's reference when the reply carried one, so the student can
/// read it out to support or copy it (Copy reference ID, the outline pill);
/// and Try again as the dark pill at the medium size (dark-md), as every
/// screen of the design system draws its error and as the shell's tabs
/// show it (plan question Q-S15).
class StudentErrorState extends StatelessWidget {
  const StudentErrorState({super.key, required this.failure, this.onRetry});

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final copy = FailureCopy.of(failure, l10n);
    final requestId = failure.requestId;
    final retry = onRetry;
    return _CentredState(
      icon: copy.icon,
      title: copy.title,
      message: copy.body,
      titleLive: true,
      children: [
        if (requestId != null)
          RequestIdBox(requestId: requestId, centred: true),
        if (retry != null)
          FilledButton.icon(
            style: StudentButtonStyles.dark(
              context,
              size: StudentButtonSize.md,
              expand: false,
            ),
            onPressed: retry,
            icon: const Icon(Icons.refresh_rounded),
            // Whole words at large text, as every pill's label.
            label: WholeWordsText(l10n.retry, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}

/// One part of a screen that failed, where the screen loads its parts one
/// by one (Home): the real cause in a card, the server's request id when
/// the reply carried one, and Try again as the dark pill (the rvm-ds@1
/// error state's `Try again`, dark-md). The other parts stay as they are.
class StudentSectionError extends StatelessWidget {
  const StudentSectionError({
    super.key,
    required this.failure,
    required this.onRetry,
  });

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final copy = FailureCopy.of(failure, l10n);
    final requestId = failure.requestId;
    return StudentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  copy.icon,
                  color: palette.danger,
                  size: StudentSizes.iconMd,
                ),
              ),
              const SizedBox(width: RvmSpacing.sm),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(copy.title, style: text.titleSmall),
                ),
              ),
            ],
          ),
          const SizedBox(height: RvmSpacing.xs),
          Text(copy.body, style: text.bodySmall),
          if (requestId != null) ...[
            const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            RequestIdBox(requestId: requestId),
          ],
          const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
          FilledButton.icon(
            style: StudentButtonStyles.dark(
              context,
              size: StudentButtonSize.md,
              expand: false,
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.retry),
          ),
        ],
      ),
    );
  }
}

/// One part of a screen with nothing in it yet: its icon and one muted
/// line in a card, so the part keeps its place without looking broken.
class StudentSectionEmpty extends StatelessWidget {
  const StudentSectionEmpty({
    super.key,
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return StudentCard(
      child: Row(
        children: [
          StudentIconBox(icon: icon, color: palette.fg2),
          const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.fg2),
            ),
          ),
        ],
      ),
    );
  }
}

/// The server's id for a failed request: "Reference ID" as a caption over
/// the id itself (JetBrains Mono, which the student can select), then Copy
/// reference ID, the outline pill at the medium size (the design system's
/// error state draws the copy as an outline button), which copies it and
/// says so. [centred] lines it up under a centred state's words; otherwise
/// it starts at the edge, as in a part's error card.
class RequestIdBox extends StatelessWidget {
  const RequestIdBox({
    super.key,
    required this.requestId,
    this.centred = false,
  });

  final String requestId;
  final bool centred;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final align = centred
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centred ? TextAlign.center : TextAlign.start;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        // Whole words at large text ("Referenc|e ID" otherwise in a
        // section's error on a narrow phone).
        WholeWordsText(
          l10n.requestIdLabel,
          textAlign: textAlign,
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 2),
        DataText(requestId, textAlign: textAlign),
        const SizedBox(height: RvmSpacing.sm),
        OutlinedButton.icon(
          style: StudentButtonStyles.outline(
            context,
            size: StudentButtonSize.md,
            expand: false,
          ),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: requestId));
            if (!context.mounted) return;
            ScaffoldMessenger.maybeOf(context)
              ?..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.copied)));
          },
          icon: const Icon(Icons.copy_rounded),
          // Whole words at large text ("Copy ref|erence ID" at 3x on a 320
          // phone otherwise).
          label: WholeWordsText(l10n.copyRequestId, textAlign: textAlign),
        ),
      ],
    );
  }
}

/// Says why a button did not complete, in the student's language. For an
/// action (a reply, a reaction, a booking) where the list stays on screen.
void showFailureSnackBar(BuildContext context, Object error) {
  final failure = error is Failure ? error : const UnknownFailure();
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(failureLine(failure, context.l10n))));
}
