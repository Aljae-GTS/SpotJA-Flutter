import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../main.dart';
import '../theme.dart';
import 'login_screen.dart';
import 'business_splash_screen.dart';
import 'add_business_screen.dart';
import 'manage_business_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _auth = FirebaseAuth.instance;
  String _firstName = 'User';

  @override
  void initState() {
    super.initState();
    _loadName();
    if (_auth.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goLogin());
    }
  }

  Future<void> _loadName() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final snap = await FirebaseDatabase.instance.ref('Users/$uid').get();
    if (!mounted) return;
    setState(() => _firstName = snap.child('firstName').value?.toString() ?? 'User');
  }

  void _goLogin() => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
  void _logout()  { _auth.signOut(); _goLogin(); }

  @override
  Widget build(BuildContext context) {
    final appState = SpotJAApp.of(context);
    final isDark   = appState?.isDark ?? true;
    final textC    = isDark ? kTextPrimary : kLightText;
    final subC     = isDark ? kTextSecondary : kLightTextSecondary;
    final secBg    = isDark ? kBtnSecBg : kLightBtnSecBg;
    final secText  = isDark ? kBtnSecText : kLightBtnSecText;
    final terText  = isDark ? kBtnTerText : kLightBtnTerText;
    final logoAsset= isDark ? 'assets/images/spotja_logo_light.png'
                            : 'assets/images/spotja_logo_dark.png';

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          // ── Top bar (matches activity_main top bar) ───────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
            child: Row(children: [
              Expanded(child: Text('SpotJA',
                  style: const TextStyle(color: kYellow, fontSize: 22,
                      fontWeight: FontWeight.bold, letterSpacing: 1.2))),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: () => appState?.toggleTheme(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kYellow, foregroundColor: kDark,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    elevation: 0,
                  ),
                  child: Text(isDark ? '☀ Light' : '🌙 Dark',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),

          // ── Center content ────────────────────────────────────────────────
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset(logoAsset, width: 130, height: 130, fit: BoxFit.contain),
              const SizedBox(height: 14),
              Text('Welcome, $_firstName!',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textC)),
              const SizedBox(height: 4),
              Text('What would you like to do today?',
                  style: TextStyle(fontSize: 13, color: subC)),
              const SizedBox(height: 36),

              _btn('🔍   Find Businesses', kYellow, kDark,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BusinessSplashScreen()))),
              const SizedBox(height: 12),
              _btn('＋   Create Business', secBg, secText,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBusinessScreen()))),
              const SizedBox(height: 12),
              _btn('⚙   Manage My Businesses', secBg, terText,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageBusinessScreen()))),
            ]),
          )),

          // ── Log out ───────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: _btn('Log Out', secBg, isDark ? const Color(0xFF444444) : const Color(0xFFAAAAAA), _logout),
          ),
        ]),
      ),
    );
  }

  Widget _btn(String label, Color bg, Color fg, VoidCallback onTap) => SizedBox(
    width: double.infinity, height: 56,
    child: ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: bg, foregroundColor: fg, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
      child: Text(label),
    ),
  );
}
