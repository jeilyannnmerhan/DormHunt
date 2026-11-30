import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_repository.dart';
import '../theme.dart';
import 'owner_shell_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final role = await AppRepository.getActiveRole();
    if (!mounted || role == null) return;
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
    if (!_formKey.currentState!.validate()) return;
    await AppRepository.setActiveRole(_student ? 'student' : 'owner');
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => _student
            ? const StudentShellScreen()
            : const OwnerShellScreen(),
      ),
    );
  }

  void _showForgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password reset is unavailable until a cloud account provider is configured.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20 * s, 10 * s, 20 * s, 20 * s),
            child: Column(
              children: [
                SizedBox(height: 8 * s),
                Icon(Icons.home_rounded, size: 62 * s, color: AppColors.navy),
                SizedBox(height: 2 * s),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.fredoka(
                      fontSize: 58 * s,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                    children: const [
                      TextSpan(text: 'Dorm', style: TextStyle(color: AppColors.blue)),
                      TextSpan(text: 'Hunt', style: TextStyle(color: AppColors.yellow)),
                    ],
                  ),
                ),
                Text(
                  'Walk to class. Live in comfort.',
                  style: bodyStyle(18 * s, weight: FontWeight.w900),
                ),
                SizedBox(height: 18 * s),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20 * s),
                    border: Border.all(color: AppColors.line, width: 2),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _roleTab('Student', _student, () => setState(() => _student = true), s),
                          Container(width: 2, height: 56 * s, color: AppColors.line),
                          _roleTab('Dorm Owner', !_student, () => setState(() => _student = false), s),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(14 * s, 14 * s, 14 * s, 16 * s),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 10 * s),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16 * s),
                                border: Border.all(color: const Color(0xFF4B5563), width: 1.8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Active Account',
                                            style: bodyStyle(16 * s,
                                                color: Colors.black54,
                                                weight: FontWeight.w800)),
                                        Text('Jeily Ann Merhan',
                                            style: bodyStyle(19 * s,
                                                weight: FontWeight.w900)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 16 * s, vertical: 3 * s),
                                    decoration: BoxDecoration(
                                      color: AppColors.blue,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _student ? 'Student' : 'Owner',
                                      style: bodyStyle(14 * s,
                                          color: Colors.white,
                                          weight: FontWeight.w900),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 14 * s),
                            _label('Email', s),
                            _emailField(s),
                            SizedBox(height: 12 * s),
                            _label('Password', s),
                            _passwordField(s),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _showForgotPassword,
                                child: Text(
                                  'Forgot password?',
                                  style: bodyStyle(13 * s,
                                      color: AppColors.blue,
                                      weight: FontWeight.w900),
                                ),
                              ),
                            ),
                            SizedBox(height: 8 * s),
                            SizedBox(
                              width: double.infinity,
                              height: 56 * s,
                              child: ElevatedButton(
                                onPressed: _signIn,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.red,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28 * s),
                                    side: const BorderSide(
                                        color: AppColors.line, width: 2),
                                  ),
                                ),
                                child: Row(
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
                ),
              ],
            ),
          ),
        ),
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
            color: selected ? AppColors.yellow : AppColors.fieldFill,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(label == 'Student' ? 18 * s : 0),
              topRight: Radius.circular(label == 'Dorm Owner' ? 18 * s : 0),
            ),
            border: const Border(
              bottom: BorderSide(color: AppColors.line, width: 2),
            ),
          ),
          child: Text(
            label,
            style: bodyStyle(18 * s,
                color: selected ? Colors.black : AppColors.blue,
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
            color: AppColors.darkBlue,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(double s) {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.fieldFill,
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
        borderSide: const BorderSide(color: AppColors.blue, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16 * s),
        borderSide: const BorderSide(color: AppColors.red, width: 1.8),
      ),
    );
  }
}
