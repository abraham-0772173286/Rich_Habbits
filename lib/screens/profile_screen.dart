import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../main.dart';
import 'notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    final String initials = (user.displayName?.isNotEmpty ?? false)
        ? user.displayName!.substring(0, 1).toUpperCase()
        : 'U';

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 38, 22, 90),
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              CircleAvatar(
                radius: 39,
                backgroundColor: kNavyCard,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                user.displayName ?? 'User',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                user.email ?? '',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: const Color(0xFFE1D7BB)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _menuItem(
          context: context,
          icon: Icons.attach_money_outlined,
          label: 'Currency — UGX',
          onTap: () {},
        ),
        _menuItem(
          context: context,
          icon: Icons.notifications_outlined,
          label: 'Notifications',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotificationsScreen(userId: userId),
            ),
          ),
        ),
        _menuItem(
          context: context,
          icon: Icons.dark_mode_outlined,
          label: 'Appearance',
          onTap: () => context.read<ThemeController>().toggleTheme(),
        ),
        _menuItem(
          context: context,
          icon: Icons.lock_outline_rounded,
          label: 'Privacy & security',
          onTap: () {},
        ),
        _menuItem(
          context: context,
          icon: Icons.file_download_outlined,
          label: 'Export data',
          onTap: () {},
        ),
        _menuItem(
          context: context,
          icon: Icons.help_outline_rounded,
          label: 'Help & support',
          onTap: () {},
        ),
        _menuItem(
          context: context,
          icon: Icons.logout_outlined,
          label: 'Sign out',
          color: kDanger,
          onTap: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }

  Widget _menuItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: kLine.withValues(alpha: 0.7))),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: color ?? const Color(0xFFE1D7BB), size: 20),
        title: Text(
          label,
          style: TextStyle(
            color: color ?? Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: 20,
          color: color ?? Colors.white70,
        ),
        onTap: onTap,
      ),
    );
  }
}
