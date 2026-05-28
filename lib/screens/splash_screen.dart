import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      _controller = VideoPlayerController.asset('assets/videos/spotja_splash.mp4');
      await _controller!.initialize();
      _controller!.addListener(() {
        if (_controller!.value.position >= _controller!.value.duration) _navigate();
      });
      setState(() {});
      _controller!.play();
    } catch (_) {
      // No video asset — fall back to timed splash
      Future.delayed(const Duration(seconds: 2), _navigate);
    }
  }

  void _navigate() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const MainScreen()));
  }

  @override
  void dispose() { _controller?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _controller != null && _controller!.value.isInitialized
          ? SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            )
          : const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFD600)),
            ),
    );
  }
}
