import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/bloc/auth_bloc.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/set_password_screen.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/session_error_screen.dart';
import '../features/dev_menu/capture_guard_screen.dart';
import '../features/dev_menu/crash_log_screen.dart';
import '../features/dev_menu/dev_menu_screen.dart';
import '../features/dev_menu/states_gallery_screen.dart';
import '../features/home/home_shell.dart';
import '../features/jobs/campus_web_view.dart';
import '../features/jobs/jobs_tab.dart';
import '../features/language/bloc/language_bloc.dart';
import '../features/language/language_screen.dart';
import '../features/linking/already_paid_screen.dart';
import '../features/onboarding/consent_screen.dart';
import '../features/join/batch_choice_screen.dart';
import '../features/join/join_screen.dart';
import '../features/modules/core_modules_screens.dart';
import '../features/modules/coins_screen.dart';
import '../features/modules/other_modules_screens.dart';
import '../features/modules/pack_screens.dart';
import '../features/security/device_refused_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/startup/bloc/startup_bloc.dart';
import '../features/update_required/update_required_screen.dart';
import '../features/visitor/free_lessons_screen.dart';
import '../features/welcome/welcome_screen.dart';

abstract final class Routes {
  static const splash = '/';
  static const updateRequired = '/update-required';
  static const language = '/language';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const otp = '/sign-in/code';
  static const setPassword = '/set-password';
  static const consent = '/consent';
  static const home = '/home';
  static const alreadyPaid = '/already-paid';
  static const joinHolding = '/join';
  static const chooseBatch = '/choose-batch';
  static const fees = '/fees';
  static const attendance = '/attendance';
  static const timetable = '/timetable';
  static const announcements = '/announcements';
  static const notifications = '/notifications';
  static const complaints = '/complaints';
  static const community = '/community';
  static const communityPost = '/community/posts/:id';
  static const communityShared = '/community/shared/:token';
  static const visitor = '/visitor';
  static const freeLessons = '/free-lessons';
  static const placement = '/placement';
  static const learning = '/learning';
  static const jobs = '/jobs';
  static const courses = '/courses';
  static const testMarks = '/test-marks';
  static const interviewPrep = '/interview-prep';
  static const referral = '/referral';
  static const coins = '/coins';
  static const dailyQuiz = '/quiz-of-the-day';
  static const mockQuiz = '/mock-quiz';
  static const deviceRefused = '/device-refused';
  static const campus = '/jobs/campus';
  static const sessionError = '/session-error';
  static const devMenu = '/dev';
  static const devStates = '/dev/states';
  static const devCrashLog = '/dev/crash-log';
  static const devCaptureGuard = '/dev/capture-guard';
}

/// The one auth fact the router needs, so it stays testable without a bloc.
class AuthRedirect {
  const AuthRedirect({
    this.checking = false,
    this.signedIn = false,
    this.onboardingComplete = true,
    this.failed = false,
    this.needsPassword = false,
  });

  final bool checking;
  final bool signedIn;
  final bool onboardingComplete;
  final bool failed;

  /// The student must create or reset the password first (contract 0.46.0).
  final bool needsPassword;

  const AuthRedirect.signedOut()
    : checking = false,
      signedIn = false,
      onboardingComplete = true,
      failed = false,
      needsPassword = false;
}

/// Where the app must be, given the launch state (student_app #1) and the
/// sign-in state (student_app #2):
///
/// * while the session is restored and the version checked: the splash;
/// * a build that is too old: the Update-required screen, and nowhere else;
/// * no language chosen yet: the language screen;
/// * no session: Welcome, where sign-in starts;
/// * a session whose account could not be read: the session-error screen;
/// * signed in and the password must be created (the first sign-in with a
///   code) or reset ("Forgot password?"): the password screen, before
///   anything else (contract 0.46.0);
/// * signed in without the age tick or the required consent: Consent;
/// * signed in and onboarded: the tabbed Home shell.
///
/// Null keeps the requested [location].
String? redirectFor({
  required String location,
  required StartupState startup,
  required LanguageState language,
  required bool isDev,
  AuthRedirect auth = const AuthRedirect.signedOut(),
}) {
  switch (startup.status) {
    case StartupStatus.checking:
      return location == Routes.splash ? null : Routes.splash;
    case StartupStatus.updateRequired:
      return location == Routes.updateRequired ? null : Routes.updateRequired;
    case StartupStatus.ready:
      if (!language.hasChosen) {
        return location == Routes.language ? null : Routes.language;
      }
      if (auth.failed) {
        return location == Routes.sessionError ? null : Routes.sessionError;
      }
      if (auth.checking) {
        return location == Routes.splash || _mayWait(location)
            ? null
            : Routes.splash;
      }
      if (!auth.signedIn) {
        final devOk = isDev && location.startsWith(Routes.devMenu);
        return _signedOutMaySee(location) || devOk ? null : Routes.welcome;
      }
      if (auth.needsPassword) {
        return location == Routes.setPassword ? null : Routes.setPassword;
      }
      if (!auth.onboardingComplete) {
        return location == Routes.consent ? null : Routes.consent;
      }
      if (_signedOutOnly(location)) return Routes.home;
      if (location.startsWith(Routes.devMenu) && !isDev) return Routes.home;
      return null;
  }
}

/// Screens a signed-out student may see while the session is restored.
bool _mayWait(String location) =>
    location == Routes.welcome ||
    location == Routes.signIn ||
    location == Routes.otp ||
    location == Routes.language;

/// Screens a signed-out student may open.
bool _signedOutMaySee(String location) =>
    location == Routes.welcome ||
    location == Routes.signIn ||
    location == Routes.otp ||
    location == Routes.language;

/// Screens that belong before sign-in; a signed-in student is sent Home.
bool _signedOutOnly(String location) =>
    location == Routes.splash ||
    location == Routes.welcome ||
    location == Routes.signIn ||
    location == Routes.otp ||
    location == Routes.consent ||
    location == Routes.setPassword;

GoRouter createRouter({
  required StartupBloc startup,
  required LanguageBloc language,
  required AuthBloc auth,
  required bool isDev,
}) {
  return GoRouter(
    initialLocation: Routes.splash,
    redirect: (BuildContext context, GoRouterState state) {
      final authState = auth.state;
      return redirectFor(
        location: state.matchedLocation,
        startup: startup.state,
        language: language.state,
        isDev: isDev,
        auth: AuthRedirect(
          checking: authState.status == AuthStatus.checking,
          signedIn: authState.signedIn,
          onboardingComplete: authState.account?.onboardingComplete ?? false,
          failed: authState.status == AuthStatus.failure,
          needsPassword: authState.needsPassword,
        ),
      );
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.updateRequired,
        builder: (context, state) => const UpdateRequiredScreen(),
      ),
      GoRoute(
        path: Routes.language,
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(path: Routes.otp, builder: (context, state) => const OtpScreen()),
      GoRoute(
        path: Routes.setPassword,
        builder: (context, state) => const SetPasswordScreen(),
      ),
      GoRoute(
        path: Routes.consent,
        builder: (context, state) => const ConsentScreen(),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeShell(),
      ),
      GoRoute(
        path: Routes.alreadyPaid,
        builder: (context, state) => const AlreadyPaidScreen(),
      ),
      GoRoute(
        path: Routes.chooseBatch,
        builder: (context, state) => const BatchChoiceScreen(),
      ),
      GoRoute(
        path: Routes.joinHolding,
        builder: (context, state) => const JoinScreen(),
      ),
      GoRoute(
        path: Routes.fees,
        builder: (context, state) => const FeesScreen(),
      ),
      GoRoute(
        path: Routes.attendance,
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: Routes.timetable,
        builder: (context, state) => const TimetableScreen(),
      ),
      GoRoute(
        path: Routes.announcements,
        builder: (context, state) => const AnnouncementsScreen(),
      ),
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: Routes.complaints,
        builder: (context, state) => const ComplaintsScreen(),
      ),
      GoRoute(
        path: Routes.communityPost,
        builder: (context, state) => CommunityPostLinkScreen(
          postId: state.pathParameters['id'],
          token: state.uri.queryParameters['share'],
        ),
      ),
      GoRoute(
        path: Routes.communityShared,
        builder: (context, state) => CommunityPostLinkScreen(
          token: state.pathParameters['token'],
        ),
      ),
      GoRoute(
        path: Routes.community,
        builder: (context, state) => const CommunityScreen(),
      ),
      GoRoute(
        path: Routes.visitor,
        builder: (context, state) => const VisitorScreen(),
      ),
      GoRoute(
        path: Routes.freeLessons,
        builder: (context, state) => const FreeLessonsScreen(),
      ),
      GoRoute(
        path: Routes.placement,
        builder: (context, state) =>
            PlacementScreen(openProof: state.extra == true),
      ),
      GoRoute(
        path: Routes.learning,
        builder: (context, state) => const LearningScreen(),
      ),
      GoRoute(
        path: Routes.jobs,
        builder: (context, state) => const JobsScreen(),
      ),
      GoRoute(
        path: Routes.courses,
        builder: (context, state) => const CoursesScreen(),
      ),
      GoRoute(
        path: Routes.testMarks,
        builder: (context, state) => const TestMarksScreen(),
      ),
      GoRoute(
        path: Routes.interviewPrep,
        builder: (context, state) => const InterviewPrepScreen(),
      ),
      GoRoute(
        path: Routes.referral,
        builder: (context, state) => const ReferralScreen(),
      ),
      GoRoute(
        path: Routes.coins,
        builder: (context, state) => const CoinsScreen(),
      ),
      GoRoute(
        path: Routes.dailyQuiz,
        builder: (context, state) => const DailyQuizLauncherScreen(),
      ),
      GoRoute(
        path: Routes.mockQuiz,
        builder: (context, state) => MockQuizLauncherScreen(
          role: state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null,
        ),
      ),
      GoRoute(
        path: Routes.deviceRefused,
        builder: (context, state) => DeviceRefusedScreen(
          reason: state.extra is String ? state.extra as String : null,
        ),
      ),
      GoRoute(
        path: Routes.campus,
        builder: (context, state) {
          final url = state.extra;
          return CampusWebView(url: url is Uri ? url : Uri.tryParse('$url'));
        },
      ),
      GoRoute(
        path: Routes.sessionError,
        builder: (context, state) => const SessionErrorScreen(),
      ),
      GoRoute(
        path: Routes.devMenu,
        builder: (context, state) => const DevMenuScreen(),
        routes: [
          GoRoute(
            path: 'states',
            builder: (context, state) => const StatesGalleryScreen(),
          ),
          GoRoute(
            path: 'crash-log',
            builder: (context, state) => const CrashLogScreen(),
          ),
          GoRoute(
            path: 'capture-guard',
            builder: (context, state) => const CaptureGuardScreen(),
          ),
        ],
      ),
    ],
  );
}
