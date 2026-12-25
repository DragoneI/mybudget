import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../theme.dart';

class VideoSplashScreen extends StatefulWidget {
  const VideoSplashScreen({
    super.key,
    required this.onFinished,
    this.assetPath = 'assets/icon/splash/mybudget_splash.mp4',
    this.maxDuration = const Duration(seconds: 4),
    this.fit = BoxFit.contain,
  });

  final VoidCallback onFinished;
  final String assetPath;
  final Duration maxDuration;
  final BoxFit fit;

  @override
  State<VideoSplashScreen> createState() => _VideoSplashScreenState();
}

class _VideoSplashScreenState extends State<VideoSplashScreen> {
  VideoPlayerController? _controller;
  Timer? _safetyTimer;
  bool _done = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _safetyTimer = Timer(widget.maxDuration, _finish);
    _initVideo();
  }

  Future<void> _initVideo() async {
    final controller = VideoPlayerController.asset(
      widget.assetPath,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;

    try {
      await controller.initialize();
      await controller.setVolume(0);
      controller.addListener(_onTick);
      if (!mounted) return;
      setState(() => _ready = true);
      await controller.play();
    } catch (_) {
      _finish();
    }
  }

  void _onTick() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    if (!c.value.isPlaying &&
        c.value.position >= c.value.duration &&
        c.value.duration > Duration.zero) {
      _finish();
    }
  }

  void _finish() {
    if (!mounted || _done) return;
    _done = true;
    _safetyTimer?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _safetyTimer?.cancel();
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final size = controller?.value.size;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready &&
              controller != null &&
              size != null &&
              size.width > 0 &&
              size.height > 0)
            Center(
              child: FittedBox(
                fit: widget.fit,
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
        ],
      ),
    );
  }
}