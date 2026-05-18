import 'dart:math' as math;
import 'dart:developer';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:android_pip/android_pip.dart';
import 'package:android_pip/pip_widget.dart';

class RTSPPlayerScre extends StatefulWidget {
  const RTSPPlayerScre({Key? key, required this.rtspUrl}) : super(key: key);
  final String rtspUrl;

  @override
  State<RTSPPlayerScre> createState() => _RTSPPlayerScreState();
}

class _RTSPPlayerScreState extends State<RTSPPlayerScre>
    with SingleTickerProviderStateMixin {
  late VlcPlayerController _vlcViewController;
  late AndroidPIP pip;
  bool pipAvailable = false;
  final List<int> aspectRatio = [16, 9];
  bool isPlaying = true;
  bool _showControls = true;
  late AnimationController _controlsAnimController;
  late Animation<double> _controlsOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    pip = AndroidPIP();
    _controlsAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _controlsOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _controlsAnimController, curve: Curves.easeOut),
    );

    _vlcViewController = VlcPlayerController.network(
      widget.rtspUrl,
      hwAcc: HwAcc.auto,
      autoPlay: true,
      options: VlcPlayerOptions(
        advanced: VlcAdvancedOptions([
          '--rtsp-tcp',
          VlcAdvancedOptions.networkCaching(1500),
          VlcAdvancedOptions.liveCaching(500),
          VlcAdvancedOptions.clockSynchronization(0),
          '--no-overlay',
        ]),
      ),
    );
    _checkPipAvailability();

    // Auto-hide controls après 3 secondes
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showControls = false);
        _controlsAnimController.forward();
      }
    });
  }

  Future<void> _checkPipAvailability() async {
    final isAvailable = await AndroidPIP.isPipAvailable;
    setState(() {
      pipAvailable = isAvailable;
    });
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _vlcViewController.stop();
    _vlcViewController.dispose();
    _controlsAnimController.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (_showControls) {
        _controlsAnimController.reverse();
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && _showControls) {
            setState(() {
              _showControls = false;
              _controlsAnimController.forward();
            });
          }
        });
      } else {
        _controlsAnimController.forward();
      }
    });
  }

  void _togglePlayback() {
    HapticFeedback.lightImpact();
    if (isPlaying) {
      _vlcViewController.pause();
    } else {
      _vlcViewController.play();
    }
    setState(() {
      isPlaying = !isPlaying;
    });
  }

  void _refreshStream() {
    HapticFeedback.mediumImpact();
    _vlcViewController.stop();
    _vlcViewController.play();
  }

  @override
  Widget build(BuildContext context) {
    return PipWidget(
      onPipMaximised: () => log("Returned from PIP"),
      onPipExited: () => log("Exited PIP Mode"),
      onPipEntered: () => log("Entered PIP Mode"),
      pipChild: Container(
        color: Colors.black,
        child: Center(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 20,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: VlcPlayer(
                controller: _vlcViewController,
                aspectRatio: 16 / 9,
                placeholder: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00d4ff)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onTap: _toggleControls,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video plein écran
              SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.width * 9 / 16,
                    child: VlcPlayer(
                      controller: _vlcViewController,
                      aspectRatio: 16 / 9,
                      placeholder: Container(
                        color: Colors.black,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 50,
                                height: 50,
                                child: CircularProgressIndicator(
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    Color(0xFF00d4ff),
                                  ),
                                  strokeWidth: 3,
                                  backgroundColor: Colors.white.withOpacity(0.1),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Connexion au flux...',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 14,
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

              // Overlay gradient subtil
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                    stops: const [0.0, 0.15, 0.85, 1.0],
                  ),
                ),
              ),

              // Controls animés
              AnimatedBuilder(
                animation: _controlsAnimController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _showControls ? 1.0 : _controlsOpacity.value,
                    child: IgnorePointer(
                      ignoring: !_showControls,
                      child: child,
                    ),
                  );
                },
                child: SafeArea(
                  child: Column(
                    children: [
                      // AppBar custom
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_ios_new,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                Navigator.pop(context);
                              },
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SURVEILLANCE',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.6),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.rtspUrl.split('@').last.split('/').first,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            if (pipAvailable)
                              IconButton(
                                icon: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF00d4ff),
                                        Color(0xFF7b2cbf),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.picture_in_picture_alt_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  pip.enterPipMode(aspectRatio: aspectRatio);
                                },
                              ),
                          ],
                        ),
                      ),

                      const Spacer(),

                      // Controls centraux
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 20,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.black.withOpacity(0.1),
                              Colors.black.withOpacity(0.3),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Bouton Play/Pause
                                GestureDetector(
                                  onTap: _togglePlayback,
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF00d4ff),
                                          Color(0xFF7b2cbf),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF00d4ff)
                                              .withOpacity(0.4),
                                          blurRadius: 20,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                // Bouton Refresh
                                GestureDetector(
                                  onTap: _refreshStream,
                                  child: Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.2),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.refresh_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                // Indicateur Live
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isPlaying
                                        ? Colors.red.withOpacity(0.8)
                                        : Colors.grey.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 500),
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: isPlaying
                                              ? Colors.white
                                              : Colors.transparent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'LIVE',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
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

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
