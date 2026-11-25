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

/// Centres [child] in the space it has, and scrolls when that space is too
/// short (a small phone, the keyboard open, large text), so a message never
/// overflows. Inside a parent that already scrolls it just centres.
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

/// A grey block (surface-2) that shimmers while content loads: a lighter
/// band sweeps across it, gently, every 1.6 s. When the phone asks for less
/// motion it is the plain grey block, with no band.
///
/// [onShell] draws it for the near-black summary block: the shell's own
/// grey (shell-surface-2) with its hairline colour as the band, so a
/// loading line there is neither page grey nor a hole.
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

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
    final radius = BorderRadius.circular(widget.radius);
    final block = widget.onShell ? palette.shellSurface2 : palette.surface2;
    final band = widget.onShell ? palette.shellBorder : palette.surface;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(color: block, borderRadius: radius),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value * 2 - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment(-1 + t, 0),
              end: Alignment(1 + t, 0),
              colors: [block, band, block],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}

/// One loading placeholder (rvm-ds@1 `state` loading): a short line, a
/// card-sized block and a longer line, grey on the page. A line (`.sk`) is
/// 16 high at radius 8, the block (`.sk.big`) 88 high at the card radius.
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
        SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        ShimmerBox(height: 88, radius: StudentRadii.card),
        SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
        FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 0.8,
          child: ShimmerBox(height: 16),
        ),
      ],
    );
  }
}

/// The loading state of a list: [count] card placeholders, read out as
/// "Loading".
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView.separated(
          padding: const EdgeInsets.all(RvmSpacing.md),
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(height: RvmSpacing.md),
          itemBuilder: (_, _) => const SkeletonCard(),
        ),
      ),
    );
  }
}

/// A list with nothing in it.
class StudentEmptyState extends StatelessWidget {
  const StudentEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.all(RvmSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.palette.surface2,
                  borderRadius: BorderRadius.circular(RvmRadii.lg),
                ),
                child: Icon(icon, color: context.palette.fg3, size: 28),
              ),
              const SizedBox(height: RvmSpacing.md),
              Text(title, textAlign: TextAlign.center, style: text.titleMedium),
              if (message != null) ...[
                const SizedBox(height: RvmSpacing.sm),
                Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: context.palette.fg2),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: RvmSpacing.lg - 4),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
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

/// A load that failed (student_app #1, item 7): the real cause, a retry,
/// and the server's request id when the reply carried one, so the student
/// can read it out to support.
class StudentErrorState extends StatelessWidget {
  const StudentErrorState({
    super.key,
    required this.failure,
    this.onRetry,
    this.shellTab = false,
  });

  final Failure failure;
  final VoidCallback? onRetry;

  /// The error of a tab in the signed-in shell, as the hand-drawn rvm-ds@1
  /// shell draws it (the Jobs tab's error): the icon in a 64 round on the
  /// card grey, the h2 title, the muted line, and Try again as the dark
  /// pill at the medium size (dark-md). The other screens keep today's
  /// look until the shared states get their pass (plan question Q-S15).
  final bool shellTab;

  @override
  Widget build(BuildContext context) {
    if (shellTab) return _buildShellTab(context);
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final copy = FailureCopy.of(failure, l10n);
    final requestId = failure.requestId;
    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.all(RvmSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.palette.danger.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(RvmRadii.lg - 2),
                ),
                child: Icon(copy.icon, color: context.palette.danger, size: 26),
              ),
              const SizedBox(height: RvmSpacing.md),
              Semantics(
                liveRegion: true,
                child: Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: text.titleMedium,
                ),
              ),
              const SizedBox(height: RvmSpacing.sm),
              Text(
                copy.body,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: context.palette.fg2),
              ),
              if (requestId != null) ...[
                const SizedBox(height: RvmSpacing.md),
                RequestIdBox(requestId: requestId),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: RvmSpacing.lg - 4),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(l10n.retry),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(160, 48),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// [shellTab]'s look (rvm-ds@1 `.center`): 32 above and below, 16 at the
  /// sides, 12 between the parts, centred in the tab and scrolling when the
  /// tab is too short for it.
  Widget _buildShellTab(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final copy = FailureCopy.of(failure, l10n);
    final requestId = failure.requestId;
    const gap = SizedBox(height: RvmSpacing.sm + RvmSpacing.xs);
    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RvmSpacing.md,
          vertical: RvmSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  copy.icon,
                  color: palette.fg1,
                  size: StudentSizes.iconLg,
                ),
              ),
              gap,
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: text.headlineSmall,
                ),
              ),
              gap,
              Text(
                copy.body,
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              if (requestId != null) ...[
                gap,
                RequestIdBox(requestId: requestId),
              ],
              if (onRetry != null) ...[
                gap,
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
            ],
          ),
        ),
      ),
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

/// The server's id for a failed request, with a button to copy it.
class RequestIdBox extends StatelessWidget {
  const RequestIdBox({super.key, required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(RvmSpacing.md - 2, 10, 4, 10),
      decoration: BoxDecoration(
        color: context.palette.surface2,
        borderRadius: BorderRadius.circular(RvmRadii.sm),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Whole words at large text ("Referenc|e ID" otherwise in
                // a section's error on a narrow phone).
                WholeWordsText(
                  l10n.requestIdLabel,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 2),
                DataText(requestId),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.copyRequestId,
            icon: const Icon(Icons.copy_rounded, size: 20),
            color: context.palette.fg2,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: requestId));
              if (!context.mounted) return;
              ScaffoldMessenger.maybeOf(context)
                ?..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.copied)));
            },
          ),
        ],
      ),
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
