import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'search_screen.dart';

class BusinessSplashScreen extends StatefulWidget {
  const BusinessSplashScreen({super.key});
  @override State<BusinessSplashScreen> createState() => _BusinessSplashScreenState();
}

class _BusinessSplashScreenState extends State<BusinessSplashScreen> {
  VideoPlayerController? _ctrl;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      _ctrl = VideoPlayerController.asset('assets/videos/business_splash.mp4');
      await _ctrl!.initialize();
      _ctrl!.addListener(() {
        if (_ctrl!.value.position >= _ctrl!.value.duration) _navigate();
      });
      setState(() {});
      _ctrl!.play();
    } catch (_) {
      Future.delayed(const Duration(milliseconds: 1800), _navigate);
    }
  }

  void _navigate() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SearchScreen()));
  }

  @override
  void dispose() { _ctrl?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _ctrl != null && _ctrl!.value.isInitialized
          ? SizedBox.expand(
              child: FittedBox(fit: BoxFit.cover,
                child: SizedBox(width: _ctrl!.value.size.width, height: _ctrl!.value.size.height,
                    child: VideoPlayer(_ctrl!))))
          : const Center(child: CircularProgressIndicator(color: Color(0xFFFFD600))),
    );
  }
}
