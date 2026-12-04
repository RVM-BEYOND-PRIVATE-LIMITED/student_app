import 'package:core_network/core_network.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../injection.dart';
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
import 'sign_in_options.dart';

/// Phone sign-in (student_app #2, item 1): the student's own number, one
/// code, no email and no parent step.
///
/// The rvm-ds@1 template look (#102): under the dark app bar, the heading
/// "Your mobile number" and its line, the number as a field with its label
/// above, Send code as the screen's one fade, and the privacy line.
///
/// Contract 0.46.0: when the server offers password sign-in
/// (`Config.password_sign_in`), the screen opens on the password form (the
/// mobile number or the username, and the password), with "Forgot
/// password?" (the code, then a new password) and "Sign in with an SMS
/// code". When it does not, the screen is the code sign-in above and
/// nothing else.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.options});

  /// Whether the server offers password sign-in. The app's own comes from
  /// the launch ([SignInOptions] in `injection.dart`); tests pass one.
  final SignInOptions? options;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

enum _Mode { loading, password, code }

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();

  /// The password form is offered (the server's switch is open).
  bool _passwordOffered = false;
  _Mode _mode = _Mode.code;

  /// The code form was opened by "Forgot password?".
  bool _forgot = false;

  /// The code form was opened because this phone is new for the account
  /// (`NEEDS_SMS_CODE`): it says why.
  bool _newPhone = false;
  bool _showPassword = false;

  /// A refusal that belongs to the form the student left; it is not shown
  /// on the other one.
  Failure? _dismissed;

  @override
  void initState() {
    super.initState();
    final options =
        widget.options ??
        (getIt.isRegistered<SignInOptions>() ? getIt<SignInOptions>() : null);
    if (options == null) return;
    final known = options.passwordSignIn;
    if (known != null) {
      _passwordOffered = known;
      _mode = known ? _Mode.password : _Mode.code;
      return;
    }
    if (!options.canRead) return;
    _mode = _Mode.loading;
    options.load().then((offered) {
      if (!mounted) return;
      setState(() {
        _passwordOffered = offered;
        _mode = offered ? _Mode.password : _Mode.code;
      });
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) =>
          p.phase != AuthPhase.codeSent && c.phase == AuthPhase.codeSent,
      listener: (context, state) {
        if (state.challenge != null) context.go(Routes.otp);
      },
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (p, c) => c.failure != null && p.failure != c.failure,
        listener: _onFailure,
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            return Scaffold(
              appBar: AppBar(title: Text(l10n.signInTitle)),
              body: switch (_mode) {
                _Mode.loading => const Center(
                  child: CircularProgressIndicator(),
                ),
                _Mode.password => _passwordForm(context, state),
                _Mode.code => _codeForm(context, state),
              },
            );
          },
        ),
      ),
    );
  }

  /// The refusal to show on the form in view, or null.
  Failure? _shown(AuthState state) {
    final failure = state.failure;
    if (failure == null || identical(failure, _dismissed)) return null;
    return failure;
  }

  Widget _codeForm(BuildContext context, AuthState state) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final sending = state.phase == AuthPhase.sendingCode;
    final failure = _shown(state);
    return Form(
      key: _formKey,
      child: StudentPageBody(
        children: [
          StudentHeading(
            _forgot ? l10n.signInResetTitle : l10n.signInPhoneTitle,
          ),
          StudentParagraph(_forgot ? l10n.signInResetLine : l10n.signInOwnNumber),
          if (_newPhone) StudentParagraph(l10n.signInNeedsCode),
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
          if (failure != null)
            Semantics(
              liveRegion: true,
              child: WholeWordsText(
                signInFailureLine(failure, l10n),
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
          if (_passwordOffered)
            Center(
              child: TextButton(
                onPressed: () => _open(_Mode.password),
                child: Text(
                  l10n.signInWithPassword,
                  textAlign: TextAlign.center,
                ),
              ),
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
    );
  }

  Widget _passwordForm(BuildContext context, AuthState state) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final signingIn = state.phase == AuthPhase.signingIn;
    final failure = _shown(state);
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: StudentPageBody(
          children: [
            StudentHeading(l10n.signInPasswordTitle),
            StudentParagraph(l10n.signInPasswordLine),
            StudentField(
              label: l10n.signInLoginLabel,
              child: TextFormField(
                key: const ValueKey('sign-in-login'),
                controller: _login,
                autofocus: true,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 60,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(
                  counterText: '',
                  errorMaxLines: 8,
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? l10n.signInLoginEmpty
                    : null,
              ),
            ),
            StudentField(
              label: l10n.signInPasswordLabel,
              child: TextFormField(
                key: const ValueKey('sign-in-password'),
                controller: _password,
                obscureText: !_showPassword,
                keyboardType: TextInputType.visiblePassword,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 200,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  counterText: '',
                  errorMaxLines: 8,
                  suffixIcon: IconButton(
                    tooltip: _showPassword
                        ? l10n.signInPasswordHide
                        : l10n.signInPasswordShow,
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
                validator: (value) =>
                    (value ?? '').isEmpty ? l10n.signInPasswordEmpty : null,
                onFieldSubmitted: (_) => _signIn(context),
              ),
            ),
            if (failure != null)
              Semantics(
                liveRegion: true,
                child: WholeWordsText(
                  signInFailureLine(failure, l10n),
                  style: text.bodyMedium?.copyWith(color: palette.danger),
                ),
              ),
            StudentFadeButton(
              onPressed: () => _signIn(context),
              busy: signingIn,
              child: Text(l10n.signInPasswordGo),
            ),
            Center(
              child: TextButton(
                onPressed: _forgotPassword,
                child: Text(
                  l10n.signInForgotPassword,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            OutlinedButton(
              onPressed: () => _open(_Mode.code),
              child: Text(l10n.signInWithCode, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }

  /// A refusal on the password form: a wrong password clears the password;
  /// a phone that is not the account's moves to the code form, with the
  /// number filled in when one was typed.
  void _onFailure(BuildContext context, AuthState state) {
    final failure = state.failure;
    if (failure == null || _mode != _Mode.password) return;
    switch (failure.code) {
      case 'INVALID_LOGIN':
        _password.clear();
      case 'NEEDS_SMS_CODE':
        final phone = normalizePhone(_login.text);
        setState(() {
          _mode = _Mode.code;
          _forgot = false;
          _newPhone = true;
          _dismissed = failure;
          if (phone != null) _phone.text = phone;
        });
    }
  }

  /// "Forgot password?": the code form, for the number typed when it is
  /// one, and a new password after the code.
  void _forgotPassword() {
    final phone = normalizePhone(_login.text);
    setState(() {
      _mode = _Mode.code;
      _forgot = true;
      _newPhone = false;
      _dismissed = context.read<AuthBloc>().state.failure;
      if (phone != null) _phone.text = phone;
    });
  }

  /// Moves between the password form and the code form.
  void _open(_Mode mode) {
    final phone = mode == _Mode.code ? normalizePhone(_login.text) : null;
    setState(() {
      _mode = mode;
      _forgot = false;
      _newPhone = false;
      _dismissed = context.read<AuthBloc>().state.failure;
      if (phone != null) _phone.text = phone;
    });
  }

  void _signIn(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final typed = _login.text.trim();
    context.read<AuthBloc>().add(
      AuthPasswordSubmitted(
        login: normalizePhone(typed) ?? typed,
        password: _password.text,
      ),
    );
  }

  void _submit(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = normalizePhone(_phone.text);
    if (phone == null) return;
    context.read<AuthBloc>().add(
      AuthOtpRequested(phone, resetPassword: _forgot),
    );
  }
}

/// The app's own line for a sign-in refusal (contract 0.46.0), in the
/// student's language; any other refusal reads as everywhere else.
String signInFailureLine(Failure failure, AppLocalizations l10n) =>
    switch (failure.code) {
      'INVALID_LOGIN' => l10n.signInInvalidLogin,
      'PASSWORD_LOCKED' => l10n.signInPasswordLocked,
      'NEEDS_SMS_CODE' => l10n.signInNeedsCode,
      _ => failureLine(failure, l10n),
    };

/// The contract's phone rule: spaces, dashes and a leading +91 or 0 are
/// removed; what is left must be 10 digits starting with 6 to 9.
String? normalizePhone(String raw) {
  var value = raw.replaceAll(RegExp(r'[\s-]'), '');
  if (value.startsWith('+91')) value = value.substring(3);
  if (value.startsWith('0') && value.length == 11) value = value.substring(1);
  if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(value)) return null;
  return value;
}
