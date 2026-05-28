import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../theme.dart';
import 'main_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl  = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _passwordCtrl  = TextEditingController();
  bool _loading = false;

  Future<void> _register() async {
    final firstName = _firstNameCtrl.text.trim();
    final lastName  = _lastNameCtrl.text.trim();
    final email     = _emailCtrl.text.trim();
    final password  = _passwordCtrl.text.trim();
    if (firstName.isEmpty || lastName.isEmpty || email.isEmpty || password.isEmpty) {
      _snack('Please fill all fields'); return;
    }
    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      final uid = cred.user?.uid;
      if (uid != null) {
        await FirebaseDatabase.instance.ref('Users/$uid').set({
          'firstName': firstName, 'lastName': lastName, 'email': email,
        });
      }
      if (!mounted) return;
      _snack('Account Created!');
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
    } on FirebaseAuthException catch (e) {
      _snack('Registration failed: ${e.message}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 40),
            Text('Create Account', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold,
                    color: isDark ? kTextPrimary : kLightText)),
            const SizedBox(height: 4),
            Text('Join SpotJA today', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: isDark ? kTextSecondary : kLightTextSecondary)),
            const SizedBox(height: 36),

            _label('FIRST NAME'), const SizedBox(height: 6),
            SizedBox(height: 52, child: TextField(controller: _firstNameCtrl,
                decoration: spotjaInput(hint: 'First name', isDark: isDark))),
            const SizedBox(height: 20),

            _label('LAST NAME'), const SizedBox(height: 6),
            SizedBox(height: 52, child: TextField(controller: _lastNameCtrl,
                decoration: spotjaInput(hint: 'Last name', isDark: isDark))),
            const SizedBox(height: 20),

            _label('EMAIL'), const SizedBox(height: 6),
            SizedBox(height: 52, child: TextField(controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: spotjaInput(hint: 'you@example.com', isDark: isDark))),
            const SizedBox(height: 20),

            _label('PASSWORD'), const SizedBox(height: 6),
            SizedBox(height: 52, child: TextField(controller: _passwordCtrl,
                obscureText: true,
                decoration: spotjaInput(hint: 'Min. 6 characters', isDark: isDark))),
            const SizedBox(height: 32),

            SizedBox(height: 54,
              child: ElevatedButton(
                onPressed: _loading ? null : _register,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
                    : const Text('Create Account'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _label(String t) => Text(t, style: sectionLabel());
}
