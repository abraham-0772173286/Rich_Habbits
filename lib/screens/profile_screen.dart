import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../main.dart';
import 'notifications_screen.dart';
import '../services/alert_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String initials = (user.displayName?.isNotEmpty ?? false)
        ? user.displayName!.substring(0, 1).toUpperCase()
        : 'U';

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 38, 22, 90),
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: kBlueGradient),
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 45,
                  backgroundColor: isDark ? kNavyCard : Colors.white,
                  child: Text(
                    initials,
                    style: TextStyle(
                      color: isDark ? kBrightBlue : kDeepBlue,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                user.displayName ?? 'User',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: isDark ? kBrightBlue : kDeepBlue,
                  fontSize: 24,
                ),
              ),
              Text(
                user.email ?? '',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        _menuItem(
          context: context,
          emoji: '💵',
          leading: Image.asset(
            'assets/images/icons/currency.png',
            width: 26,
            height: 26,
          ),
          label: 'Currency',
          onTap: () => _showCurrencyDialog(context),
        ),
        _menuItem(
          context: context,
          emoji: '🔔',
          leading: Image.asset(
            'assets/images/icons/notification2.gif',
            width: 26,
            height: 26,
          ),
          label: 'Notifications',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NotificationsScreen(userId: userId),
            ),
          ),
        ),
        _menuItem(
          context: context,
          emoji: '🌗',
          leading: Image.asset(
            'assets/images/icons/appearance.png',
            width: 26,
            height: 26,
          ),
          label: 'Appearance',
          onTap: () => context.read<ThemeController>().toggleTheme(),
        ),
        _menuItem(
          context: context,
          emoji: '🔔',
          label: 'Test Notification',
          onTap: () {
             AlertService.instance.checkBudgetAlerts(userId, 'Food', 1000);
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Test notification sent!')));
          },
        ),
        _menuItem(
          context: context,
          emoji: '📧',
          label: 'Email Support',
          onTap: () => _launchEmail(),
        ),
        _menuItem(
          context: context,
          emoji: '💬',
          leading: Image.asset(
            'assets/images/icons/whatsapp.png',
            width: 26,
            height: 26,
          ),
          label: 'WhatsApp Support',
          onTap: () => _launchWhatsApp(),
        ),
        _menuItem(
          context: context,
          emoji: '🚪',
          leading: Image.asset(
            'assets/images/icons/signout.png',
            width: 26,
            height: 26,
          ),
          label: 'Sign out',
          color: kDanger,
          onTap: () => FirebaseAuth.instance.signOut(),
        ),
      ],
    );
  }

  void _showCurrencyDialog(BuildContext context) {
    final List<Map<String, String>> currencies = [
      {'code': 'UGX', 'name': 'Uganda Shilling', 'flag': '🇺🇬'},
      {'code': 'USD', 'name': 'US Dollar', 'flag': '🇺🇸'},
      {'code': 'KES', 'name': 'Kenya Shilling', 'flag': '🇰🇪'},
      {'code': 'TZS', 'name': 'Tanzania Shilling', 'flag': '🇹🇿'},
      {'code': 'RWF', 'name': 'Rwanda Franc', 'flag': '🇷🇼'},
      {'code': 'GBP', 'name': 'British Pound', 'flag': '🇬🇧'},
      {'code': 'EUR', 'name': 'Euro', 'flag': '🇪🇺'},
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Currency', style: TextStyle(fontWeight: FontWeight.w900)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: currencies.length,
            itemBuilder: (context, i) => ListTile(
              leading: Text(currencies[i]['flag']!, style: const TextStyle(fontSize: 20)),
              title: Text(currencies[i]['code']!, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(currencies[i]['name']!),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Currency changed to ${currencies[i]['code']}'))
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchEmail() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'support@richhabbits.com',
      query: 'subject=Support Request - RichHabbits',
    );
    if (await canLaunchUrl(emailLaunchUri)) {
      await launchUrl(emailLaunchUri);
    }
  }

  Future<void> _launchWhatsApp() async {
    const String phone = '256772173286';
    final Uri whatsappUri = Uri.parse("https://wa.me/$phone?text=Hello RichHabbits Support, I need help with...");
    if (await canLaunchUrl(whatsappUri)) {
      await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _menuItem({
    required BuildContext context,
    required String emoji,
    Widget? leading,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? kNavyCard.withOpacity(0.5) : Colors.white.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBrightBlue.withOpacity(0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: leading ?? Text(
          emoji,
          style: const TextStyle(fontSize: 22),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: color ?? (isDark ? Colors.white : kDeepBlue),
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: 22,
          color: kBrightBlue.withOpacity(0.5),
        ),
        onTap: onTap,
      ),
    );
  }
}
