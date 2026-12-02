import 'dart:async';

import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'package:go_router/go_router.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_page.dart';
import '../home/home_parts.dart';

/// Clears Campus's cookies from the web view (student_app #2, item 10). The
/// page never gets the app's token; the Campus session lives only in the web
/// view's cookie store, and it goes on sign-out and when the gate closes.
Future<void> clearCampusCookies() => WebViewCookieManager().clearCookies();

/// Campus inside the Jobs tab (student_app #2, item 9). The one-minute
/// hand-off link is loaded as the top-level page and is never stored, logged
/// or shown (its fragment is a token). Links to any other host, and `tel:`,
/// `mailto:`, WhatsApp, Meet and unknown schemes, open outside the app.
class CampusWebView extends StatefulWidget {
  const CampusWebView({super.key, required this.url});

  final Uri? url;

  @override
  State<CampusWebView> createState() => _CampusWebViewState();
}

class _CampusWebViewState extends State<CampusWebView> {
  late final WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;

  /// A page has been drawn since the last (re)start: until then the page
  /// is blank, so the skeleton covers it.
  bool _drawn = false;
  String? _allowedHost;

  // The gate, when the screen opens without a hand-off link (Pack 03 draws
  // the locked, consent-missing, opening and error states here).
  JobsAccess? _access;
  Failure? _gateFailure;
  bool _gateLoading = false;
  bool _opening = false;
  bool _granting = false;
  bool _consentChecked = false;
  List<ConsentRecord> _consents = const [];

  @override
  void initState() {
    super.initState();
    final url = widget.url;
    if (url == null) {
      // No link: the gate decides what to show.
      _controller = null;
      _gateLoading = true;
      unawaited(_loadGate());
      return;
    }
    _allowedHost = url.host.toLowerCase();
    late final WebViewController controller;
    // The page colour is set in didChangeDependencies: the theme cannot be
    // read before initState has finished.
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigation,
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _loading = true;
                _failed = false;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() {
                _loading = false;
                // A failed load ends here too; its page is the phone's own
                // error page, which the error covers.
                if (!_failed) _drawn = true;
              });
            }
            // window.open and target="_blank" would otherwise do nothing in
            // this web view. Send the link to the app, which keeps the same
            // site inside the web view and hands anything else to the phone.
            unawaited(controller.runJavaScript(_openLinkBridge));
          },
          onWebResourceError: (error) {
            // A sub-resource failing does not blank the page.
            if (error.isForMainFrame ?? false) {
              if (mounted) {
                setState(() {
                  _loading = false;
                  _failed = true;
                });
              }
            }
          },
        ),
      );
    _controller = controller;
    unawaited(
      controller.addJavaScriptChannel(
        _openLinkChannel,
        onMessageReceived: (message) => _openFromPage(message.message),
      ),
    );
    unawaited(_allowFileUpload(controller));
    // The load is fired after the first frame so the widget is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.loadRequest(url);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The page colour (rvm-ds@1 bg) shows until Campus draws; it follows a
    // change of theme.
    final controller = _controller;
    if (controller != null) {
      unawaited(controller.setBackgroundColor(context.palette.bg));
    }
  }

  void _retry() {
    final url = widget.url;
    final controller = _controller;
    if (url == null || controller == null) return;
    // The skeleton covers the phone's own error page until Campus draws.
    setState(() => _drawn = false);
    unawaited(controller.loadRequest(url));
  }

  /// Campus's résumé upload opens the phone's file picker (student_app #2,
  /// item 9). Android's WebView asks the host app to show it; without this,
  /// a file input does nothing.
  Future<void> _allowFileUpload(WebViewController controller) async {
    final platform = controller.platform;
    if (platform is! AndroidWebViewController) return;
    await platform.setOnShowFileSelector((params) async {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      return (result?.files ?? const [])
          .map((file) => file.path)
          .whereType<String>()
          .toList();
    });
  }

  static const _openLinkChannel = 'RvmOpenLink';

  /// Installed after every page load. It is idempotent per document, so a
  /// page that replaces `window.open` after us is caught again.
  static const _openLinkBridge =
      '''
(function () {
  if (window.__rvmOpenLinkInstalled) return;
  window.__rvmOpenLinkInstalled = true;
  window.open = function (url) {
    try { window.$_openLinkChannel.postMessage(String(url)); } catch (_) {}
    return null;
  };
  document.addEventListener('click', function (event) {
    var link = event.target && event.target.closest
      ? event.target.closest('a[target="_blank"]')
      : null;
    if (link && link.href) {
      event.preventDefault();
      try { window.$_openLinkChannel.postMessage(String(link.href)); } catch (_) {}
    }
  }, true);
})();
''';

  /// A link the page tried to open in a new window. The same site stays in
  /// the web view; everything else opens outside, like the navigation rule.
  void _openFromPage(String raw) {
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    final scheme = uri.scheme.toLowerCase();
    if ((scheme == 'http' || scheme == 'https') &&
        _sameSite(uri.host.toLowerCase()) &&
        !_looksLikeDownload(uri)) {
      final controller = _controller;
      if (controller != null) {
        unawaited(controller.loadRequest(uri));
        return;
      }
    }
    unawaited(_openOutside(uri));
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    if ((scheme == 'http' || scheme == 'https')) {
      // A download opens outside the app, where Android's downloader handles
      // it: the web view has no download UI of its own.
      if (_looksLikeDownload(uri)) {
        _openOutside(uri);
        return NavigationDecision.prevent;
      }
      if (_sameSite(host)) return NavigationDecision.navigate;
    }
    _openOutside(uri);
    return NavigationDecision.prevent;
  }

  /// True for the hand-off host and its subdomains (Campus stays on
  /// `jobs.rvmcad.org`, but a redirect to `www.` or another subdomain of the
  /// same site must not leave the app).
  bool _sameSite(String host) {
    final allowed = _allowedHost;
    if (allowed == null) return false;
    return host == allowed ||
        host.endsWith('.$allowed') ||
        allowed.endsWith('.$host');
  }

  /// A file the web view cannot show, opened by the phone instead.
  static bool _looksLikeDownload(Uri uri) {
    final path = uri.path.toLowerCase();
    const extensions = [
      '.pdf',
      '.doc',
      '.docx',
      '.xls',
      '.xlsx',
      '.ppt',
      '.pptx',
      '.zip',
      '.csv',
      '.txt',
      '.png',
      '.jpg',
      '.jpeg',
    ];
    if (extensions.any(path.endsWith)) return true;
    final query = uri.query.toLowerCase();
    return query.contains('download=') || query.contains('attachment=');
  }

  Future<void> _openOutside(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // A link nothing can open is simply not opened; the page stays.
    }
  }

  Future<void> _loadGate() async {
    setState(() {
      _gateLoading = true;
      _gateFailure = null;
    });
    try {
      final api = getIt<StudentApi>();
      final access = await api.jobsAccess();
      final (consents, _) = await api.consentsResult();
      if (!mounted) return;
      setState(() {
        _access = access;
        _consents = consents ?? const [];
        _gateLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _gateFailure = error is Failure ? error : const UnknownFailure();
        _gateLoading = false;
      });
    }
  }

  Future<void> _openJobs() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final handoff = await getIt<StudentApi>().campusHandoff();
      final uri = handoff.uri;
      if (!mounted) return;
      if (uri == null) {
        setState(() => _opening = false);
        return;
      }
      unawaited(
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => CampusWebView(url: uri)),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _opening = false;
        _gateFailure = error is Failure ? error : const UnknownFailure();
      });
    }
  }

  ConsentRecord? _record(String purpose) {
    for (final record in _consents) {
      if (record.purpose == purpose) return record;
    }
    return null;
  }

  Future<void> _grantAndOpen() async {
    if (_granting) return;
    final share = _record('share_profile');
    final marketing = _record('marketing_story');
    if (share?.textVersion == null || marketing?.textVersion == null) {
      // No text version to send: do not invent one.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              context,
              'Open Profile to give this consent.',
              'यह सहमति देने के लिए प्रोफ़ाइल खोलें।',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _granting = true);
    try {
      final (_, failure) = await getIt<StudentApi>().setConsentsResult(
        shareProfile: true,
        marketingStory: marketing!.granted,
        shareProfileVersion: share!.textVersion!,
        marketingStoryVersion: marketing.textVersion!,
      );
      if (!mounted) return;
      if (failure != null) {
        showFailureSnackBar(context, failure);
        return;
      }
      await _loadGate();
      if (!mounted) return;
      if (_access?.allowed == true) await _openJobs();
    } finally {
      if (mounted) setState(() => _granting = false);
    }
  }

  String _reasonText(BuildContext context, JobsReason? reason) {
    final l10n = context.l10n;
    return switch (reason) {
      JobsReason.notLinked => l10n.jobsReasonNotLinked,
      JobsReason.feePending => l10n.jobsReasonFeePending,
      JobsReason.consentMissing => l10n.jobsReasonConsentMissing,
      JobsReason.ageNotConfirmed => l10n.jobsReasonAge,
      JobsReason.accountBlocked => l10n.jobsReasonBlocked,
      JobsReason.notOpenYet => l10n.jobsReasonNotOpen,
      null => l10n.jobsReasonUnknown,
    };
  }

  String _nextText(BuildContext context, JobsReason? reason) {
    final l10n = context.l10n;
    return switch (reason) {
      JobsReason.notLinked => l10n.jobsNextNotLinked,
      JobsReason.feePending => l10n.jobsNextFeePending,
      JobsReason.consentMissing => l10n.jobsNextConsentMissing,
      JobsReason.ageNotConfirmed => l10n.jobsNextAge,
      JobsReason.accountBlocked => l10n.jobsNextBlocked,
      JobsReason.notOpenYet => l10n.jobsNextNotOpen,
      null => l10n.jobsNextUnknown,
    };
  }

  Widget _gate(BuildContext context) {
    final l10n = context.l10n;
    if (_gateLoading) return const TabSkeleton();
    final failure = _gateFailure;
    if (failure != null) {
      return StudentErrorState(failure: failure, onRetry: _loadGate);
    }
    final access = _access;
    if (access == null) return const TabSkeleton();
    if (access.allowed) {
      return StudentPageBody(
        children: [
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.jobsOpenTitle, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: RvmSpacing.xs),
                Text(l10n.jobsOpenBody, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: RvmSpacing.md),
                StudentFadeButton(
                  onPressed: _opening ? null : _openJobs,
                  busy: _opening,
                  child: Text(l10n.jobsOpenButton),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final reason = access.reason;
    final consentMissing = reason == JobsReason.consentMissing;
    return StudentPageBody(
      children: [
        StudentCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.jobsOpenTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StudentPill(
                    label: tr(context, 'Locked', 'बंद'),
                    tone: StudentPillTone.bad,
                  ),
                ],
              ),
              const SizedBox(height: RvmSpacing.xs),
              Text(
                _reasonText(context, reason),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: RvmSpacing.xs),
              Text(
                _nextText(context, reason),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (reason == JobsReason.feePending ||
                  reason == JobsReason.notLinked) ...[
                const SizedBox(height: RvmSpacing.md),
                FilledButton(
                  style: StudentButtonStyles.dark(
                    context,
                    size: StudentButtonSize.md,
                  ),
                  onPressed: () => unawaited(
                    context.push(
                      reason == JobsReason.feePending
                          ? Routes.fees
                          : Routes.home,
                    ),
                  ),
                  child: Text(
                    reason == JobsReason.feePending
                        ? tr(context, 'Pay fees', 'फीस जमा करें')
                        : tr(context, 'Open Home', 'होम खोलें'),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (consentMissing)
          StudentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _consentChecked,
                  onChanged: (value) =>
                      setState(() => _consentChecked = value ?? false),
                  title: Text(l10n.consentShareProfileName),
                ),
                const SizedBox(height: RvmSpacing.sm),
                StudentFadeButton(
                  onPressed: (!_consentChecked || _granting)
                      ? null
                      : _grantAndOpen,
                  busy: _granting,
                  child: Text(l10n.jobsOpenButton),
                ),
              ],
            ),
          ),
        OutlinedButton(
          style: StudentButtonStyles.outline(
            context,
            size: StudentButtonSize.md,
            expand: false,
          ),
          onPressed: _loadGate,
          child: Text(l10n.jobsCheckAgain),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = _controller;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || controller == null) return;
        if (await controller.canGoBack()) {
          await controller.goBack();
          return;
        }
        if (!context.mounted) return;
        Navigator.of(context).pop();
      },
      child: Scaffold(
        // The shell app bar (the theme): "Jobs" and the back button (C01,
        // an icon button on the shell), which goes back inside Campus first.
        appBar: AppBar(
          title: Text(l10n.tabJobs),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () async {
              if (controller != null && await controller.canGoBack()) {
                await controller.goBack();
                return;
              }
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
          ),
        ),
        body: controller == null
            ? _gate(context)
            : Stack(
                children: [
                  WebViewWidget(controller: controller),
                  Positioned.fill(
                    child: CampusLoadCover(
                      drawn: _drawn,
                      loading: _loading,
                      failed: _failed,
                      onRetry: _retry,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    // Never add the URL: its fragment is a one-use token.
    properties.add(FlagProperty('loading', value: _loading, ifTrue: 'loading'));
  }
}

/// What lies over Campus while it is not ready (rvm-ds@1
/// `student.campus_web_view`):
///
/// * before the page is first drawn ([drawn] false), the skeleton on the
///   page colour, never a spinner on a blank page;
/// * when the page could not load ([failed]), the error with Try again
///   (C02, the outline pill, full width);
/// * while a later page loads over one already drawn, a thin line at the
///   top, the page still in view; with less motion the line stands still,
///   drawn whole;
/// * otherwise nothing, and every touch reaches the page.
///
/// A change between them fades (200 ms, the design system's easing); with
/// less motion it just changes. The look fading out takes no touches and
/// is not read out, and it stays the same look while it fades (its shimmer
/// runs on, its "Loading" is not announced again).
class CampusLoadCover extends StatelessWidget {
  const CampusLoadCover({
    super.key,
    required this.drawn,
    required this.loading,
    required this.failed,
    required this.onRetry,
  });

  final bool drawn;
  final bool loading;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final page = context.palette.bg;
    final (Object look, Widget cover) = failed
        ? (
            'failed',
            ColoredBox(
              color: page,
              child: StudentEmptyState(
                icon: Icons.cloud_off_rounded,
                title: l10n.jobsWebError,
                action: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.retry),
                ),
              ),
            ),
          )
        : !drawn
        ? ('first', ColoredBox(color: page, child: const TabSkeleton()))
        : loading
        ? (
            'next',
            Align(
              alignment: Alignment.topCenter,
              // A cue over a page already in view: not read out.
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  minHeight: 2,
                  value: still ? 1 : null,
                ),
              ),
            ),
          )
        : ('none', const SizedBox.shrink());
    return AnimatedSwitcher(
      duration: still ? Duration.zero : StudentMotion.base,
      switchInCurve: StudentMotion.easing,
      switchOutCurve: StudentMotion.easing,
      transitionBuilder: _fade,
      layoutBuilder: _layers,
      child: KeyedSubtree(key: ValueKey(look), child: cover),
    );
  }

  // A plain fade with no key of its own, so the switcher keys each look's
  // fade by its turn: no two layers ever share a key, even when a look
  // comes back while its last copy is still fading out.
  static Widget _fade(Widget child, Animation<double> animation) =>
      FadeTransition(opacity: animation, child: child);

  // Each layer carries its fade's key, so the look that starts to fade out
  // keeps its place in the tree: wrapped anew, it would be built again
  // from scratch.
  static Widget _layers(Widget? current, List<Widget> previous) => Stack(
    fit: StackFit.expand,
    children: [
      for (final old in previous)
        _CoverLayer(key: old.key, leaving: true, child: old),
      if (current != null)
        _CoverLayer(key: current.key, leaving: false, child: current),
    ],
  );
}

/// One look of [CampusLoadCover]: while it fades out ([leaving]) it takes
/// no touches, which reach the page, and says nothing to the screen reader.
class _CoverLayer extends StatelessWidget {
  const _CoverLayer({super.key, required this.leaving, required this.child});

  final bool leaving;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: leaving,
    child: ExcludeSemantics(excluding: leaving, child: child),
  );
}
