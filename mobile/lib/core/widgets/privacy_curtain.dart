import 'package:flutter/material.dart';

class PrivacyCurtain extends StatefulWidget {
  final Widget child;

  const PrivacyCurtain({super.key, required this.child});

  @override
  State<PrivacyCurtain> createState() => _PrivacyCurtainState();
}

class _PrivacyCurtainState extends State<PrivacyCurtain> with WidgetsBindingObserver {
  bool _isBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      // Inactive is when the app switcher is visible (iOS/Android)
      // Paused is when the app is fully in background
      _isBackgrounded = state == AppLifecycleState.inactive || 
                        state == AppLifecycleState.paused;
    });
    
    if (_isBackgrounded) {
      debugPrint('🛡️ PrivacyCurtain: App backgrounded, showing shield.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_isBackgrounded)
          Positioned.fill(
            child: Container(
              color: Colors.white, // Or a gradient matching the splash
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6C5CE7),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.access_time_rounded,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'نظام الحضور',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6C5CE7),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
