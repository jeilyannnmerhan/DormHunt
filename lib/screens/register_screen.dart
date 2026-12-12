import 'package:flutter/material.dart';

import '../services/app_repository.dart';
import '../theme.dart';
import '../utils/validators.dart';

/// Full-page "Create account" form, opened from the login screen.
///
/// Pops with a message for the login screen to show (a SnackBar) once the
/// account has been created, or with null if the user just goes back.
class RegisterScreen extends StatefulWidget {
  final String role; // 'student' or 'owner' (the tab chosen on the login screen)

  const RegisterScreen({super.key, this.role = 'student'});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();

  late bool _student = widget.role != 'owner';
  bool _busy = false;
  bool _hidePassword = true;
  bool _showFieldErrors = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _showFieldErrors = true;
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    String? error;
    try {
      error = await AppRepository.registerAccount(
        role: _student ? 'student' : 'owner',
        name: _name.text,
        email: _email.text,
        mobile: _mobile.text,
        password: _password.text,
      );
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;

    // null = created. "Account created..." = created, but the user must
    // confirm their email first. Anything else is a real error.
    if (error == null || error.startsWith('Account created')) {
      Navigator.of(context).pop(error ??
          (AppRepository.isCloud
              ? 'Account created. You can sign in now.'
              : 'Local account created'));
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: context.pal.bg,
        body: SafeArea(
          child: Column(
            children: [
              _header(s),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(20 * s, 20 * s, 20 * s, 32 * s),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: _card(s),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Same header as the Add Property screen.
  Widget _header(double s) {
    return Container(
      color: AppColors.blue,
      padding: EdgeInsets.fromLTRB(10 * s, 12 * s, 14 * s, 12 * s),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            icon: Icon(Icons.arrow_back_ios_new,
                color: Colors.white, size: 22 * s),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppRepository.isCloud
                      ? 'Create account'
                      : 'Create local account',
                  style: headlineStyle(28 * s,
                      color: Colors.white, weight: FontWeight.w700),
                ),
                Text(
                  'Fill in your details to get started',
                  style: bodyStyle(12 * s,
                      color: Colors.white70, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Same card as the login screen: role tabs on top, fields below.
  Widget _card(double s) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20 * s),
        border: Border.all(color: context.pal.line, width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _roleTab('Student', _student, () {
                if (!_busy) setState(() => _student = true);
              }, s),
              Container(width: 2, height: 56 * s, color: context.pal.line),
              _roleTab('Dorm Owner', !_student, () {
                if (!_busy) setState(() => _student = false);
              }, s),
            ],
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16 * s, 16 * s, 16 * s, 18 * s),
            child: Form(
              key: _formKey,
              autovalidateMode: _showFieldErrors
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _label('Name', s),
                    TextFormField(
                      controller: _name,
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      validator: Validators.name,
                      decoration: _decoration(s,
                          hint: 'Your full name', icon: Icons.person_outline),
                    ),
                    SizedBox(height: 14 * s),
                    _label('Email', s),
                    TextFormField(
                      controller: _email,
                      enabled: !_busy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: Validators.email,
                      decoration: _decoration(s,
                          hint: 'you@example.com', icon: Icons.mail_outline),
                    ),
                    SizedBox(height: 14 * s),
                    _label('Mobile number', s),
                    TextFormField(
                      controller: _mobile,
                      enabled: !_busy,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      inputFormatters: Validators.phoneFormatters,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: Validators.mobile,
                      decoration: _decoration(s,
                          hint: '0912 345 6789', icon: Icons.phone_outlined),
                    ),
                    SizedBox(height: 14 * s),
                    _label('Password', s),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: _hidePassword,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onFieldSubmitted: (_) => _submit(),
                      validator: Validators.password,
                      decoration: _decoration(
                        s,
                        hint: 'At least 6 characters',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          tooltip:
                              _hidePassword ? 'Show password' : 'Hide password',
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: context.pal.deep,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 18 * s),
                    if (_error != null) _errorBox(_error!, s),
                    _submitButton(s),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleTab(String label, bool selected, VoidCallback onTap, double s) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 56 * s,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.yellow : context.pal.fieldFill,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(label == 'Student' ? 18 * s : 0),
              topRight: Radius.circular(label == 'Dorm Owner' ? 18 * s : 0),
            ),
            border: Border(
              bottom: BorderSide(color: context.pal.line, width: 2),
            ),
          ),
          child: Text(
            label,
            style: bodyStyle(18 * s,
                color: selected ? Colors.black : context.pal.accent,
                weight: FontWeight.w900),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, double s) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6 * s),
      child: Text(text,
          style: bodyStyle(16 * s,
              color: context.pal.ink, weight: FontWeight.w900)),
    );
  }

  Widget _errorBox(String message, double s) {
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
            child: Text(
              message,
              style: bodyStyle(14 * s,
                  color: AppColors.red, weight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _submitButton(double s) {
    return SizedBox(
      height: 56 * s,
      child: ElevatedButton(
        onPressed: _busy ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          disabledBackgroundColor: AppColors.red,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28 * s),
            side: BorderSide(color: context.pal.line, width: 2),
          ),
        ),
        child: _busy
            ? const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 3, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Create ${_student ? 'Student' : 'Owner'} account',
                        style: bodyStyle(20 * s,
                            color: Colors.white, weight: FontWeight.w900),
                      ),
                    ),
                  ),
                  SizedBox(width: 10 * s),
                  Icon(Icons.arrow_forward, color: Colors.white, size: 28 * s),
                ],
              ),
      ),
    );
  }

  // Same outlined field look as the login screen.
  InputDecoration _decoration(
    double s, {
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1.8]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16 * s),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle:
          bodyStyle(15 * s, color: context.pal.hint, weight: FontWeight.w700),
      errorMaxLines: 3,
      errorStyle:
          bodyStyle(12.5 * s, color: AppColors.red, weight: FontWeight.w800),
      prefixIcon: Icon(icon, color: context.pal.deep),
      suffixIcon: suffix,
      filled: true,
      fillColor: context.pal.fieldFill,
      contentPadding:
          EdgeInsets.symmetric(horizontal: 14 * s, vertical: 14 * s),
      border: border(context.pal.line),
      enabledBorder: border(context.pal.line),
      disabledBorder: border(context.pal.line),
      focusedBorder: border(context.pal.accent, 2),
      errorBorder: border(AppColors.red),
      focusedErrorBorder: border(AppColors.red, 2),
    );
  }
}
