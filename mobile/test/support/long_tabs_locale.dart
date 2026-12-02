import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';

import '../goldens/pseudo_locale.dart';

/// The long-text locale (test/goldens/pseudo_locale.dart) with the shell
/// tabs' own words lengthened too: Jobs, Campus, More and Profile. The
/// words a tab writes beside itself with `tr` stay Hindi (the locale is a
/// Hindi one).
class LongTabsLocalizations extends PseudoLongLocalizations {
  static String _l(String text) => PseudoLongLocalizations.lengthen(text);

  @override
  String get tabJobs => _l(super.tabJobs);
  @override
  String get tabMore => _l(super.tabMore);
  @override
  String get jobsOpenTitle => _l(super.jobsOpenTitle);
  @override
  String get jobsOpenBody => _l(super.jobsOpenBody);
  @override
  String get jobsOpenButton => _l(super.jobsOpenButton);
  @override
  String get jobsClosedTitle => _l(super.jobsClosedTitle);
  @override
  String get jobsClosedNext => _l(super.jobsClosedNext);
  @override
  String get jobsCheckAgain => _l(super.jobsCheckAgain);
  @override
  String get jobsReasonFeePending => _l(super.jobsReasonFeePending);
  @override
  String get jobsReasonConsentMissing => _l(super.jobsReasonConsentMissing);
  @override
  String get jobsNextFeePending => _l(super.jobsNextFeePending);
  @override
  String get jobsWebError => _l(super.jobsWebError);
  @override
  String get profileLanguage => _l(super.profileLanguage);
  @override
  String get profileAppearance => _l(super.profileAppearance);
  @override
  String get appearanceSystem => _l(super.appearanceSystem);
  @override
  String get appearanceSystemNote => _l(super.appearanceSystemNote);
  @override
  String get profileContactTitle => _l(super.profileContactTitle);
  @override
  String get profileContactNote => _l(super.profileContactNote);
  @override
  String get profileContactWhatsapp => _l(super.profileContactWhatsapp);
  @override
  String get profileContactSms => _l(super.profileContactSms);
  @override
  String get profileContactPush => _l(super.profileContactPush);
  @override
  String get profileConsents => _l(super.profileConsents);
  @override
  String get consentShareProfileName => _l(super.consentShareProfileName);
  @override
  String get consentMarketingName => _l(super.consentMarketingName);
  @override
  String get consentWithdraw => _l(super.consentWithdraw);
  @override
  String consentGivenOn(String date) => _l(super.consentGivenOn(date));
  @override
  String get profileSignOut => _l(super.profileSignOut);
  @override
  String get profileSignOutNote => _l(super.profileSignOutNote);
  @override
  String get profileDeleteRequest => _l(super.profileDeleteRequest);
  @override
  String get homeStageRegistered => _l(super.homeStageRegistered);
}

class _LongTabsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _LongTabsDelegate();

  @override
  bool isSupported(Locale locale) => locale == pseudoLocale;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(LongTabsLocalizations());

  @override
  bool shouldReload(_LongTabsDelegate old) => false;
}

/// [child] in the long-text locale, the Hindi theme ([theme] replaces it,
/// for example the dark one).
Widget longLocalized(Widget child, {ThemeData? theme}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: theme ?? StudentTheme.light(devanagari: true),
  locale: pseudoLocale,
  supportedLocales: [...AppLocalizations.supportedLocales, pseudoLocale],
  localizationsDelegates: const [
    _LongTabsDelegate(),
    ...AppLocalizations.localizationsDelegates,
  ],
  home: child,
);
