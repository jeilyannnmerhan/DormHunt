import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';
import 'owner_shell_screen.dart';
import 'student_shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _student = true;

  void _signIn() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => _student ? const StudentShellScreen() : const OwnerShellScreen(),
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
                            _textField(s),
                            SizedBox(height: 12 * s),
                            _label('Password', s),
                            _textField(s),
                            SizedBox(height: 26 * s),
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
                                    Text(
                                      'Sign in as ${_student ? 'Student' : 'Owner'}',
                                      style: bodyStyle(20 * s,
                                          color: Colors.white,
                                          weight: FontWeight.w900),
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

  Widget _textField(double s) {
    return Container(
      height: 52 * s,
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(16 * s),
        border: Border.all(color: const Color(0xFF4B5563), width: 1.8),
      ),
      child: const SizedBox.expand(),
    );
  }
}
