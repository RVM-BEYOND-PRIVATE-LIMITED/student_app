import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../l10n/tr.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/fade_button.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_form.dart';
import '../../widgets/student_page.dart';
import '../auth/bloc/auth_bloc.dart';

/// Phone sign-in (student_app #2, item 1): the student's own number, one
/// code, no password, no email and no parent step.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, the heading
/// "Your mobile number" and its line, the number as a field with its label
/// above, Send code as the screen's one fade, and the privacy line.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) =>
          p.phase != AuthPhase.codeSent && c.phase == AuthPhase.codeSent,
      listener: (context, state) {
        if (state.challenge != null) context.go(Routes.otp);
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final sending = state.phase == AuthPhase.sendingCode;
          return Scaffold(
            appBar: AppBar(title: Text(l10n.signInTitle)),
            body: Form(
              key: _formKey,
              child: StudentPageBody(
                children: [
                  StudentHeading(l10n.signInPhoneTitle),
                  StudentParagraph(l10n.signInOwnNumber),
                  StudentField(
                    label: l10n.signInPhoneLabel,
                    child: TextFormField(
                      controller: _phone,
                      autofocus: true,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      maxLength: 16,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
                      ],
                      decoration: const InputDecoration(
                        prefixText: '+91 ',
                        counterText: '',
                        // The whole refusal at large text: the first digits
                        // it allows end it (7 lines in the long-text locale
                        // at three times text on a 320 phone).
                        errorMaxLines: 8,
                      ),
                      validator: (value) => normalizePhone(value ?? '') == null
                          ? l10n.signInPhoneInvalid
                          : null,
                      onFieldSubmitted: (_) => _submit(context),
                    ),
                  ),
                  if (state.failure != null)
                    Semantics(
                      liveRegion: true,
                      child: WholeWordsText(
                        failureLine(state.failure!, l10n),
                        style: text.bodyMedium?.copyWith(color: palette.danger),
                      ),
                    ),
                  // The screen's one main action. While the code is sent it
                  // keeps the fade and shows a spinner; the label stays for
                  // the screen reader.
                  StudentFadeButton(
                    onPressed: () => _submit(context),
                    busy: sending,
                    child: Text(l10n.signInSendCode),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: palette.fg2,
                        ),
                      ),
                      const SizedBox(width: RvmSpacing.sm),
                      Expanded(
                        child: WholeWordsText(
                          tr(
                            context,
                            'We use this number only for your RVM student account.',
                            'हम इस नंबर का उपयोग केवल आपके RVM स्टूडेंट खाते के लिए करते हैं।',
                          ),
                          style: text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _submit(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = normalizePhone(_phone.text);
    if (phone == null) return;
    context.read<AuthBloc>().add(AuthOtpRequested(phone));
  }
}

/// The contract's phone rule: spaces, dashes and a leading +91 or 0 are
/// removed; what is left must be 10 digits starting with 6 to 9.
String? normalizePhone(String raw) {
  var value = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (value.startsWith('+91')) value = value.substring(3);
  if (value.startsWith('0') && value.length == 11) value = value.substring(1);
  if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(value)) return null;
  return value;
}
