import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        image: const DecorationImage(
          image: NetworkImage('https://images.unsplash.com/photo-1513002749550-c59d786b8e6c?q=80&w=1000'),
          fit: BoxFit.cover,
          opacity: 0.2, // Low opacity to keep it subtle
        ),
      ),
      child: Container(
        color: isDark 
            ? Colors.black.withOpacity(0.7) 
            : Colors.white.withOpacity(0.4),
        child: child,
      ),
    );
  }
}
