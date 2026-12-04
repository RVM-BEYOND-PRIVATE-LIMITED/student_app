import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/models.dart';
import '../../core/api/student_api.dart';
import '../../injection.dart';
import '../../l10n/l10n.dart';
import '../../theme/student_tokens.dart';
import '../../widgets/headline_text.dart';
import '../../widgets/states.dart';
import '../../widgets/student_cards.dart';
import '../auth/bloc/auth_bloc.dart';
import '../auth/set_password_screen.dart';

/// Profile's Sign-in card (contract 0.46.0): the username (or "Not set")
/// and the password, each opening its own dialog. Shown only while the
/// server sends `Me.sign_in`; the app has no passkeys (those are the web
/// version's).
class SignInSettingsCard extends StatelessWidget {
  const SignInSettingsCard({super.key, required this.facts, this.api});

  final SignInFacts facts;

  /// The Student API; the app's own when not given (tests pass one).
  final StudentApi? api;

  StudentApi get _api => api ?? getIt<StudentApi>();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final username = facts.username;
    return StudentCard(
      padding: const EdgeInsets.all(RvmSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StudentModuleTile(
            key: const ValueKey('profile-username'),
            icon: Icons.alternate_email_rounded,
            title: l10n.profileUsername,
            detail: username ?? l10n.profileUsernameNotSet,
            detailMaxLines: null,
            showDivider: true,
            onTap: () => _chooseUsername(context),
          ),
          StudentModuleTile(
            key: const ValueKey('profile-password'),
            icon: Icons.lock_outline_rounded,
            title: l10n.profilePassword,
            detail: facts.passwordSet
                ? l10n.profileChangePassword
                : l10n.profilePasswordNotSet,
            detailMaxLines: null,
            onTap: () => _changePassword(context),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseUsername(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final saved = await showDialog<String>(
      context: context,
      // Closed only by its own buttons.
      barrierDismissible: false,
      builder: (_) => _UsernameDialog(api: _api, initial: facts.username),
    );
    if (saved == null) return;
    auth.add(AuthSignInSaved(username: saved));
    messenger.showSnackBar(SnackBar(content: Text(l10n.profileUsernameSaved)));
  }

  Future<void> _changePassword(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final changed = await showDialog<PasswordChanged>(
      context: context,
      // Closed only by its own buttons.
      barrierDismissible: false,
      builder: (_) =>
          _PasswordDialog(api: _api, hasPassword: facts.passwordSet),
    );
    if (changed == null) return;
    auth.add(const AuthSignInSaved(passwordSet: true));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          changed.otherSessionsEnded > 0
              ? l10n.profilePasswordSavedOthers
              : l10n.profilePasswordSaved,
        ),
      ),
    );
  }
}

/// Cancel and Save, where a dialog puts its actions: at the end, 8 apart,
/// wrapping under each other at large text.
class _DialogActions extends StatelessWidget {
  const _DialogActions({required this.saving, required this.onSave});

  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: RvmSpacing.sm,
      overflowSpacing: RvmSpacing.sm,
      children: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(l10n.profileDialogCancel),
        ),
        FilledButton(
          onPressed: saving ? null : onSave,
          child: Text(l10n.profileDialogSave),
        ),
      ],
    );
  }
}

class _UsernameDialog extends StatefulWidget {
  const _UsernameDialog({required this.api, this.initial});

  final StudentApi api;
  final String? initial;

  @override
  State<_UsernameDialog> createState() => _UsernameDialogState();
}

class _UsernameDialogState extends State<_UsernameDialog> {
  late final _username = TextEditingController(text: widget.initial ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final wanted = _username.text.trim().toLowerCase();
    if (wanted.isEmpty) {
      setState(() => _error = l10n.setPasswordUsernameInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final (saved, failure) = await widget.api.setUsernameResult(wanted);
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _saving = false;
        _error = switch (failure.code) {
          'USERNAME_TAKEN' => l10n.setPasswordUsernameTaken,
          'USERNAME_INVALID' => l10n.setPasswordUsernameInvalid,
          _ => failureLine(failure, l10n),
        };
      });
      return;
    }
    Navigator.pop(context, saved ?? wanted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      // Large text on a small phone with the keyboard up: the whole dialog
      // scrolls, its answers with it, as Profile's other dialogs do.
      scrollable: true,
      title: Text(l10n.profileChooseUsername),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('username-field'),
            controller: _username,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: 20,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._]')),
            ],
            decoration: InputDecoration(
              labelText: l10n.profileUsername,
              helperText: l10n.setPasswordUsernameHint,
              helperMaxLines: 8,
              errorText: _error,
              errorMaxLines: 8,
              counterText: '',
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: RvmSpacing.lg),
          _DialogActions(saving: _saving, onSave: _save),
        ],
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.api, required this.hasPassword});

  final StudentApi api;
  final bool hasPassword;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_password.text.length < 8) {
      setState(() => _error = l10n.setPasswordTooShort);
      return;
    }
    if (_password.text != _again.text) {
      setState(() => _error = l10n.setPasswordMismatch);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final current = _current.text;
    final (changed, failure) = await widget.api.setPasswordResult(
      password: _password.text,
      currentPassword: widget.hasPassword && current.isNotEmpty
          ? current
          : null,
    );
    if (!mounted) return;
    if (failure != null || changed == null) {
      setState(() {
        _saving = false;
        _error = failure == null
            ? l10n.errorUnknownBody
            : passwordFailureLine(failure, l10n);
        if (failure?.code == 'PASSWORD_WRONG') _current.clear();
      });
      return;
    }
    Navigator.pop(context, changed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    InputDecoration decoration(String label) => InputDecoration(
      labelText: label,
      counterText: '',
      suffixIcon: IconButton(
        tooltip: _show ? l10n.signInPasswordHide : l10n.signInPasswordShow,
        icon: Icon(
          _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
        onPressed: () => setState(() => _show = !_show),
      ),
    );
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.hasPassword
            ? l10n.profileChangePassword
            : l10n.profileCreatePassword,
      ),
      content: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.hasPassword) ...[
              TextField(
                key: const ValueKey('current-password-field'),
                controller: _current,
                obscureText: !_show,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 200,
                autofillHints: const [AutofillHints.password],
                decoration: decoration(l10n.profileCurrentPassword),
              ),
              const SizedBox(height: RvmSpacing.xs),
              Text(l10n.profileCurrentPasswordNote, style: text.bodySmall),
              const SizedBox(height: RvmSpacing.sm),
            ],
            TextField(
              key: const ValueKey('new-password-field'),
              controller: _password,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 64,
              autofillHints: const [AutofillHints.newPassword],
              decoration: decoration(l10n.setPasswordNewLabel),
            ),
            const SizedBox(height: RvmSpacing.sm),
            TextField(
              key: const ValueKey('again-password-field'),
              controller: _again,
              obscureText: !_show,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 64,
              decoration: decoration(l10n.setPasswordAgainLabel),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: RvmSpacing.xs),
            Text(l10n.setPasswordRule, style: text.bodySmall),
            if (_error != null) ...[
              const SizedBox(height: RvmSpacing.sm),
              Semantics(
                liveRegion: true,
                child: WholeWordsText(
                  _error!,
                  style: text.bodyMedium?.copyWith(color: palette.danger),
                ),
              ),
            ],
            const SizedBox(height: RvmSpacing.lg),
            _DialogActions(saving: _saving, onSave: _save),
          ],
        ),
      ),
    );
  }
}
