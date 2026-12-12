import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/app_repository.dart';
import '../services/supabase_config.dart';
import '../utils/validators.dart';
import '../theme.dart';
import 'forgot_password_screen.dart';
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
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final mobileController = TextEditingController();
    final passwordController = TextEditingController();
    final role = _student ? 'student' : 'owner';

    String? nameError;
    String? emailError;
    String? mobileError;
    String? passwordError;
    String? formError;
    var busy = false;
    var hidePassword = true;

    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> submit() async {
            final n = Validators.name(nameController.text);
            final e = Validators.email(emailController.text);
            final m = Validators.mobile(mobileController.text);
            final p = Validators.password(passwordController.text);
            setDialogState(() {
              nameError = n;
              emailError = e;
              mobileError = m;
              passwordError = p;
              formError = null;
            });
            if (n != null || e != null || m != null || p != null) return;

            setDialogState(() => busy = true);
            String? error;
            try {
              error = await AppRepository.registerAccount(
                role: role,
                name: nameController.text,
                email: emailController.text,
                mobile: mobileController.text,
                password: passwordController.text,
              );
            } catch (_) {
              error = 'Something went wrong. Please try again.';
            }
            if (!dialogContext.mounted) return;

            // null = created. "Account created..." = created, but the user must
            // confirm their email first. Anything else is a real error.
            if (error == null || error.startsWith('Account created')) {
              Navigator.of(dialogContext).pop(error ??
                  (AppRepository.isCloud
                      ? 'Account created. You can sign in now.'
                      : 'Local account created'));
            } else {
              setDialogState(() {
                busy = false;
                formError = error;
              });
            }
          }

          return AlertDialog(
            title: Text(AppRepository.isCloud
                ? 'Create account'
                : 'Create local account'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    enabled: !busy,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                        labelText: 'Name', errorText: nameError),
                  ),
                  TextField(
                    controller: emailController,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                        labelText: 'Email', errorText: emailError),
                  ),
                  TextField(
                    controller: mobileController,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    inputFormatters: Validators.phoneFormatters,
                    decoration: InputDecoration(
                        labelText: 'Mobile number', errorText: mobileError),
                  ),
                  TextField(
                    controller: passwordController,
                    enabled: !busy,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password (6+ characters)',
                      errorText: passwordError,
                      suffixIcon: IconButton(
                        icon: Icon(hidePassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () => setDialogState(
                            () => hidePassword = !hidePassword),
                      ),
                    ),
                  ),
                  if (formError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        formError!,
                        style: const TextStyle(
                            color: Colors.red, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: busy ? null : submit,
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create'),
              ),
            ],
          );
        },
      ),
    );

    if (message != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = scaleOf(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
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
                            _label('Email', s),
                            _emailField(s),
                            SizedBox(height: 12 * s),
                            _label('Password', s),
                            _passwordField(s),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                                    onPressed: _openForgotPassword,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Forgot password?',
                                        style: bodyStyle(13 * s,
                                            color: AppColors.blue,
                                            weight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: TextButton(
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                                    onPressed: _showRegistration,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Create account',
                                        style: bodyStyle(13 * s,
                                            color: AppColors.red,
                                            weight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                                    side: const BorderSide(
                                        color: AppColors.line, width: 2),
                                  ),
                                ),
                                child: _signingIn
                                    ? const SizedBox(
                                        width: 26,
                                        height: 26,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 3,
                                            color: Colors.white),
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
                ),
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
