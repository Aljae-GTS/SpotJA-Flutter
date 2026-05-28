import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme.dart';
import 'register_screen.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) { _snack('Enter email & password'); return; }
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
    } on FirebaseAuthException catch (e) {
      _snack('Login failed: ${e.message}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logoAsset = isDark ? 'assets/images/spotja_logo_light.png'
                             : 'assets/images/spotja_logo_dark.png';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 56),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo — same as Android loginLogo ImageView 80dp
                Center(child: Image.asset(logoAsset, width: 80, height: 80, fit: BoxFit.contain)),
                const SizedBox(height: 10),
                const Text('SpotJA', textAlign: TextAlign.center,
                    style: TextStyle(color: kYellow, fontSize: 34, fontWeight: FontWeight.bold, letterSpacing: 2)),
                const SizedBox(height: 4),
                Text('Find local businesses near you', textAlign: TextAlign.center,
                    style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary, fontSize: 13)),
                const SizedBox(height: 44),

                Text('EMAIL', style: sectionLabel()),
                const SizedBox(height: 6),
                SizedBox(height: 52,
                  child: TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress,
                      decoration: spotjaInput(hint: 'you@example.com', isDark: isDark))),
                const SizedBox(height: 20),

                Text('PASSWORD', style: sectionLabel()),
                const SizedBox(height: 6),
                SizedBox(height: 52,
                  child: TextField(controller: _passwordCtrl, obscureText: true,
                      decoration: spotjaInput(hint: '••••••••', isDark: isDark))),
                const SizedBox(height: 28),

                SizedBox(height: 54,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
                        : const Text('Sign In'),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                  child: const Text("Don't have an account? Register",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kYellow, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
