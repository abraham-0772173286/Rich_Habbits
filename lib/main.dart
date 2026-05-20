import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'screens/add_transaction_sheet.dart';
import 'screens/budget_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/stats_screen.dart';
import 'services/alert_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'widgets/app_background.dart';

// ─── Entry point ─────────────────────────────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AlertService.instance.init();
  final ThemeController themeController = ThemeController();
  await themeController.loadPreference();
  runApp(
    ChangeNotifierProvider<ThemeController>.value(
      value: themeController,
      child: const RichHabbitsApp(),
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

class RichHabbitsApp extends StatefulWidget {
  const RichHabbitsApp({super.key});

  @override
  State<RichHabbitsApp> createState() => _RichHabbitsAppState();
}

class _RichHabbitsAppState extends State<RichHabbitsApp> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.watch<ThemeController>().isDarkMode;

    final ThemeData light = ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(seedColor: kDeepBlue),
      scaffoldBackgroundColor: Colors.transparent, 
      useMaterial3: true,
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        titleTextStyle: TextStyle(color: kDeepBlue, fontSize: 22, fontWeight: FontWeight.w900),
        iconTheme: IconThemeData(color: kDeepBlue),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Colors.black87),
        bodyMedium: TextStyle(color: Colors.black),
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withOpacity(0.85),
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
        seedColor: kBrightBlue,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: Colors.transparent,
      useMaterial3: true,
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        titleTextStyle: TextStyle(color: kBrightBlue, fontSize: 22, fontWeight: FontWeight.w900),
      ),
      cardTheme: CardThemeData(
        color: kPanel.withOpacity(0.8),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: kLine, width: 0.8),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RichHabbits',
      theme: light,
      darkTheme: dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: _showSplash 
        ? SplashScreen(onComplete: () => setState(() => _showSplash = false))
        : const AuthGate(),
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
  late final PageController _pageController;
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    final String uid = FirebaseAuth.instance.currentUser!.uid;
    NotificationService.instance.initializeForUser(uid);
    _pages = [
      HomeScreen(userId: uid),
      StatsScreen(userId: uid),
      BudgetScreen(userId: uid),
      ProfileScreen(userId: uid),
    ];
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    
    final int selectedDestination = switch (_index) {
      0 => 0,
      1 => 1,
      2 => 3,
      _ => 4,
    };

    return Scaffold(
      body: AppBackground(
        child: PageView(
          controller: _pageController,
          onPageChanged: (int i) {
            setState(() {
              _index = i;
            });
          },
          children: _pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: kBlueGradient),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, -2))
          ],
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            labelTextStyle: WidgetStateProperty.all(
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
          child: NavigationBar(
            height: 68,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            indicatorColor: Colors.white.withOpacity(0.2),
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
              final int targetPage = v < 2 ? v : v - 1;
              _pageController.animateToPage(
                targetPage, 
                duration: const Duration(milliseconds: 300), 
                curve: Curves.easeInOut
              );
            },
            destinations: <NavigationDestination>[
              NavigationDestination(
                icon: Image.asset('assets/images/icons/home.png', width: 24, height: 24),
                selectedIcon: Image.asset('assets/images/icons/home.png', width: 24, height: 24),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined, color: Colors.white70),
                selectedIcon: Icon(Icons.bar_chart, color: Colors.white),
                label: 'Stats',
              ),
              NavigationDestination(
                icon: Image.asset('assets/images/icons/add.png', width: 24, height: 24),
                selectedIcon: Image.asset('assets/images/icons/add.png', width: 24, height: 24),
                label: 'Add',
              ),
              NavigationDestination(
                icon: Icon(Icons.wallet_outlined, color: Colors.white70),
                selectedIcon: Icon(Icons.wallet, color: Colors.white),
                label: 'Budget',
              ),
              NavigationDestination(
                icon: Image.asset('assets/images/icons/profile.png', width: 24, height: 24),
                selectedIcon: Image.asset('assets/images/icons/profile.png', width: 24, height: 24),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
