import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../l10n/tr.dart';
import '../../router/app_router.dart';
import '../../theme/student_theme.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import '../auth/bloc/auth_bloc.dart';

/// The six-digit code (student_app #2, item 1). The server sets the wait
/// before a resend and the wait after too many tries; this screen shows the
/// wait and sends nothing early.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, where the
/// code went as the heading, the SMS fallback and what to do as lines, the
/// code as a field with its label above, Sign in as the screen's one fade,
/// "Send again" as the text button with its countdown, and "Ask your
/// centre" as the outline pill when the account is on another phone.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) =>
          p.status != AuthStatus.signedIn && c.status == AuthStatus.signedIn,
      listener: (context, state) {
        // The router sends an onboarded student Home and a new one to
        // Consent; nothing is pushed here.
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final challenge = state.challenge;
          if (challenge == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) context.go(Routes.signIn);
            });
            return const SizedBox.shrink();
          }
          final verifying = state.phase == AuthPhase.verifying;
          final wait = _secondsUntil(challenge.resendAvailableAt);
          final fallbackWait = _secondsUntil(challenge.smsFallbackAt);
          final deviceChange =
              state.failure?.code == 'DEVICE_CHANGE_NEEDS_CENTRE';
          final phone = maskPhone(state.phone ?? '');
          return Scaffold(
            // "Forgot password?" (contract 0.46.0) names what the code is
            // for; a new password is chosen once it signs the student in.
            appBar: AppBar(
              title: Text(
                state.passwordReset ? l10n.signInResetTitle : l10n.otpTitle,
              ),
            ),
            body: StudentPageBody(
              children: [
                StudentHeading(
                  // Scheduler_Backend #570: in pilot the reply is the same
                  // whether or not a code was sent, so say only what is true.
                  challenge.pilot
                      ? l10n.otpSentPilot(phone)
                      : challenge.byWhatsApp
                      ? l10n.otpSentWhatsApp(phone)
                      : l10n.otpSentSms(phone),
                ),
                // Scheduler_Backend #203: the server sends the same code by
                // SMS if WhatsApp has not delivered it by this time.
                if (challenge.byWhatsApp &&
                    !challenge.pilot &&
                    challenge.smsFallbackAt != null)
                  StudentParagraph(
                    fallbackWait > 0
                        ? l10n.otpSmsFallbackIn(_clock(fallbackWait))
                        : l10n.otpSmsFallbackSent,
                  ),
                StudentParagraph(
                  tr(
                    context,
                    'Enter the six-digit code to continue.',
                    'जारी रखने के लिए छह अंकों का कोड डालें।',
                  ),
                ),
                StudentField(
                  label: l10n.otpCodeLabel,
                  child: OtpCodeField(
                    controller: _code,
                    onChanged: (value) {
                      if (value.length == 6 && !verifying) {
                        context.read<AuthBloc>().add(AuthOtpSubmitted(value));
                      }
                    },
                  ),
                ),
                if (state.failure != null)
                  Semantics(
                    liveRegion: true,
                    child: WholeWordsText(
                      deviceChange
                          ? l10n.otpDeviceChange
                          : failureLine(state.failure!, l10n),
                      style: text.bodyMedium?.copyWith(color: palette.danger),
                    ),
                  ),
                StudentStack(
                  children: [
                    // The screen's one main action; a spinner while the
                    // code is checked.
                    StudentFadeButton(
                      onPressed: () {
                        if (_code.text.length == 6) {
                          context.read<AuthBloc>().add(
                            AuthOtpSubmitted(_code.text),
                          );
                        }
                      },
                      busy: verifying,
                      child: Text(l10n.otpVerify),
                    ),
                    // The server's wait before a resend, counted down here
                    // each second; nothing is sent early.
                    Center(
                      child: TextButton(
                        onPressed: (wait > 0 || state.resending)
                            ? null
                            : () => context.read<AuthBloc>().add(
                                const AuthOtpResent(),
                              ),
                        child: Text(
                          wait > 0
                              ? l10n.otpResendIn(_clock(wait))
                              : state.resending
                              ? l10n.otpResending
                              : l10n.otpResend,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    if (deviceChange)
                      OutlinedButton(
                        onPressed: () => context.go(Routes.alreadyPaid),
                        child: Text(
                          l10n.otpAskCentre,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static int _secondsUntil(DateTime? at) {
    if (at == null) return 0;
    final seconds = at.difference(DateTime.now()).inSeconds;
    return seconds > 0 ? seconds : 0;
  }

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The code's box (rvm-ds@1 `.input`, 56 high): six digits only, centred,
/// in JetBrains Mono (the design system's face for numbers that must line
/// up) at 20/24 with room between the digits. At large text the digits grow
/// until all six still fit the box on one line, and stop there.
@visibleForTesting
class OtpCodeField extends StatelessWidget {
  const OtpCodeField({super.key, required this.controller, this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  /// The code's size and line: 24 + 16 above and below is the box's 56.
  static const fontSize = 20.0;
  static const lineHeight = 24.0;

  /// The space after each digit, in logical pixels.
  static const digitSpacing = 6.0;

  @override
  Widget build(BuildContext context) {
    final style = StudentType.data(
      size: fontSize,
      palette: context.palette,
    ).copyWith(height: lineHeight / fontSize, letterSpacing: digitSpacing);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The digits' room: the box less its sides (the theme's padding,
        // and the 4 Material keeps inside a filled, outlined field) and
        // the caret's room after the text (its 2 and a 1 gap).
        final sides =
            Theme.of(context).inputDecorationTheme.contentPadding
                ?.resolve(Directionality.of(context))
                .horizontal ??
            0;
        final room = constraints.maxWidth - sides - 2 * 4 - 3;
        final scaler = wholeWordsScaler(
          context,
          texts: const ['000000'],
          style: style,
          width: room,
        );
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: style,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(counterText: ''),
            onChanged: onChanged,
          ),
        );
      },
    );
  }
}

/// `••••••1234`, the last four digits only.
String maskPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length <= 4) return digits;
  return '${'•' * (digits.length - 4)}${digits.substring(digits.length - 4)}';
}
