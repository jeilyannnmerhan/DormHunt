import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_repository.dart';
import '../services/supabase_config.dart';
import '../theme.dart';
import '../utils/validators.dart';
import 'login_screen.dart';

// ---------------------------------------------------------------------------
// Shared pieces for the sign-in style pages, so they match the login screen.
// ---------------------------------------------------------------------------

class _AuthPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  /// 1 = email, 2 = check email, 3 = new password. Shows the progress bar.
  final int? step;

  /// Round icon above the title.
  final IconData? icon;

  const _AuthPage({
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = true,
    this.step,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    final wide = isWide(context);
    final pageColor = wide ? context.pal.card : context.pal.bg;

    final heading = <Widget>[
      if (step != null) ...[
        _StepBar(step: step!),
        SizedBox(height: 22 * s),
      ],
      if (icon != null) ...[
        _BigIcon(icon!),
        SizedBox(height: 16 * s),
      ],
      Text(title,
          textAlign: TextAlign.center,
          style: headlineStyle(28 * s,
              color: context.pal.ink, weight: FontWeight.w700)),
      SizedBox(height: 8 * s),
      Text(subtitle,
          textAlign: TextAlign.center,
          style: bodyStyle(15 * s,
              color: context.pal.muted, weight: FontWeight.w700)),
      SizedBox(height: 24 * s),
    ];

    return Scaffold(
      backgroundColor: pageColor,
      appBar: AppBar(
        backgroundColor: pageColor,
        foregroundColor: context.pal.deep,
        elevation: 0,
        automaticallyImplyLeading: showBack,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24 * s, 0, 24 * s, 32 * s),
            child: ConstrainedBox(
              // Phones keep the narrow column. On wide screens the form sits
              // in a card on the light page background, like the login screen.
              constraints: BoxConstraints(maxWidth: wide ? 480 : 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.home_rounded,
                      size: (wide ? 44 : 38) * s, color: context.pal.navy),
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: GoogleFonts.fredoka(
                          fontSize: (wide ? 36 : 30) * s,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                        children: [
                          TextSpan(
                              text: 'Dorm',
                              style: TextStyle(color: context.pal.accent)),
                          const TextSpan(
                              text: 'Hunt',
                              style: TextStyle(color: AppColors.yellow)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: (wide ? 22 : 28) * s),
                  if (wide)
                    Container(
                      padding:
                          EdgeInsets.fromLTRB(28 * s, 26 * s, 28 * s, 22 * s),
                      decoration: BoxDecoration(
                        color: context.pal.surface,
                        borderRadius: BorderRadius.circular(20 * s),
                        border: Border.all(color: context.pal.line, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A0A2A66),
                            blurRadius: 28,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [...heading, ...children],
                      ),
                    )
                  else ...[...heading, ...children],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(
  BuildContext context,
  double s, {
  required String hint,
  IconData? icon,
  String? errorText,
  Widget? suffix,
}) {
  OutlineInputBorder border(Color color, [double width = 1.8]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: bodyStyle(15 * s, color: context.pal.hint, weight: FontWeight.w700),
    errorText: errorText,
    errorMaxLines: 3,
    prefixIcon: icon == null ? null : Icon(icon, color: context.pal.deep),
    suffixIcon: suffix,
    filled: true,
    fillColor: context.pal.fieldFill,
    contentPadding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 14 * s),
    border: border(context.pal.line),
    enabledBorder: border(context.pal.line),
    focusedBorder: border(context.pal.accent, 2),
    errorBorder: border(AppColors.red),
    focusedErrorBorder: border(AppColors.red, 2),
  );
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: 6 * s),
      child: Text(text, style: bodyStyle(16 * s, weight: FontWeight.w900)),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  const _PrimaryButton(
      {required this.label, required this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return SizedBox(
      height: 54 * s,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          disabledBackgroundColor: AppColors.red,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28 * s),
            side: BorderSide(color: context.pal.line, width: 2),
          ),
        ),
        child: busy
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 3, color: Colors.white),
              )
            : Text(label,
                style: bodyStyle(18 * s,
                    color: Colors.white, weight: FontWeight.w900)),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox(this.message);

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Container(
      margin: EdgeInsets.only(bottom: 14 * s),
      padding: EdgeInsets.all(12 * s),
      decoration: BoxDecoration(
        color: context.pal.redTint,
        borderRadius: BorderRadius.circular(12 * s),
        border: Border.all(color: const Color(0xFFFF8C8C), width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: AppColors.red, size: 20 * s),
          SizedBox(width: 8 * s),
          Expanded(
            child: Text(message,
                style: bodyStyle(14 * s,
                    color: AppColors.red, weight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class _BigIcon extends StatelessWidget {
  final IconData icon;
  const _BigIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Center(
      child: Container(
        width: 84 * s,
        height: 84 * s,
        decoration: BoxDecoration(
          color: context.pal.fieldFill,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 44 * s, color: context.pal.accent),
      ),
    );
  }
}

/// "Email -> Check email -> New password" progress bar, like most apps use.
class _StepBar extends StatelessWidget {
  final int step;
  const _StepBar({required this.step});

  static const _labels = ['Email', 'Check email', 'New password'];

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < _labels.length; i++) ...[
              if (i > 0) SizedBox(width: 6 * s),
              Expanded(
                child: Container(
                  height: 5 * s,
                  decoration: BoxDecoration(
                    color: i < step ? context.pal.accent : context.pal.divider,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ],
        ),
        SizedBox(height: 8 * s),
        Row(
          children: [
            for (var i = 0; i < _labels.length; i++)
              Expanded(
                child: Text(
                  _labels[i],
                  textAlign: i == 0
                      ? TextAlign.left
                      : i == _labels.length - 1
                          ? TextAlign.right
                          : TextAlign.center,
                  style: bodyStyle(12 * s,
                      color: i + 1 == step
                          ? context.pal.accent
                          : i < step
                              ? context.pal.soft
                              : context.pal.hint,
                      weight:
                          i + 1 == step ? FontWeight.w900 : FontWeight.w700),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// One line of the password checklist (turns green when met).
class _Rule extends StatelessWidget {
  final String text;
  final bool ok;
  const _Rule(this.text, this.ok);

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    final color = ok ? const Color(0xFF16A34A) : context.pal.hint;
    return Padding(
      padding: EdgeInsets.only(top: 4 * s),
      child: Row(
        children: [
          Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16 * s, color: color),
          SizedBox(width: 6 * s),
          Text(text,
              style: bodyStyle(13 * s,
                  color: ok ? color : context.pal.muted,
                  weight: FontWeight.w700)),
        ],
      ),
    );
  }
}

Widget _passwordEye(BuildContext context, bool hidden, VoidCallback onTap) =>
    IconButton(
      tooltip: hidden ? 'Show password' : 'Hide password',
      onPressed: onTap,
      icon: Icon(
        hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: context.pal.deep,
      ),
    );

// ---------------------------------------------------------------------------
// Steps 1-2: "Forgot password?" -> enter email -> "Check your email".
// ---------------------------------------------------------------------------

/// Pops with a message for the login screen when the password was changed
/// (demo mode), or null.
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  final String role; // 'student' or 'owner' (demo mode only)

  const ForgotPasswordScreen({
    super.key,
    this.initialEmail = '',
    this.role = 'student',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  static const _resendSeconds = 60;

  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;
  bool _sent = false;
  bool _hidePassword = true;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _error;
  int _cooldown = 0;
  Timer? _timer;

  bool get _cloud => AppRepository.isCloud;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    _cooldown = _resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _sendLink({bool resend = false}) async {
    final problem = Validators.email(_email.text);
    setState(() {
      _emailError = problem;
      _error = null;
    });
    if (problem != null) return;

    setState(() => _busy = true);
    final error = await AppRepository.sendPasswordReset(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) {
        _sent = true;
      } else {
        _error = error;
      }
    });
    if (error == null) {
      _startCooldown();
      if (resend) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('We sent you another email.')));
      }
    } else if (resend) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// Demo mode has no email, so the password is reset right here.
  Future<void> _resetOnDevice() async {
    final e = Validators.email(_email.text);
    final p = Validators.password(_password.text);
    final c = Validators.confirmPassword(_password.text, _confirm.text);
    setState(() {
      _emailError = e;
      _passwordError = p;
      _confirmError = c;
      _error = null;
    });
    if (e != null || p != null || c != null) return;

    setState(() => _busy = true);
    final updated = await AppRepository.resetLocalPassword(
      role: widget.role,
      email: _email.text,
      newPassword: _password.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!updated) {
      setState(() => _error =
          'No ${widget.role == 'owner' ? 'Dorm Owner' : 'Student'} account '
              'with that email on this device.');
      return;
    }
    Navigator.of(context)
        .pop('Password updated. Sign in with your new password.');
  }

  @override
  Widget build(BuildContext context) {
    if (_cloud && _sent) return _sentView(context);
    final s = scaleOf(context);
    return _AuthPage(
      step: _cloud ? 1 : null,
      icon: Icons.lock_reset_rounded,
      title: 'Forgot your password?',
      subtitle: _cloud
          ? 'No worries. Enter the email you signed up with and we\'ll '
              'send you a link to reset it.'
          : 'Demo mode: set a new password for an account on this device.',
      children: [
        if (_error != null) _ErrorBox(_error!),
        const _Label('Email'),
        TextField(
          controller: _email,
          enabled: !_busy,
          autofocus: widget.initialEmail.isEmpty,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction:
              _cloud ? TextInputAction.send : TextInputAction.next,
          onSubmitted: _cloud ? (_) => _sendLink() : null,
          decoration: _fieldDecoration(context, s,
              hint: 'you@example.com',
              icon: Icons.mail_outline,
              errorText: _emailError),
        ),
        if (!_cloud) ...[
          SizedBox(height: 14 * s),
          const _Label('New password'),
          TextField(
            controller: _password,
            enabled: !_busy,
            obscureText: _hidePassword,
            textInputAction: TextInputAction.next,
            decoration: _fieldDecoration(context, s,
                hint: 'At least 6 characters',
                icon: Icons.lock_outline,
                errorText: _passwordError,
                suffix: _passwordEye(context, _hidePassword,
                    () => setState(() => _hidePassword = !_hidePassword))),
          ),
          SizedBox(height: 14 * s),
          const _Label('Confirm new password'),
          TextField(
            controller: _confirm,
            enabled: !_busy,
            obscureText: _hidePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _resetOnDevice(),
            decoration: _fieldDecoration(context, s,
                hint: 'Type it again',
                icon: Icons.lock_outline,
                errorText: _confirmError),
          ),
        ],
        SizedBox(height: 22 * s),
        _PrimaryButton(
          label: _cloud ? 'Send reset link' : 'Reset password',
          busy: _busy,
          onPressed: _cloud ? _sendLink : _resetOnDevice,
        ),
        SizedBox(height: 10 * s),
        Center(
          child: TextButton.icon(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back, size: 18, color: context.pal.accent),
            label: Text('Back to sign in',
                style: bodyStyle(14 * s,
                    color: context.pal.accent, weight: FontWeight.w900)),
          ),
        ),
      ],
    );
  }

  Widget _sentView(BuildContext context) {
    final s = scaleOf(context);
    final minutes = _cooldown ~/ 60;
    final seconds = (_cooldown % 60).toString().padLeft(2, '0');
    Widget tip(IconData icon, String text) => Padding(
          padding: EdgeInsets.only(bottom: 10 * s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20 * s, color: context.pal.accent),
              SizedBox(width: 10 * s),
              Expanded(
                child: Text(text,
                    style: bodyStyle(14 * s,
                        color: context.pal.soft, weight: FontWeight.w700)),
              ),
            ],
          ),
        );
    return _AuthPage(
      step: 2,
      icon: Icons.mark_email_read_outlined,
      title: 'Check your email',
      subtitle: 'We sent a password reset link to ${_email.text.trim()}.',
      children: [
        if (_error != null) _ErrorBox(_error!),
        Container(
          padding: EdgeInsets.fromLTRB(14 * s, 14 * s, 14 * s, 4 * s),
          decoration: BoxDecoration(
            color: context.pal.fieldFill,
            borderRadius: BorderRadius.circular(14 * s),
          ),
          child: Column(
            children: [
              tip(Icons.looks_one_outlined, 'Open the newest email from DormHunt.'),
              tip(Icons.looks_two_outlined,
                  'Click "Reset password". DormHunt opens on the Change '
                  'password page (in a new tab, so you can close this one).'),
              tip(Icons.looks_3_outlined,
                  'Enter your new password, then sign in with it.'),
            ],
          ),
        ),
        SizedBox(height: 22 * s),
        _PrimaryButton(
          label: 'Back to sign in',
          onPressed: () => Navigator.of(context).pop(),
        ),
        SizedBox(height: 12 * s),
        Text(
          'Didn\'t get it? Check your spam or junk folder, or wait a minute.',
          textAlign: TextAlign.center,
          style: bodyStyle(13 * s,
              color: context.pal.muted, weight: FontWeight.w700),
        ),
        SizedBox(height: 4 * s),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: _busy || _cooldown > 0
                  ? null
                  : () => _sendLink(resend: true),
              child: Text(
                _cooldown > 0
                    ? 'Resend email in $minutes:$seconds'
                    : 'Resend email',
                style: bodyStyle(14 * s,
                    color:
                        _cooldown > 0 ? context.pal.hint : context.pal.accent,
                    weight: FontWeight.w900),
              ),
            ),
            Text('·', style: bodyStyle(14 * s, color: context.pal.hint)),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _sent = false;
                        _error = null;
                      }),
              child: Text('Change email',
                  style: bodyStyle(14 * s,
                      color: AppColors.red, weight: FontWeight.w900)),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3: the link from the email opens the app here.
// ---------------------------------------------------------------------------

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  bool _done = false;
  String? _passwordError;
  String? _confirmError;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final p = Validators.password(_password.text);
    final c = Validators.confirmPassword(_password.text, _confirm.text);
    setState(() {
      _passwordError = p;
      _confirmError = c;
      _error = null;
    });
    if (p != null || c != null) return;

    setState(() => _busy = true);
    final error = await AppRepository.updatePassword(_password.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    // End the one-time recovery session so they sign in normally.
    await AppRepository.setActiveRole(null);
    SupabaseConfig.passwordRecovery = false;
    SupabaseConfig.recoveryHandledInApp = false;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _done = true;
    });
  }

  Future<void> _toSignIn() async {
    final navigator = Navigator.of(context);
    if (!_done) {
      // Cancelled: don't leave them signed in with the recovery link.
      await AppRepository.setActiveRole(null);
      SupabaseConfig.passwordRecovery = false;
      SupabaseConfig.recoveryHandledInApp = false;
    }
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    if (_done) {
      return _AuthPage(
        showBack: false,
        icon: Icons.check_circle_outline,
        title: 'Password updated',
        subtitle: 'All set! Sign in with your new password.',
        children: [
          SizedBox(height: 4 * s),
          _PrimaryButton(label: 'Go to sign in', onPressed: _toSignIn),
        ],
      );
    }
    final pw = _password.text;
    return _AuthPage(
      showBack: false,
      step: 3,
      icon: Icons.password_rounded,
      title: 'Set a new password',
      subtitle: 'Choose a new password for your DormHunt account. '
          'You\'ll use it the next time you sign in.',
      children: [
        if (_error != null) _ErrorBox(_error!),
        const _Label('New password'),
        TextField(
          controller: _password,
          enabled: !_busy,
          autofocus: true,
          obscureText: _hide,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
          decoration: _fieldDecoration(context, s,
              hint: 'At least 6 characters',
              icon: Icons.lock_outline,
              errorText: _passwordError,
              suffix: _passwordEye(context, _hide, () => setState(() => _hide = !_hide))),
        ),
        SizedBox(height: 14 * s),
        const _Label('Confirm new password'),
        TextField(
          controller: _confirm,
          enabled: !_busy,
          obscureText: _hide,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          onChanged: (_) => setState(() {}),
          decoration: _fieldDecoration(context, s,
              hint: 'Type it again',
              icon: Icons.lock_outline,
              errorText: _confirmError),
        ),
        SizedBox(height: 10 * s),
        _Rule('At least 6 characters', pw.length >= 6),
        _Rule('Passwords match', pw.isNotEmpty && pw == _confirm.text),
        SizedBox(height: 22 * s),
        _PrimaryButton(label: 'Update password', busy: _busy, onPressed: _save),
        SizedBox(height: 10 * s),
        Center(
          child: TextButton(
            onPressed: _busy ? null : _toSignIn,
            child: Text('Cancel',
                style: bodyStyle(14 * s,
                    color: context.pal.accent, weight: FontWeight.w900)),
          ),
        ),
      ],
    );
  }
}
