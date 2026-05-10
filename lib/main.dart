import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'screens/add_transaction_sheet.dart';
import 'screens/auth_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/stats_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

// ─── Entry point ─────────────────────────────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final ThemeController themeController = ThemeController();
  await themeController.loadPreference();
  runApp(
    ChangeNotifierProvider<ThemeController>.value(
      value: themeController,
      child: const SpendDifferentApp(),
    ),
  );
}

// ─── Theme controller ────────────────────────────────────────────────────────

class ThemeController extends ChangeNotifier {
  bool _isDarkMode = true;
  bool get isDarkMode => _isDarkMode;

  Future<void> loadPreference() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
  }
}

// ─── App root ────────────────────────────────────────────────────────────────

class SpendDifferentApp extends StatelessWidget {
  const SpendDifferentApp({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.watch<ThemeController>().isDarkMode;

    final ThemeData light = ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(seedColor: kTeal),
      scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      useMaterial3: true,
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Color(0xFFF5F6FA),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE8E8E8), width: 0.5),
        ),
      ),
    );

    final ThemeData dark = ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kTeal,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: kAppBg,
      useMaterial3: true,
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: kAppBg,
      ),
      cardTheme: CardThemeData(
        color: kPanel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kLine, width: 0.8),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpendDifferent',
      theme: light,
      darkTheme: dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const AuthGate(),
    );
  }
}

// ─── Auth gate ───────────────────────────────────────────────────────────────

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (BuildContext context, AsyncSnapshot<User?> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.hasData ? const MainShell() : const OnboardingScreen();
      },
    );
  }
}

// ─── Main shell ──────────────────────────────────────────────────────────────

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) NotificationService.instance.initializeForUser(uid);
  }

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    
    // FIX for performance: use IndexedStack to keep pages alive and prevent constant re-loading
    final List<Widget> pages = <Widget>[
      HomeScreen(userId: user.uid),
      StatsScreen(userId: user.uid),
      BudgetScreen(userId: user.uid),
      ProfileScreen(userId: user.uid),
    ];

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Logic for NavigationBar vs Index
    final int selectedDestination = switch (_index) {
      0 => 0,
      1 => 1,
      2 => 3,
      _ => 4,
    };

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: isDark ? kAppBg : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: selectedDestination,
        onDestinationSelected: (int v) {
          if (v == 2) {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => AddTransactionSheet(userId: user.uid),
            );
            return;
          }
          setState(() => _index = v < 2 ? v : v - 1);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: kTeal),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: kTeal),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            selectedIcon: Icon(Icons.add_box, color: kTeal),
            label: 'Add',
          ),
          NavigationDestination(
            icon: Icon(Icons.wallet_outlined),
            selectedIcon: Icon(Icons.wallet, color: kTeal),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person, color: kTeal),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
