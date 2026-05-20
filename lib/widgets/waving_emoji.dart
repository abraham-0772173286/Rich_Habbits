import 'package:flutter/material.dart';

class WavingEmoji extends StatefulWidget {
  const WavingEmoji({super.key});

  @override
  State<WavingEmoji> createState() => _WavingEmojiState();
}

class _WavingEmojiState extends State<WavingEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: -0.1, end: 0.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _animation,
      child: const Text(
        '👋',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}
