import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/models.dart';
import '../../core/async/observed_future.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../../widgets/student_reveal.dart';
import '../auth/bloc/auth_bloc.dart';
import '../home/home_parts.dart';
import '../jobs/campus_web_view.dart';
import '../language/bloc/language_bloc.dart';
import '../theme/theme_controller.dart';
import 'sign_in_settings.dart';

/// Profile (student_app #2, item 13): read-only details, the language, each
/// consent with its date and a withdraw action, the bound phone and sign-out.
/// Only contact preferences are editable later (#4); this build changes the
/// language and the consents.
///
/// Drawn as the rvm-ds@1 shell draws it (#102): the student (avatar, name,
/// the bound phone and the centre, from the admission when one is linked),
/// LANGUAGE as segmented tabs (C05), the Appearance row (C06), then Sign out
/// as the outline pill (C08) and "Ask to delete my account" as the danger
/// outline (C09). The design leaves out contact preferences and the
/// consents with Withdraw; #102 keeps both, between Appearance and Sign out.
/// Each part that loads on its own fails on its own, with the shell's
/// error and Try again (C07); the rest stays usable.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  /// The contact preferences (`/v1/me/profile`) and the consents: each
  /// loads, fails and is read again on its own.
  late Future<(Map<String, dynamic>?, Failure?)> _profile = _readProfile();
  late Future<(List<ConsentRecord>?, Failure?)> _consents = _readConsents();

  /// The admission, for the name and the centre at the top; null for a
  /// visitor, who has none (Home reads it on the same rule). It is read
  /// once, when Profile opens: nothing on Profile changes it, and when it
  /// cannot be read the stage takes the name's place until Profile opens
  /// again.
  Future<(Admission?, Failure?)>? _admission;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _admission = _readAdmission();
  }

  Future<(Map<String, dynamic>?, Failure?)> _readProfile() =>
      getIt<StudentApi>().tryGetJsonResult('/v1/me/profile').observed();

  Future<(List<ConsentRecord>?, Failure?)> _readConsents() =>
      getIt<StudentApi>().consentsResult().observed();

  Future<(Admission?, Failure?)>? _readAdmission() {
    final account = context.read<AuthBloc>().state.account;
    if (account == null || account.stage == StudentStage.visitor) return null;
    return getIt<StudentApi>().admissionResult().observed();
  }

  /// The contact preferences again (their Try again, a saved switch).
  void _reloadProfile() {
    setState(() {
      _profile = _readProfile();
    });
  }

  /// The consents again (their Try again, a withdrawal).
  void _reloadConsents() {
    setState(() {
      _consents = _readConsents();
    });
  }

  Future<void> _setContactPreference(String key, bool value) async {
    final (_, failure) = await getIt<StudentApi>().tryPatchJson(
      '/v1/me/profile',
      {
        'contact_preferences': {key: value},
      },
    );
    if (!mounted) return;
    if (failure != null) {
      showFailureSnackBar(context, failure);
      return;
    }
    _reloadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = context.watch<AuthBloc>().state.account;
    final language = context.watch<LanguageBloc>().state.language;
    final theme = getIt<ThemeController>();
    if (account == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final hindi = Localizations.localeOf(context).languageCode == 'hi';
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProfileHero(
            child: _ProfileHeader(
              account: account,
              stageName: _stageName(account, l10n),
              admission: _admission,
            ),
          ),
          HomeBody(
            children: [
              // LANGUAGE (`.cap`, capitals in English; Hindi has none) over
              // the segmented tabs (C05).
              HomeSection(
                child: Text(
                  hindi
                      ? l10n.profileLanguage
                      : l10n.profileLanguage.toUpperCase(),
                  style: text.labelSmall,
                ),
              ),
              HomeSection(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Each tab's label keeps its words whole at large text
                    // ("Engl|ish" otherwise): both take the size at which the
                    // wider one fits its tab beside the tick. The segmented
                    // button asks its labels for their size before it lays
                    // them out, so the size is worked out here, from the
                    // row's width.
                    const labels = ['English', 'हिन्दी'];
                    final scaler = wholeWordsScaler(
                      context,
                      texts: labels,
                      style: _segmentStyle(context),
                      width:
                          constraints.maxWidth / labels.length -
                          _segmentChrome(context),
                    );
                    return SegmentedButton<AppLanguage>(
                      expandedInsets: EdgeInsets.zero,
                      segments: [
                        ButtonSegment(
                          value: AppLanguage.en,
                          label: Text(labels.first, textScaler: scaler),
                        ),
                        ButtonSegment(
                          value: AppLanguage.hi,
                          label: Text(labels.last, textScaler: scaler),
                        ),
                      ],
                      selected: {language},
                      onSelectionChanged: (selection) =>
                          _setLanguage(selection.first),
                    );
                  },
                ),
              ),
              if (theme.open)
                HomeSection(
                  child: StudentCard(
                    padding: const EdgeInsets.all(RvmSpacing.sm),
                    child: ListenableBuilder(
                      listenable: theme,
                      builder: (context, _) => StudentModuleTile(
                        icon: Icons.dark_mode_outlined,
                        title: l10n.profileAppearance,
                        detail: [
                          _themeName(theme.choice, l10n),
                          if (theme.choice == ThemeChoice.system)
                            l10n.appearanceSystemNote,
                        ].join(' · '),
                        detailMaxLines: null,
                        onTap: () => _pickTheme(theme),
                      ),
                    ),
                  ),
                ),
              HomeSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeSectionTitle(title: l10n.profileContactTitle),
                    const SizedBox(height: RvmSpacing.xs),
                    Text(l10n.profileContactNote, style: text.bodySmall),
                  ],
                ),
              ),
              HomeSection(
                child: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
                  future: _profile,
                  builder: (context, snapshot) {
                    final (data, failure) = snapshot.data ?? (null, null);
                    final waiting =
                        snapshot.connectionState == ConnectionState.waiting;
                    final prefs = asMap(asMap(data)['contact_preferences']);
                    bool on(String key) => prefs[key] != false;
                    final Widget shown;
                    if (waiting) {
                      shown = const _RowsSkeleton(rows: 3, toggle: true);
                    } else if (failure != null) {
                      shown = StudentSectionError(
                        failure: failure,
                        onRetry: _reloadProfile,
                      );
                    } else {
                      // The switches' labels keep their words whole at large
                      // text ("WhatsA|pp" otherwise), all three at one size.
                      final labels = [
                        l10n.profileContactWhatsapp,
                        l10n.profileContactSms,
                        l10n.profileContactPush,
                      ];
                      Widget label(String text) =>
                          WholeWordsText(text, fitWith: labels);
                      shown = _RowsCard(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: label(l10n.profileContactWhatsapp),
                            value: on('whatsapp'),
                            onChanged: (value) =>
                                _setContactPreference('whatsapp', value),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: label(l10n.profileContactSms),
                            value: on('sms'),
                            onChanged: (value) =>
                                _setContactPreference('sms', value),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: label(l10n.profileContactPush),
                            value: on('push'),
                            onChanged: (value) =>
                                _setContactPreference('push', value),
                          ),
                        ],
                      );
                    }
                    return StudentReveal(
                      stateKey: waiting ? 0 : (failure == null ? 1 : 2),
                      child: shown,
                    );
                  },
                ),
              ),
              // Contract 0.46.0: the username and the password, while the
              // server sends them (its password switch is open).
              if (account.signIn case final signIn?) ...[
                HomeSection(
                  child: HomeSectionTitle(title: l10n.profileSignInTitle),
                ),
                HomeSection(child: SignInSettingsCard(facts: signIn)),
              ],
              if (_admission != null)
                HomeSection(
                  child: FutureBuilder<(Admission?, Failure?)>(
                    future: _admission,
                    builder: (context, snapshot) {
                      final admission = snapshot.data?.$1;
                      if (admission == null) return const SizedBox.shrink();
                      final batch = admission.batch?.name.trim() ?? '';
                      final email = admission.email?.trim() ?? '';
                      final date = admission.dateOfAdmission;
                      if (batch.isEmpty && email.isEmpty && date == null) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HomeSectionTitle(
                            title: tr(context, 'My details', 'मेरी जानकारी'),
                          ),
                          const SizedBox(height: RvmSpacing.xs),
                          Text(
                            tr(
                              context,
                              'Only your centre can change these',
                              'इन्हें सिर्फ़ सेंटर बदल सकता है',
                            ),
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: RvmSpacing.sm),
                          _RowsCard(
                            children: [
                              if (batch.isNotEmpty)
                                _DetailRow(
                                  label: tr(context, 'Batch', 'बैच'),
                                  value: batch,
                                ),
                              if (email.isNotEmpty)
                                _DetailRow(
                                  label: tr(context, 'Email', 'ईमेल'),
                                  value: email,
                                ),
                              if (date != null)
                                _DetailRow(
                                  label: tr(context, 'Admission', 'एडमिशन'),
                                  value: MaterialLocalizations.of(context)
                                      .formatMediumDate(
                                        DateTime(
                                          date.year,
                                          date.month,
                                          date.day,
                                        ),
                                      ),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              HomeSection(child: HomeSectionTitle(title: l10n.profileConsents)),
              HomeSection(
                child: FutureBuilder<(List<ConsentRecord>?, Failure?)>(
                  future: _consents,
                  builder: (context, snapshot) {
                    final (data, failure) = snapshot.data ?? (null, null);
                    final waiting =
                        snapshot.connectionState == ConnectionState.waiting;
                    final records = data ?? const <ConsentRecord>[];
                    final Widget shown;
                    if (waiting) {
                      shown = const _RowsSkeleton(rows: 2);
                    } else if (failure != null) {
                      shown = StudentSectionError(
                        failure: failure,
                        onRetry: _reloadConsents,
                      );
                    } else if (records.isEmpty) {
                      shown = StudentSectionEmpty(
                        icon: Icons.verified_user_outlined,
                        message: l10n.profileNoConsents,
                      );
                    } else {
                      shown = _RowsCard(
                        children: [
                          for (final record in records)
                            _ConsentRow(
                              record: record,
                              busy: _busy,
                              onToggle: () => _withdraw(record),
                            ),
                        ],
                      );
                    }
                    return StudentReveal(
                      stateKey: waiting ? 0 : (failure == null ? 1 : 2),
                      child: shown,
                    );
                  },
                ),
              ),
              // C08: Sign out, the outline pill (it can be undone), with what
              // it does under it.
              HomeSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _signOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(l10n.profileSignOut),
                    ),
                    const SizedBox(height: RvmSpacing.sm),
                    Text(l10n.profileSignOutNote, style: text.bodySmall),
                  ],
                ),
              ),
              // C09: the danger outline, for a step that cannot be undone.
              HomeSection(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _requestDeletion,
                  style: StudentButtonStyles.dangerOutline(context),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l10n.profileDeleteRequest),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// A language tab's label style (the theme's segmented buttons).
  static TextStyle? _segmentStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.segmentedButtonTheme.style?.textStyle?.resolve({
          WidgetState.selected,
        }) ??
        theme.textTheme.labelLarge;
  }

  /// What a language tab keeps beside its label: its sides, the tick of
  /// the chosen tab with the gap after it (at most 8), and its outline on
  /// both sides.
  static double _segmentChrome(BuildContext context) {
    final style = Theme.of(context).segmentedButtonTheme.style;
    final selected = {WidgetState.selected};
    final sides =
        style?.padding?.resolve(selected)?.horizontal ?? 2 * RvmSpacing.md;
    final tick = style?.iconSize?.resolve(selected) ?? 18;
    final outline = style?.side?.resolve(selected)?.width ?? 1;
    return sides + tick + RvmSpacing.sm + 2 * outline;
  }

  Future<void> _pickTheme(ThemeController theme) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: StudentTheme.sheetAnimation(context),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              RvmSpacing.lg,
              0,
              RvmSpacing.lg,
              RvmSpacing.lg,
            ),
            child: ListenableBuilder(
              listenable: theme,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.appearanceTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: RvmSpacing.sm),
                  RadioGroup<ThemeChoice>(
                    groupValue: theme.choice,
                    onChanged: (value) {
                      if (value != null) theme.select(value);
                    },
                    child: Column(
                      children: [
                        for (final choice in ThemeChoice.values)
                          RadioListTile<ThemeChoice>(
                            value: choice,
                            title: Text(_themeName(choice, l10n)),
                            subtitle: choice == ThemeChoice.system
                                ? Text(l10n.appearanceSystemNote)
                                : null,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: RvmSpacing.sm),
                  FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(l10n.appearanceDone),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _themeName(ThemeChoice choice, AppLocalizations l10n) =>
      switch (choice) {
        ThemeChoice.light => l10n.appearanceLight,
        ThemeChoice.dark => l10n.appearanceDark,
        ThemeChoice.system => l10n.appearanceSystem,
      };

  Future<void> _setLanguage(AppLanguage language) async {
    final bloc = context.read<LanguageBloc>();
    final auth = context.read<AuthBloc>();
    bloc.add(LanguageSelected(language));
    final (account, failure) = await getIt<StudentApi>().setLanguageResult(
      language.name,
    );
    if (account != null) auth.add(AuthAccountUpdated(account));
    if (failure != null && mounted) {
      // The choice is kept on the phone; the server's copy can be retried by
      // changing it again.
      showFailureSnackBar(context, failure);
    }
  }

  Future<void> _withdraw(ConsentRecord record) async {
    if (_busy) return;
    setState(() => _busy = true);
    final (records, readFailure) = await getIt<StudentApi>().consentsResult();
    if (!mounted) return;
    if (readFailure != null || records == null) {
      showFailureSnackBar(context, readFailure ?? const UnknownFailure());
      setState(() => _busy = false);
      return;
    }
    final share = records.firstWhere(
      (r) => r.purpose == 'share_profile',
      orElse: () => record,
    );
    final marketing = records.firstWhere(
      (r) => r.purpose == 'marketing_story',
      orElse: () => record,
    );
    final (_, writeFailure) = await getIt<StudentApi>().setConsentsResult(
      shareProfile: share.purpose == 'share_profile' ? false : share.granted,
      marketingStory: marketing.purpose == 'marketing_story'
          ? false
          : marketing.granted,
      shareProfileVersion: share.textVersion ?? 1,
      marketingStoryVersion: marketing.textVersion ?? 1,
    );
    if (!mounted) return;
    if (writeFailure != null) {
      showFailureSnackBar(context, writeFailure);
    } else {
      // Only the consents changed: the rest of Profile stays as it is.
      _reloadConsents();
    }
    setState(() => _busy = false);
  }

  Future<void> _requestDeletion() async {
    final l10n = context.l10n;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        // Large text on a small phone with the keyboard up: the whole
        // dialog scrolls, the field and its two answers with it, as the
        // sign-out confirm does. (A dialog's own actions stay put; at three
        // times text on a 320 x 568 phone with the keyboard open they left
        // the field no room and the dialog overflowed.) The answers sit
        // where the dialog puts its actions: 24 under the field, at the
        // end, 8 apart.
        scrollable: true,
        title: Text(l10n.profileDeleteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: reason,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(hintText: l10n.profileDeleteReason),
            ),
            const SizedBox(height: RvmSpacing.lg),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: RvmSpacing.sm,
              overflowSpacing: RvmSpacing.sm,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l10n.profileDeleteCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(l10n.profileDeleteSend),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final (_, failure) = await getIt<StudentApi>().tryPostJson(
      '/v1/me/deletion-request',
      {'reason': reason.text.trim()},
    );
    if (!mounted) return;
    if (failure != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failureLine(failure, l10n))));
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.profileDeleteSent)));
  }

  Future<void> _signOut() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        // Large text on a small phone: the whole dialog scrolls, its two
        // answers with it. (A dialog's own actions stay put, and at three
        // times text on a 320 x 568 phone the two of them alone are taller
        // than the screen.) The answers sit where the dialog puts its
        // actions: 24 under the words, at the end, 8 apart.
        scrollable: true,
        title: Text(l10n.profileSignOutConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.profileSignOutConfirmBody),
            const SizedBox(height: RvmSpacing.lg),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: RvmSpacing.sm,
              overflowSpacing: RvmSpacing.sm,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l10n.profileSignOutConfirmCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: StudentButtonStyles.dangerOutline(context),
                  child: Text(l10n.profileSignOutConfirmAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await clearCampusCookies();
    if (!mounted) return;
    context.read<AuthBloc>().add(const AuthSignOutRequested());
  }

  static String _stageName(StudentAccount account, AppLocalizations l10n) =>
      switch (account.stage) {
        StudentStage.alumni => l10n.homeStageAlumni,
        StudentStage.fullyPaid => l10n.homeStageFullyPaid,
        StudentStage.registered => l10n.homeStageRegistered,
        StudentStage.visitor => l10n.homeStageVisitor,
      };
}

/// The top of Profile (`.hstack`): the avatar, the student's name (h2) and
/// "[bound phone] · [centre]", then the fee and admission pills. The name
/// and the centre come from the admission; while it loads the name is a
/// grey bar, and when there is none (a visitor) or it cannot be read the
/// stage takes the name's place, as on Home.
/// The pack's dark profile hero: the shell under the app bar, its bottom
/// corners rounded, the student's avatar, name, phone/centre and pills.
class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.side,
        RvmSpacing.md,
        HomeLayout.side,
        RvmSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: palette.shell,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(StudentRadii.hero),
        ),
      ),
      child: HomeWidth(child: child),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.account,
    required this.stageName,
    required this.admission,
  });

  final StudentAccount account;
  final String stageName;
  final Future<(Admission?, Failure?)>? admission;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final paid = account.feeFullyPaid;
    final linked = account.linkState == LinkState.linked;
    return FutureBuilder<(Admission?, Failure?)>(
      future: admission,
      builder: (context, snapshot) {
        final loading =
            admission != null &&
            snapshot.connectionState == ConnectionState.waiting;
        final found = snapshot.data?.$1;
        final name = found?.name.trim() ?? '';
        final centre = found?.branchName.trim() ?? '';
        final line = [
          account.phoneMasked,
          centre,
        ].where((part) => part.isNotEmpty).join(' · ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Avatar(name: name),
                const SizedBox(width: RvmSpacing.sm + RvmSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StudentReveal(
                        stateKey: loading,
                        child: loading
                            ? Semantics(
                                label: l10n.loading,
                                child: const ExcludeSemantics(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 2),
                                    child: FractionallySizedBox(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      widthFactor: 0.6,
                                      child: ShimmerBox(height: 22),
                                    ),
                                  ),
                                ),
                              )
                            : Semantics(
                                header: true,
                                container: true,
                                child: HeadlineText(
                                  name.isEmpty ? stageName : name,
                                  style: text.headlineSmall?.copyWith(
                                    color: palette.onShell,
                                  ),
                                ),
                              ),
                      ),
                      WholeWordsText(
                        line,
                        style: text.bodySmall?.copyWith(
                          color: palette.shellMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: RvmSpacing.sm + RvmSpacing.xs),
            Wrap(
              spacing: RvmSpacing.sm,
              runSpacing: RvmSpacing.sm,
              children: [
                StudentPill(
                  icon: paid ? Icons.verified_rounded : Icons.schedule_rounded,
                  label: paid
                      ? tr(context, 'Fee paid', 'फीस जमा')
                      : tr(context, 'Fee balance', 'फीस बाकी'),
                  // Good news is a yellow fill with ink on it; a balance is
                  // danger on its tint, which passes in both themes
                  // (rvm-ds@1).
                  color: paid ? palette.onYellow : palette.danger,
                  background: paid ? palette.yellow : palette.dangerSoft,
                ),
                if (found != null && found.courses.isNotEmpty)
                  StudentPill(
                    label: found.courses.join(' + '),
                    color: palette.onShell,
                    background: palette.shellSurface2,
                  ),
                StudentPill(
                  icon: linked ? Icons.link_rounded : Icons.link_off_rounded,
                  label: linked
                      ? tr(context, 'Admission linked', 'एडमिशन जुड़ा')
                      : tr(
                          context,
                          'Admission not linked',
                          'एडमिशन जुड़ा नहीं',
                        ),
                  color: palette.onShell,
                  background: palette.shellSurface2,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The round avatar (`.avatar`, 48): the dark pill's colours with the
/// name's first letter, or a person when the name is not known. It is a
/// picture only: the name beside it is what is read.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initial = name.isEmpty ? null : name.characters.first.toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.secondary,
          shape: BoxShape.circle,
        ),
        child: initial == null
            ? Icon(
                Icons.person_rounded,
                color: palette.onSecondary,
                size: StudentSizes.iconLg,
              )
            : Text(
                initial,
                // The circle keeps its size, so the letter does too.
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: palette.onSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
      ),
    );
  }
}

/// One read-only detail of "My details": its label and the server's value.
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RvmSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: text.bodySmall?.copyWith(color: palette.fg2),
              ),
            ),
            const SizedBox(width: RvmSpacing.sm),
            Flexible(
              child: WholeWordsText(
                value,
                style: text.titleSmall,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A card of rows (`.card.tight`: 8 above and below, 16 at the sides), a
/// hairline between each two.
class _RowsCard extends StatelessWidget {
  const _RowsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return StudentCard(
      padding: const EdgeInsets.symmetric(
        horizontal: RvmSpacing.md,
        vertical: RvmSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(),
            child,
          ],
        ],
      ),
    );
  }
}

/// A part's rows while they load: grey lines in the card, 56 high each,
/// with a switch-sized block at the end for [toggle] rows; read out as
/// "Loading".
class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton({required this.rows, this.toggle = false});

  final int rows;
  final bool toggle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: ExcludeSemantics(
        child: _RowsCard(
          children: [
            for (var i = 0; i < rows; i++)
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const Expanded(
                      child: FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: 0.5,
                        child: ShimmerBox(height: 16),
                      ),
                    ),
                    if (toggle)
                      const ShimmerBox(
                        width: 52,
                        height: 32,
                        radius: StudentRadii.full,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One consent (`.row`): what it allows (700), the day it was given or
/// withdrawn, and Withdraw while it stands. Withdraw sits beside the words,
/// or under them on a narrow phone or at large text.
class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.record,
    required this.busy,
    required this.onToggle,
  });

  final ConsentRecord record;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final date = record.withdrawnAt ?? record.grantedAt;
    final dateText = date == null
        ? ''
        : MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
    final purpose = record.purpose == 'share_profile'
        ? l10n.consentShareProfileName
        : l10n.consentMarketingName;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(purpose, style: text.titleSmall),
        Text(
          record.granted
              ? l10n.consentGivenOn(dateText)
              : l10n.consentWithdrawnOn(dateText),
          style: text.bodySmall,
        ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: RvmSpacing.sm),
        child: record.granted
            ? HomeEndOrBelow(
                main: words,
                end: TextButton(
                  onPressed: busy ? null : onToggle,
                  child: Text(l10n.consentWithdraw),
                ),
              )
            : words,
      ),
    );
  }
}
