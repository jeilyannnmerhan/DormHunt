import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_repository.dart';
import '../services/supabase_config.dart';
import '../theme.dart';
import 'forgot_password_screen.dart';
import 'owner_shell_screen.dart';
import 'register_screen.dart';
import 'student_shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _student = true;
  bool _obscurePassword = true;
  bool _signingIn = false;

  @override
  void initState() {
    super.initState();
    AppRepository.ensureDemoAccounts();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    String? role;
    try {
      role = await AppRepository.getActiveRole();
    } catch (_) {
      role = null;
    }
    // A reset-password link signs the user in temporarily: stay out of the
    // app until they've set the new password.
    if (!mounted || role == null || SupabaseConfig.passwordRecovery) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => role == 'owner'
            ? const OwnerShellScreen()
            : const StudentShellScreen(),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_signingIn) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _signingIn = true);
    final student = _student;
    final result = await AppRepository.loginAccount(
      role: student ? 'student' : 'owner',
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _signingIn = false);
    final account = result.account;
    if (account == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(result.error ?? 'Invalid email, password, or role')),
      );
      return;
    }
    // Cloud mode reads the profile from Supabase, so nothing to cache here.
    if (!AppRepository.isCloud) {
      await AppRepository.setProfile(
        !student,
        name: account['name'] as String? ?? '',
        email: account['email'] as String? ?? '',
        mobile: account['mobile'] as String? ?? '',
      );
    }
    await AppRepository.setActiveRole(student ? 'student' : 'owner');
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => student
            ? const StudentShellScreen()
            : const OwnerShellScreen(),
      ),
    );
  }

  Future<void> _openForgotPassword() async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(
          initialEmail: _emailController.text.trim(),
          role: _student ? 'student' : 'owner',
        ),
      ),
    );
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _showRegistration() async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterScreen(role: _student ? 'student' : 'owner'),
      ),
    );
    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= kWideBreakpoint;
    // Phones keep the design sizes. On big screens the same layout grows with
    // the window (width and height), so it fills the screen without being
    // stretched edge to edge or running off the bottom.
    final byWidth = size.width / 1280;
    final byHeight = size.height / 660;
    final s = wide
        ? (byWidth < byHeight ? byWidth : byHeight).clamp(1.1, 1.5).toDouble()
        : scaleOf(context);
    final cardWidth =
        wide ? (size.width * 0.8).clamp(560.0, 1180.0).toDouble() : 520.0;

    return Scaffold(
      backgroundColor: wide ? context.pal.card : context.pal.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: cardWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20 * s, 10 * s, 20 * s, 20 * s),
                    child: Column(
                      children: [
                        SizedBox(height: 8 * s),
                        Icon(Icons.home_rounded,
                            size: 62 * s, color: context.pal.navy),
                        SizedBox(height: 2 * s),
                        RichText(
                          text: TextSpan(
                            style: GoogleFonts.fredoka(
                              fontSize: 58 * s,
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
                        Text(
                          'Walk to class. Live in comfort.',
                          style: bodyStyle(18 * s, weight: FontWeight.w900),
                        ),
                        SizedBox(height: 18 * s),
                        _formCard(s, wide),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formCard(double s, bool wide) {
    return Container(
      decoration: BoxDecoration(
        color: context.pal.surface,
        borderRadius: BorderRadius.circular(20 * s),
        border: Border.all(color: context.pal.line, width: 2),
        boxShadow: wide
            ? const [
                BoxShadow(
                  color: Color(0x1A0A2A66),
                  blurRadius: 28,
                  offset: Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Row(
            children: [
              _roleTab('Student', _student,
                  () => setState(() => _student = true), s),
              Container(width: 2, height: 56 * s, color: context.pal.line),
              _roleTab('Dorm Owner', !_student,
                  () => setState(() => _student = false), s),
            ],
          ),
          Padding(
            padding: wide
                ? EdgeInsets.fromLTRB(28 * s, 22 * s, 28 * s, 26 * s)
                : EdgeInsets.fromLTRB(14 * s, 14 * s, 14 * s, 16 * s),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _label('Email', s),
                  _emailField(s),
                  SizedBox(height: 12 * s),
                  _label('Password', s),
                  _passwordField(s),
                  _linksRow(s, wide),
                  SizedBox(height: 8 * s),
                  SizedBox(
                    width: double.infinity,
                    height: 56 * s,
                    child: ElevatedButton(
                      onPressed: _signingIn ? null : _signIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.red,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28 * s),
                          side: BorderSide(
                              color: context.pal.line, width: 2),
                        ),
                      ),
                      child: _signingIn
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
                                      'Sign in as ${_student ? 'Student' : 'Owner'}',
                                      style: bodyStyle(20 * s,
                                          color: Colors.white,
                                          weight: FontWeight.w900),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10 * s),
                                Icon(Icons.arrow_forward,
                                    color: Colors.white, size: 28 * s),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Forgot password?" and "Create account". On wide screens they sit under
  /// the left and right edges of the fields; on phones they share the width.
  Widget _linksRow(double s, bool wide) {
    Widget link(String text, Color color, VoidCallback onTap) {
      final label = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          style: bodyStyle(13 * s, color: color, weight: FontWeight.w900),
        ),
      );
      return TextButton(
        style: TextButton.styleFrom(
          padding: wide
              ? EdgeInsets.symmetric(horizontal: 4 * s, vertical: 6 * s)
              : EdgeInsets.zero,
        ),
        onPressed: onTap,
        child: label,
      );
    }

    final forgot = link('Forgot password?', context.pal.accent, _openForgotPassword);
    final create = link('Create account', AppColors.red, _showRegistration);
    if (wide) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [forgot, create],
      );
    }
    return Row(
      children: [
        Expanded(child: forgot),
        Expanded(child: create),
      ],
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
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 6 * s),
        child: Text(text, style: bodyStyle(20 * s, weight: FontWeight.w900)),
      ),
    );
  }

  Widget _emailField(double s) {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return 'Email is required';
        if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(text)) {
          return 'Enter a valid email';
        }
        return null;
      },
      decoration: _inputDecoration(s),
    );
  }

  Widget _passwordField(double s) {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _signIn(),
      validator: (value) {
        if ((value ?? '').isEmpty) return 'Password is required';
        if ((value ?? '').length < 6) return 'Use at least 6 characters';
        return null;
      },
      decoration: _inputDecoration(s).copyWith(
        suffixIcon: IconButton(
          onPressed: () {
            setState(() => _obscurePassword = !_obscurePassword);
          },
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: context.pal.deep,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(double s) {
    return InputDecoration(
      filled: true,
      fillColor: context.pal.fieldFill,
      contentPadding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 14 * s),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: const BorderSide(color: Color(0xFF4B5563), width: 1.8),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: const BorderSide(color: Color(0xFF4B5563), width: 1.8),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: BorderSide(color: context.pal.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: const BorderSide(color: AppColors.red, width: 1.8),
      ),
    );
  }
}
