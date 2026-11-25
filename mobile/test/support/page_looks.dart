import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rvm_student/l10n/l10n.dart';
import 'package:rvm_student/theme/student_theme.dart';

import '../goldens/pseudo_locale.dart';
import 'screen.dart';

/// The looks every screen of the sign-in flow and of joining is checked in
/// after its rvm-ds@1 template pass (student_app #102): a common phone in
/// English; the smallest phone (320 x 568) at three times text in English,
/// in Hindi, in the long-text locale and in Dark; the same phone with the
/// keyboard open; and a tablet.
enum PageLook {
  phone('English on a 360 x 640 phone', Size(360, 640), 1),
  englishLarge('English at 3x on 320 x 568', Size(320, 568), 3),
  hindiLarge('Hindi at 3x on 320 x 568', Size(320, 568), 3),
  longLarge('the long-text locale at 3x on 320 x 568', Size(320, 568), 3),
  darkLarge('Dark at 3x on 320 x 568', Size(320, 568), 3),
  keyboard('English with the keyboard open on 320 x 568', Size(320, 568), 1),
  tablet('Hindi on a 1024 x 768 tablet', Size(1024, 768), 1);

  const PageLook(this.label, this.size, this.textScale);

  final String label;
  final Size size;
  final double textScale;

  /// The height the open keyboard takes in [keyboard].
  static const keyboardHeight = 260.0;

  Locale get locale => switch (this) {
    phone || englishLarge || darkLarge || keyboard => english,
    hindiLarge || tablet => hindi,
    longLarge => pseudoLocale,
  };

  bool get devanagari => locale.languageCode == 'hi';

  ThemeData get theme => this == darkLarge
      ? StudentTheme.dark(devanagari: devanagari)
      : StudentTheme.light(devanagari: devanagari);
}

/// Sets the phone up for [look]: its size, its text size and, for
/// [PageLook.keyboard], the open keyboard. Each is put back after the test.
void useLook(WidgetTester tester, PageLook look) {
  useSurface(tester, look.size);
  tester.platformDispatcher.textScaleFactorTestValue = look.textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (look == PageLook.keyboard) {
    tester.view.viewInsets = const FakeViewPadding(
      bottom: PageLook.keyboardHeight,
    );
    addTearDown(tester.view.resetViewInsets);
  }
}

/// [screen] in an app set up for [look]: its theme, its locale and, for the
/// long-text locale, the lengthened words of these screens. The screen is
/// the router's first page, so `context.go` and `context.canPop` work;
/// [routes] adds the pages it may go to.
Widget lookApp(
  WidgetTester tester,
  PageLook look,
  Widget screen, {
  List<String> routes = const [],
}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => screen),
      for (final path in routes)
        GoRoute(
          path: path,
          builder: (context, state) => Scaffold(body: Text(path)),
        ),
    ],
  );
  addTearDown(router.dispose);
  return MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: look.theme,
    locale: look.locale,
    supportedLocales: [...AppLocalizations.supportedLocales, pseudoLocale],
    localizationsDelegates: const [
      _LongPagesDelegate(),
      ...AppLocalizations.localizationsDelegates,
    ],
    routerConfig: router,
  );
}

/// What every look must hold, at the top of the screen and again scrolled
/// to its end: nothing overflowed, no word split across two lines, no text
/// cut short at its line limit (but the app bar's title, and the texts in
/// [previews]: a list's preview of a text shown whole one tap away), and
/// every button inside the screen's width and at least 48 high.
Future<void> expectPageFits(
  WidgetTester tester,
  PageLook look, {
  Set<String> previews = const {},
}) async {
  void check(String where) {
    final reason = '${look.label}, $where';
    expect(tester.takeException(), isNull, reason: reason);
    expect(wordsSplitOnScreen(tester), isEmpty, reason: reason);
    expect(
      textsCutOnScreen(tester).where((text) => !previews.contains(text)),
      isEmpty,
      reason: reason,
    );
    _expectButtonsFit(tester, look, reason);
  }

  check('top');
  final scrollables = find.byType(Scrollable);
  if (scrollables.evaluate().isEmpty) return;
  final position = tester.state<ScrollableState>(scrollables.first).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
  check('end');
}

/// What every look must hold for the bottom sheet on screen, at its top
/// and again scrolled to its end: nothing overflowed, no word in the sheet
/// split across two lines, no text cut short at its line limit (but the
/// texts in [previews], on the page under the sheet), and every button in
/// the sheet inside the screen's width and at least 48 high.
Future<void> expectSheetFits(
  WidgetTester tester,
  PageLook look, {
  Set<String> previews = const {},
}) async {
  final sheet = find.byType(BottomSheet);
  expect(sheet, findsOneWidget, reason: '${look.label}: the sheet is open');
  void check(String where) {
    final reason = '${look.label}, the sheet, $where';
    expect(tester.takeException(), isNull, reason: reason);
    expect(wordsSplitOnScreen(tester, within: sheet), isEmpty, reason: reason);
    expect(
      textsCutOnScreen(tester).where((text) => !previews.contains(text)),
      isEmpty,
      reason: reason,
    );
    _expectButtonsFit(tester, look, reason, within: sheet);
  }

  check('top');
  final scrollables = find.descendant(
    of: sheet,
    matching: find.byType(Scrollable),
  );
  if (scrollables.evaluate().isEmpty) return;
  final position = tester.state<ScrollableState>(scrollables.first).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
  check('end');
}

/// Every button on screen (or under [within]) inside the screen's width
/// and at least 48 high.
void _expectButtonsFit(
  WidgetTester tester,
  PageLook look,
  String reason, {
  Finder? within,
}) {
  final buttons = find.byWidgetPredicate(
    (widget) => widget is ButtonStyleButton,
  );
  for (final element
      in (within == null
              ? buttons
              : find.descendant(of: within, matching: buttons))
          .evaluate()) {
    final box = element.renderObject! as RenderBox;
    if (!box.hasSize || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    expect(rect.left, greaterThanOrEqualTo(0), reason: reason);
    expect(rect.right, lessThanOrEqualTo(look.size.width), reason: reason);
    expect(rect.height, greaterThanOrEqualTo(48), reason: reason);
  }
}

/// The long-text locale (test/goldens/pseudo_locale.dart) with the words of
/// the sign-in flow and of joining lengthened too. The words a screen
/// writes beside itself with `tr` stay Hindi (the locale is a Hindi one).
class LongPagesLocalizations extends PseudoLongLocalizations {
  static String _l(String text) => PseudoLongLocalizations.lengthen(text);

  @override
  String get appTitle => _l(super.appTitle);
  @override
  String get splashLoading => _l(super.splashLoading);
  @override
  String get profileLanguage => _l(super.profileLanguage);
  @override
  String get languageTitle => _l(super.languageTitle);
  @override
  String get languageSubtitle => _l(super.languageSubtitle);
  @override
  String get languageContinue => _l(super.languageContinue);
  @override
  String get languageSelected => _l(super.languageSelected);
  @override
  String get signInTitle => _l(super.signInTitle);
  @override
  String get signInPhoneTitle => _l(super.signInPhoneTitle);
  @override
  String get signInOwnNumber => _l(super.signInOwnNumber);
  @override
  String get signInPhoneLabel => _l(super.signInPhoneLabel);
  @override
  String get signInPhoneInvalid => _l(super.signInPhoneInvalid);
  @override
  String get signInSendCode => _l(super.signInSendCode);
  @override
  String get otpTitle => _l(super.otpTitle);
  @override
  String otpSentPilot(String phone) => _l(super.otpSentPilot(phone));
  @override
  String otpSentWhatsApp(String phone) => _l(super.otpSentWhatsApp(phone));
  @override
  String otpSentSms(String phone) => _l(super.otpSentSms(phone));
  @override
  String otpSmsFallbackIn(String time) => _l(super.otpSmsFallbackIn(time));
  @override
  String get otpSmsFallbackSent => _l(super.otpSmsFallbackSent);
  @override
  String get otpCodeLabel => _l(super.otpCodeLabel);
  @override
  String get otpVerify => _l(super.otpVerify);
  @override
  String get otpResend => _l(super.otpResend);
  @override
  String get otpResending => _l(super.otpResending);
  @override
  String otpResendIn(String time) => _l(super.otpResendIn(time));
  @override
  String get otpDeviceChange => _l(super.otpDeviceChange);
  @override
  String get otpAskCentre => _l(super.otpAskCentre);
  @override
  String get consentTitle => _l(super.consentTitle);
  @override
  String get consentIntro => _l(super.consentIntro);
  @override
  String get consentAgeTitle => _l(super.consentAgeTitle);
  @override
  String get consentAgeBody => _l(super.consentAgeBody);
  @override
  String get consentRequired => _l(super.consentRequired);
  @override
  String get consentOptional => _l(super.consentOptional);
  @override
  String get consentContinue => _l(super.consentContinue);
  @override
  String get updateRequiredTitle => _l(super.updateRequiredTitle);
  @override
  String updateRequiredBody(String installed, String minimum) =>
      _l(super.updateRequiredBody(installed, minimum));
  @override
  String get updateRequiredHowTitle => _l(super.updateRequiredHowTitle);
  @override
  String get updateRequiredHowBody => _l(super.updateRequiredHowBody);
  @override
  String get updateRequiredCheckAgain => _l(super.updateRequiredCheckAgain);
  @override
  String get doorJoinTitle => _l(super.doorJoinTitle);
  @override
  String get joinHoldingTitle => _l(super.joinHoldingTitle);
  @override
  String get joinHoldingBody => _l(super.joinHoldingBody);
  @override
  String get alreadyPaidTitle => _l(super.alreadyPaidTitle);
  @override
  String get alreadyPaidFound => _l(super.alreadyPaidFound);
  @override
  String get alreadyPaidTotal => _l(super.alreadyPaidTotal);
  @override
  String get alreadyPaidPaid => _l(super.alreadyPaidPaid);
  @override
  String get alreadyPaidDue => _l(super.alreadyPaidDue);
  @override
  String get alreadyPaidLegacy => _l(super.alreadyPaidLegacy);
  @override
  String get alreadyPaidPlan => _l(super.alreadyPaidPlan);
  @override
  String get alreadyPaidNotFound => _l(super.alreadyPaidNotFound);
  @override
  String get alreadyPaidNotFoundBody => _l(super.alreadyPaidNotFoundBody);
  @override
  String get alreadyPaidBranch => _l(super.alreadyPaidBranch);
  @override
  String get alreadyPaidName => _l(super.alreadyPaidName);
  @override
  String get alreadyPaidAdmissionNumber => _l(super.alreadyPaidAdmissionNumber);
  @override
  String get alreadyPaidCall => _l(super.alreadyPaidCall);
  @override
  String get alreadyPaidRequest => _l(super.alreadyPaidRequest);
  @override
  String get alreadyPaidRequested => _l(super.alreadyPaidRequested);
  @override
  String get jobsCheckAgain => _l(super.jobsCheckAgain);
}

class _LongPagesDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _LongPagesDelegate();

  @override
  bool isSupported(Locale locale) => locale == pseudoLocale;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(LongPagesLocalizations());

  @override
  bool shouldReload(_LongPagesDelegate old) => false;
}
