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
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../auth/bloc/auth_bloc.dart';
import '../jobs/campus_web_view.dart';
import '../language/bloc/language_bloc.dart';
import '../theme/theme_controller.dart';

/// Profile (student_app #2, item 13): read-only details, the language, each
/// consent with its date and a withdraw action, the bound phone and sign-out.
/// Only contact preferences are editable later (#4); this build changes the
/// language and the consents.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late Future<(List<ConsentRecord>?, Failure?)> _consents;
  late Future<(Map<String, dynamic>?, Failure?)> _profile = getIt<StudentApi>()
      .tryGetJsonResult('/v1/me/profile')
      .observed();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _consents = getIt<StudentApi>().consentsResult().observed();
  }

  void _reload() {
    setState(() {
      _consents = getIt<StudentApi>().consentsResult().observed();
      _profile = getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/profile')
          .observed();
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
    setState(() {
      _profile = getIt<StudentApi>()
          .tryGetJsonResult('/v1/me/profile')
          .observed();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = context.watch<AuthBloc>().state.account;
    final language = context.watch<LanguageBloc>().state.language;
    final theme = getIt<ThemeController>();
    if (account == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.md,
        RvmSpacing.xl,
      ),
      children: [
        _ProfileHero(
          account: account,
          stageName: _stageName(account, l10n),
          onSignOut: _busy ? null : _signOut,
        ),
        if (theme.open) ...[
          const SizedBox(height: RvmSpacing.lg),
          StudentSectionHeading(
            eyebrow: tr(context, 'Look and feel', 'दिखावट'),
            title: l10n.profileAppearance,
          ),
          const SizedBox(height: RvmSpacing.sm),
          ListenableBuilder(
            listenable: theme,
            builder: (context, _) => _AppearanceRow(
              label: _themeName(theme.choice, l10n),
              note: theme.choice == ThemeChoice.system
                  ? l10n.appearanceSystemNote
                  : null,
              onTap: () => _pickTheme(theme),
            ),
          ),
        ],
        const SizedBox(height: RvmSpacing.lg),
        StudentSectionHeading(
          eyebrow: tr(context, 'Reach you', 'संपर्क'),
          title: l10n.profileContactTitle,
        ),
        const SizedBox(height: 2),
        Text(
          l10n.profileContactNote,
          style: text.bodySmall?.copyWith(color: palette.fg3),
        ),
        const SizedBox(height: RvmSpacing.sm),
        StudentCard(
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.sm,
            vertical: RvmSpacing.xs,
          ),
          child: FutureBuilder<(Map<String, dynamic>?, Failure?)>(
            future: _profile,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SkeletonCard();
              }
              final (data, failure) = snapshot.data ?? (null, null);
              if (failure != null) {
                return StudentErrorState(failure: failure, onRetry: _reload);
              }
              final prefs = asMap(asMap(data)['contact_preferences']);
              bool on(String key) => prefs[key] != false;
              return Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.profileContactWhatsapp),
                    value: on('whatsapp'),
                    onChanged: (value) =>
                        _setContactPreference('whatsapp', value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.profileContactSms),
                    value: on('sms'),
                    onChanged: (value) => _setContactPreference('sms', value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.profileContactPush),
                    value: on('push'),
                    onChanged: (value) => _setContactPreference('push', value),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: RvmSpacing.lg),
        StudentSectionHeading(
          eyebrow: tr(context, 'Preferences', 'पसंद'),
          title: l10n.profileLanguage,
        ),
        const SizedBox(height: RvmSpacing.sm),
        StudentCard(
          child: SegmentedButton<AppLanguage>(
            segments: const [
              ButtonSegment(value: AppLanguage.en, label: Text('English')),
              ButtonSegment(value: AppLanguage.hi, label: Text('हिन्दी')),
            ],
            selected: {language},
            onSelectionChanged: (selection) => _setLanguage(selection.first),
          ),
        ),
        const SizedBox(height: RvmSpacing.lg),
        StudentSectionHeading(
          eyebrow: tr(context, 'Permissions', 'अनुमतियाँ'),
          title: l10n.profileConsents,
        ),
        const SizedBox(height: RvmSpacing.sm),
        StudentCard(
          child: FutureBuilder<(List<ConsentRecord>?, Failure?)>(
            future: _consents,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Column(
                  children: [
                    SkeletonCard(),
                    SizedBox(height: RvmSpacing.sm),
                    SkeletonCard(),
                  ],
                );
              }
              final (data, failure) = snapshot.data ?? (null, null);
              if (failure != null) {
                return StudentErrorState(failure: failure, onRetry: _reload);
              }
              final records = data ?? const <ConsentRecord>[];
              if (records.isEmpty) {
                return Text(
                  l10n.profileNoConsents,
                  style: text.bodyMedium?.copyWith(color: palette.fg2),
                );
              }
              return Column(
                children: [
                  for (final record in records)
                    _ConsentRow(
                      record: record,
                      busy: _busy,
                      onToggle: () => _withdraw(record),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: RvmSpacing.lg),
        OutlinedButton.icon(
          onPressed: _busy ? null : _requestDeletion,
          style: StudentButtonStyles.dangerOutline(context),
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text(l10n.profileDeleteRequest),
        ),
        const SizedBox(height: RvmSpacing.sm),
        Text(
          l10n.profileSignOutNote,
          style: text.bodySmall?.copyWith(color: palette.fg3),
        ),
      ],
    );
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
      _reload();
    }
    setState(() => _busy = false);
  }

  Future<void> _requestDeletion() async {
    final l10n = context.l10n;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.profileDeleteTitle),
        content: TextField(
          controller: reason,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(hintText: l10n.profileDeleteReason),
        ),
        actions: [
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

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.account,
    required this.stageName,
    required this.onSignOut,
  });

  final StudentAccount account;
  final String stageName;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return StudentHero(
      eyebrow: tr(context, 'Profile', 'प्रोफ़ाइल'),
      title: account.phoneMasked,
      subtitle: stageName,
      trailing: CircleAvatar(
        radius: 24,
        backgroundColor: palette.white.withValues(alpha: 0.12),
        child: Icon(Icons.person_rounded, color: palette.white, size: 26),
      ),
      footer: Wrap(
        spacing: RvmSpacing.sm,
        runSpacing: RvmSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StudentPill(
            icon: account.feeFullyPaid
                ? Icons.verified_rounded
                : Icons.schedule_rounded,
            label: account.feeFullyPaid
                ? tr(context, 'Fee paid', 'फीस जमा')
                : tr(context, 'Fee balance', 'फीस बाकी'),
            // Good news is a yellow fill with ink on it; a balance is
            // danger on its tint, which passes in both themes (rvm-ds@1).
            color: account.feeFullyPaid ? palette.onYellow : palette.danger,
            background: account.feeFullyPaid
                ? palette.yellow
                : palette.dangerSoft,
          ),
          StudentPill(
            icon: account.linkState == LinkState.linked
                ? Icons.link_rounded
                : Icons.link_off_rounded,
            label: account.linkState == LinkState.linked
                ? tr(context, 'Admission linked', 'एडमिशन जुड़ा')
                : tr(context, 'Admission not linked', 'एडमिशन जुड़ा नहीं'),
            color: palette.navy,
            background: palette.white,
          ),
          TextButton.icon(
            onPressed: onSignOut,
            style: TextButton.styleFrom(
              foregroundColor: palette.white,
              backgroundColor: palette.white.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(
                horizontal: RvmSpacing.sm + 2,
                vertical: RvmSpacing.xs,
              ),
            ),
            icon: const Icon(Icons.logout_rounded, size: 16),
            label: Text(l10n.profileSignOut),
          ),
        ],
      ),
    );
  }
}

class _AppearanceRow extends StatelessWidget {
  const _AppearanceRow({
    required this.label,
    required this.note,
    required this.onTap,
  });

  final String label;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: context.palette.surface,
      borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: RvmSpacing.md,
            vertical: RvmSpacing.sm + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(RvmRadii.sm + 2),
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            children: [
              Icon(Icons.contrast_rounded, color: context.palette.fg2),
              const SizedBox(width: RvmSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.bodyMedium),
                    if (note != null)
                      Text(
                        note!,
                        style: text.bodySmall?.copyWith(
                          color: context.palette.fg3,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.palette.fg3),
            ],
          ),
        ),
      ),
    );
  }
}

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
    return Container(
      margin: const EdgeInsets.only(bottom: RvmSpacing.sm),
      padding: const EdgeInsets.all(RvmSpacing.md),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(RvmRadii.md),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(purpose, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  record.granted
                      ? l10n.consentGivenOn(dateText)
                      : l10n.consentWithdrawnOn(dateText),
                  style: text.bodySmall?.copyWith(color: context.palette.fg2),
                ),
              ],
            ),
          ),
          if (record.granted)
            TextButton(
              onPressed: busy ? null : onToggle,
              child: Text(l10n.consentWithdraw),
            ),
        ],
      ),
    );
  }
}
