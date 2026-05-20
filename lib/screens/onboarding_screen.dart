import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/pulse_button.dart';
import '../widgets/social_button.dart';
import 'auth_screen.dart';
import '../widgets/app_background.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _continueWithGoogle(BuildContext context) async {
    try {
      await AuthService.signInWithGoogle();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Google sign-in failed.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: <Widget>[
                const Spacer(),
                Image.asset(
                  'assets/images/app_logo.png',
                  width: 72,
                  height: 72,
                ),
                const SizedBox(height: 24),
                Text(
                  'RichHabbits',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your money. Your rules.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    _onbFeature(context, Icons.bolt_rounded, 'Quick log'),
                    const SizedBox(width: 24),
                    _onbFeature(context, Icons.pie_chart_rounded, 'Stats'),
                    const SizedBox(width: 24),
                    _onbFeature(context, Icons.warning_amber_rounded, 'Coach'),
                  ],
                ),
                const Spacer(),
                PulseButton(
                  label: 'Get started',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AuthScreen(isSignUp: true),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AuthScreen(isSignUp: false),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF2A2D38)
                          : const Color(0xFFE0E0E0),
                    ),
                  ),
                  child: const Text('Sign in'),
                ),
                const SizedBox(height: 12),
                SocialButton(
                  icon: Image.asset(
                    'assets/images/icons/Google.gif',
                    width: 22,
                    height: 22,
                  ),
                  label: 'Continue with Google',
                  onTap: () => _continueWithGoogle(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _onbFeature(BuildContext context, IconData icon, String label) {
    return Column(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: kTeal.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: kTeal, size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
