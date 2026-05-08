import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

const List<String> kCategories = <String>[
  'Food',
  'Transport',
  'Fun',
  'Shopping',
  'Rent',
  'Other',
];

const Map<String, IconData> kCategoryIcons = <String, IconData>{
  'Food': Icons.restaurant,
  'Transport': Icons.directions_bus_filled,
  'Fun': Icons.sports_esports,
  'Shopping': Icons.shopping_bag,
  'Rent': Icons.home_work,
  'Other': Icons.widgets,
};

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initializeForUser(String userId) async {
    if (!_initialized) {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'budget_alerts',
        'Budget alerts',
        description: 'Alerts when budget is almost reached',
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
      await _localNotifications.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final RemoteNotification? notification = message.notification;
        if (notification == null) {
          return;
        }
        await _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'budget_alerts',
              'Budget alerts',
              channelDescription: 'Alerts when budget is almost reached',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      });
      _initialized = true;
    }

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    final String? token = await _messaging.getToken();
    if (token != null) {
      await FirebaseFirestore.instance.collection('users').doc(userId).set(
        <String, dynamic>{
          'fcmTokens': FieldValue.arrayUnion(<String>[token]),
        },
        SetOptions(merge: true),
      );
    }
    _messaging.onTokenRefresh.listen((String nextToken) async {
      await FirebaseFirestore.instance.collection('users').doc(userId).set(
        <String, dynamic>{
          'fcmTokens': FieldValue.arrayUnion(<String>[nextToken]),
        },
        SetOptions(merge: true),
      );
    });
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final ThemeController themeController = ThemeController();
  await themeController.loadPreference();
  runApp(
    ChangeNotifierProvider<ThemeController>.value(
      value: themeController,
      child: const SmartBudgetApp(),
    ),
  );
}

class ThemeController extends ChangeNotifier {
  bool _isDarkMode = true;

  bool get isDarkMode => _isDarkMode;

  Future<void> loadPreference() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    _isDarkMode = preferences.getBool('isDarkMode') ?? true;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setBool('isDarkMode', _isDarkMode);
  }
}

class SmartBudgetApp extends StatelessWidget {
  const SmartBudgetApp({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.watch<ThemeController>().isDarkMode;
    final ThemeData lightTheme = ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3028D4)),
      scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: const CardThemeData(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );
    final ThemeData darkTheme = ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF3028D4),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF121418),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF22252B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SpendDifferent',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const AuthGate(),
    );
  }
}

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
        if (snapshot.hasData) {
          return const MainShell();
        }
        return const OnboardingScreen();
      },
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: <Widget>[
              const Spacer(),
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'SpendDifferent',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your money. Your rules.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const Spacer(),
              const GlowButton(
                label: 'Get started',
                icon: Icons.flash_on,
                onTapPushAuth: true,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AuthScreen(isSignUp: false),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text('Sign in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GlowButton extends StatefulWidget {
  const GlowButton({
    required this.label,
    required this.icon,
    required this.onTapPushAuth,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool onTapPushAuth;

  @override
  State<GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<GlowButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) {
        final double glow = 6 + (12 * _controller.value);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.35),
                blurRadius: glow,
                spreadRadius: 1,
              ),
            ],
          ),
          child: ElevatedButton.icon(
            icon: Icon(widget.icon),
            onPressed: () {
              if (!widget.onTapPushAuth) {
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AuthScreen(isSignUp: true),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            label: Text(widget.label),
          ),
        );
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.isSignUp, super.key});

  final bool isSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  bool _loading = false;
  late bool _isSignUp;

  @override
  void initState() {
    _isSignUp = widget.isSignUp;
    super.initState();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        final UserCredential credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await credential.user?.updateDisplayName(_nameController.text.trim());
        await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .set(<String, dynamic>{
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'currency': 'UGX',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Authentication failed.')),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isSignUp ? 'Create account' : 'Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: <Widget>[
              if (_isSignUp) ...<Widget>[
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (String? value) => (value == null || value.isEmpty)
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (String? value) =>
                    (value == null || !value.contains('@'))
                        ? 'Enter a valid email'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (String? value) => (value == null || value.length < 6)
                    ? 'At least 6 characters'
                    : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isSignUp ? 'Sign up' : 'Sign in'),
              ),
              TextButton(
                onPressed: () => setState(() => _isSignUp = !_isSignUp),
                child: Text(
                  _isSignUp
                      ? 'Already have an account? Sign in'
                      : 'Need an account? Sign up',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      NotificationService.instance.initializeForUser(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    final List<Widget> pages = <Widget>[
      HomeScreen(userId: user.uid),
      StatsScreen(userId: user.uid),
      BudgetScreen(userId: user.uid),
      ProfileScreen(userId: user.uid),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(<String>['Home', 'Stats', 'Budget', 'Profile'][_index]),
        elevation: 0,
        actions: <Widget>[
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NotificationsScreen(userId: user.uid),
                ),
              );
            },
            icon: const Icon(Icons.notifications_active_outlined),
          ),
        ],
      ),
      body: pages[_index],
      floatingActionButton: _index != 3
          ? FloatingActionButton.extended(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => AddTransactionSheet(userId: user.uid),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        height: 72,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: _index,
        onDestinationSelected: (int value) => setState(() => _index = value),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final Stream<QuerySnapshot<Map<String, dynamic>>> transactionStream = firestore
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .orderBy('dateTime', descending: true)
        .snapshots();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: transactionStream,
      builder: (BuildContext context,
          AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
            snapshot.data!.docs;
        final double totalIncome = docs
            .where((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                (doc.data()['type'] as String?) == 'income')
            .fold<double>(0, (double p, doc) => p + _asDouble(doc.data()['amount']));
        final double totalSpent = docs
            .where((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                (doc.data()['type'] as String?) == 'expense')
            .fold<double>(0, (double p, doc) => p + _asDouble(doc.data()['amount']));
        final double saved = totalIncome - totalSpent;
        final DateTime now = DateTime.now();
        final List<QueryDocumentSnapshot<Map<String, dynamic>>> todayExpenses = docs
            .where((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          if ((doc.data()['type'] as String?) != 'expense') {
            return false;
          }
          final Timestamp? ts = doc.data()['dateTime'] as Timestamp?;
          if (ts == null) {
            return false;
          }
          final DateTime date = ts.toDate();
          return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
        }).toList();
        final double todaySpend = todayExpenses.fold<double>(
          0,
          (double p, QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              p + _asDouble(doc.data()['amount']),
        );
        final int daysLeft = DateUtils.getDaysInMonth(now.year, now.month) - now.day;

        final List<QueryDocumentSnapshot<Map<String, dynamic>>> recent =
            docs.take(8).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                    Theme.of(context).colorScheme.primaryContainer,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Total balance',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currency(saved),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _metricPill(
                        context,
                        'Income',
                        _currency(totalIncome),
                        Colors.green,
                      ),
                      const SizedBox(width: 10),
                      _metricPill(
                        context,
                        'Spent',
                        _currency(totalSpent),
                        Colors.redAccent,
                      ),
                      const SizedBox(width: 10),
                      _metricPill(
                        context,
                        'Saved',
                        _currency(saved),
                        Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Quick actions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        _quickActionChip(
                          context: context,
                          icon: Icons.arrow_upward_rounded,
                          label: 'Expense',
                          onTap: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => AddTransactionSheet(userId: userId),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _quickActionChip(
                          context: context,
                          icon: Icons.arrow_downward_rounded,
                          label: 'Income',
                          onTap: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => AddTransactionSheet(userId: userId),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _quickActionChip(
                          context: context,
                          icon: Icons.pie_chart_outline_rounded,
                          label: 'Coach',
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SpendingSimulatorScreen(
                                  initialDailySpend: todaySpend <= 0 ? 10000 : todaySpend,
                                  initialBalanceLeft: saved <= 0 ? 20000 : saved,
                                  initialDaysLeft: daysLeft <= 0 ? 1 : daysLeft,
                                  todayExpenses: todayExpenses
                                      .take(5)
                                      .map((QueryDocumentSnapshot<Map<String, dynamic>> e) =>
                                          e.data())
                                      .toList(),
                                  monthlySpent: totalSpent,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Recent transactions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '${recent.length} items',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (recent.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No transactions yet. Tap Add to start.'),
                ),
              ),
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in recent)
              TransactionTile(data: doc.data()),
          ],
        );
      },
    );
  }
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({required this.userId, super.key});

  final String userId;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late int _month;

  @override
  void initState() {
    _month = DateTime.now().month;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: firestore
          .collection('users')
          .doc(widget.userId)
          .collection('transactions')
          .orderBy('dateTime', descending: true)
          .snapshots(),
      builder: (BuildContext context,
          AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final List<Map<String, dynamic>> list =
            snapshot.data!.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
          return d.data();
        }).toList();
        final List<Map<String, dynamic>> selected = list.where((Map<String, dynamic> t) {
          final Timestamp? timestamp = t['dateTime'] as Timestamp?;
          if (timestamp == null) {
            return false;
          }
          return timestamp.toDate().month == _month;
        }).toList();

        final double income = selected
            .where((Map<String, dynamic> t) => t['type'] == 'income')
            .fold<double>(0, (double p, t) => p + _asDouble(t['amount']));
        final double spent = selected
            .where((Map<String, dynamic> t) => t['type'] == 'expense')
            .fold<double>(0, (double p, t) => p + _asDouble(t['amount']));

        final Map<String, double> byCategory = <String, double>{};
        for (final Map<String, dynamic> transaction in selected) {
          if (transaction['type'] != 'expense') {
            continue;
          }
          final String category = (transaction['category'] as String?) ?? 'Other';
          byCategory[category] =
              (byCategory[category] ?? 0) + _asDouble(transaction['amount']);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List<Widget>.generate(12, (int index) {
                  final int month = index + 1;
                  final String label = DateFormat('MMM').format(DateTime(2026, month));
                  final bool selectedMonth = month == _month;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: selectedMonth,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _month = month),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: _statCard(
                    context: context,
                    title: 'Total income',
                    value: _currency(income),
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    context: context,
                    title: 'Total spent',
                    value: _currency(spent),
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (byCategory.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No expense data for this month yet.'),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    height: 250,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 48,
                        sections:
                            byCategory.entries.map((MapEntry<String, double> entry) {
                          final Color color = _categoryColor(entry.key);
                          return PieChartSectionData(
                            value: entry.value,
                            color: color,
                            title: entry.key,
                            radius: 74,
                            titleStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final CollectionReference<Map<String, dynamic>> budgetCollection = firestore
        .collection('users')
        .doc(userId)
        .collection('budgetLimits');
    final CollectionReference<Map<String, dynamic>> transactionCollection = firestore
        .collection('users')
        .doc(userId)
        .collection('transactions');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: budgetCollection.snapshots(),
      builder: (BuildContext context,
          AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> budgetSnapshot) {
        if (!budgetSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final Map<String, double> budgets = <String, double>{};
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in budgetSnapshot.data!.docs) {
          budgets[doc.id] = _asDouble(doc.data()['limit']);
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: transactionCollection.snapshots(),
          builder: (BuildContext context,
              AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> txSnapshot) {
            if (!txSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final List<Map<String, dynamic>> transactions = txSnapshot.data!.docs
                .map((QueryDocumentSnapshot<Map<String, dynamic>> e) => e.data())
                .toList();
            final Map<String, double> spentByCategory = <String, double>{};
            for (final String category in kCategories) {
              spentByCategory[category] = 0;
            }
            for (final Map<String, dynamic> tx in transactions) {
              if (tx['type'] != 'expense') {
                continue;
              }
              final String category = tx['category'] as String? ?? 'Other';
              spentByCategory[category] =
                  (spentByCategory[category] ?? 0) + _asDouble(tx['amount']);
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  'Budget limits',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Set monthly caps and track progress by category',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                for (final String category in kCategories)
                  _budgetCard(
                    context: context,
                    userId: userId,
                    category: category,
                    limit: budgets[category] ?? 0,
                    spent: spentByCategory[category] ?? 0,
                    onSave: (double value) async {
                      await budgetCollection
                          .doc(category)
                          .set(<String, dynamic>{'limit': value});
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final User user = FirebaseAuth.instance.currentUser!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: <Color>[
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.85),
                Theme.of(context).colorScheme.primaryContainer,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                    (user.displayName?.isNotEmpty ?? false)
                        ? user.displayName!.substring(0, 1).toUpperCase()
                        : 'U',
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      user.displayName ?? 'User',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      user.email ?? '',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: <Widget>[
              SwitchListTile(
                title: const Text('Light / Dark mode'),
                value: context.watch<ThemeController>().isDarkMode,
                onChanged: (_) => context.read<ThemeController>().toggleTheme(),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notifications'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => NotificationsScreen(userId: userId),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Sign out'),
                onTap: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({required this.userId, super.key});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot<Map<String, dynamic>>> stream = FirebaseFirestore
        .instance
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (BuildContext context,
            AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
              snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No notifications yet.'));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, int index) {
              final Map<String, dynamic> data = docs[index].data();
              final Timestamp? timestamp = data['createdAt'] as Timestamp?;
              return ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notification_important_outlined, size: 18),
                ),
                title: Text(data['title'] as String? ?? 'Alert'),
                subtitle: Text(
                  '${data['body'] ?? ''}\n${timestamp == null ? '' : DateFormat('MMM d, h:mm a').format(timestamp.toDate())}',
                ),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}

class SpendingSimulatorScreen extends StatefulWidget {
  const SpendingSimulatorScreen({
    required this.initialDailySpend,
    required this.initialBalanceLeft,
    required this.initialDaysLeft,
    required this.todayExpenses,
    required this.monthlySpent,
    super.key,
  });

  final double initialDailySpend;
  final double initialBalanceLeft;
  final int initialDaysLeft;
  final List<Map<String, dynamic>> todayExpenses;
  final double monthlySpent;

  @override
  State<SpendingSimulatorScreen> createState() => _SpendingSimulatorScreenState();
}

class _SpendingSimulatorScreenState extends State<SpendingSimulatorScreen> {
  late double _dailySpend;
  late double _balanceLeft;
  late double _daysLeft;

  @override
  void initState() {
    _dailySpend = widget.initialDailySpend.clamp(1000, 500000);
    _balanceLeft = widget.initialBalanceLeft.clamp(0, 10000000);
    _daysLeft = widget.initialDaysLeft.toDouble().clamp(1, 31);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final double projected = _dailySpend * _daysLeft;
    final double burnRate = _balanceLeft <= 0
        ? 100
        : (projected / _balanceLeft * 100).clamp(0, 100).toDouble();
    final _RiskLevel risk = _computeRisk(projected, _balanceLeft);
    final int willLastDays =
        _dailySpend <= 0 ? 0 : (_balanceLeft / _dailySpend).floor().clamp(0, 365);

    return Scaffold(
      appBar: AppBar(title: const Text('Spending simulator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: risk.bgColor,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(risk.icon, color: risk.color),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            risk.headline,
                            style: TextStyle(
                              color: risk.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _simMetric(
                          context: context,
                          label: 'Balance left',
                          value: _currency(_balanceLeft),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _simMetric(
                          context: context,
                          label: 'Days it will last',
                          value: '$willLastDays',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Monthly burn rate', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: burnRate / 100,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(10),
                    color: risk.color,
                    backgroundColor: Colors.grey.withValues(alpha: 0.2),
                  ),
                  const SizedBox(height: 6),
                  Text('${burnRate.toStringAsFixed(0)}%'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Spending simulator',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Drag sliders to see risk level in real time',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  _simSlider(
                    context: context,
                    label: 'Daily spend',
                    value: _dailySpend,
                    min: 1000,
                    max: 500000,
                    onChanged: (double value) => setState(() => _dailySpend = value),
                  ),
                  _simSlider(
                    context: context,
                    label: 'Balance left',
                    value: _balanceLeft,
                    min: 0,
                    max: 10000000,
                    onChanged: (double value) => setState(() => _balanceLeft = value),
                  ),
                  _simSlider(
                    context: context,
                    label: 'Days in month left',
                    value: _daysLeft,
                    min: 1,
                    max: 31,
                    isCurrency: false,
                    onChanged: (double value) => setState(() => _daysLeft = value),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    child: Text(
                      'Projected spend this period: ${_currency(projected)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Alert levels', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _alertLegend('Safe - money lasts the month', Colors.green),
                  _alertLegend('Warning - running low, slow down', Colors.orange),
                  _alertLegend('Danger - reduce spend now', Colors.redAccent),
                  _alertLegend('Broke mode - urgent action needed', Colors.pinkAccent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Quick scenarios', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _scenarioButton(
                  context: context,
                  label: 'Living frugal',
                  onTap: () => setState(() {
                    _dailySpend = 8000;
                    _daysLeft = 22;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _scenarioButton(
                  context: context,
                  label: 'Average',
                  onTap: () => setState(() {
                    _dailySpend = 22000;
                    _daysLeft = 22;
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _scenarioButton(
                  context: context,
                  label: 'Splurge',
                  onTap: () => setState(() {
                    _dailySpend = 60000;
                    _daysLeft = 22;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Today\'s spending',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (widget.todayExpenses.isEmpty)
                    const Text('No expenses added today yet.')
                  else
                    for (final Map<String, dynamic> item in widget.todayExpenses)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(item['place'] as String? ?? 'Unknown'),
                            ),
                            Text(
                              '-${_currency(_asDouble(item['amount']))}',
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  const Divider(height: 18),
                  Text(
                    'Coach says',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(_coachAdvice(risk, widget.monthlySpent)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({required this.userId, super.key});

  final String userId;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final GlobalKey<FormState> _key = GlobalKey<FormState>();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _place = TextEditingController();
  final TextEditingController _note = TextEditingController();
  String _type = 'expense';
  String _category = 'Food';
  DateTime _selectedDateTime = DateTime.now();
  bool _loading = false;

  @override
  void dispose() {
    _amount.dispose();
    _place.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      initialDate: _selectedDateTime,
    );
    if (date == null || !mounted) {
      return;
    }
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (time == null) {
      return;
    }
    setState(() {
      _selectedDateTime =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _saveTransaction() async {
    if (!_key.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    final FirebaseFirestore firestore = FirebaseFirestore.instance;
    final double amount = double.parse(_amount.text.trim());

    await firestore
        .collection('users')
        .doc(widget.userId)
        .collection('transactions')
        .add(<String, dynamic>{
      'amount': amount,
      'type': _type,
      'category': _category,
      'place': _place.text.trim(),
      'note': _note.text.trim(),
      'dateTime': Timestamp.fromDate(_selectedDateTime),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _key,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Add transaction',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const <ButtonSegment<String>>[
                  ButtonSegment<String>(
                    value: 'expense',
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment<String>(
                    value: 'income',
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                ],
                selected: <String>{_type},
                onSelectionChanged: (Set<String> value) =>
                    setState(() => _type = value.first),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _amount,
                decoration: const InputDecoration(labelText: 'Amount (UGX)'),
                keyboardType: TextInputType.number,
                validator: (String? value) {
                  final double? parsed = double.tryParse(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Enter valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: kCategories
                    .map((String e) => DropdownMenuItem<String>(
                          value: e,
                          child: Text(e),
                        ))
                    .toList(),
                onChanged: (String? value) => setState(() {
                  _category = value ?? 'Other';
                }),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _place,
                decoration: const InputDecoration(labelText: 'Place'),
                validator: (String? value) =>
                    (value == null || value.isEmpty) ? 'Place is required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 10),
              ListTile(
                title: const Text('Date & time'),
                subtitle:
                    Text(DateFormat('EEE, d MMM y • h:mm a').format(_selectedDateTime)),
                trailing: const Icon(Icons.calendar_month),
                onTap: _pickDateTime,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loading ? null : _saveTransaction,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save transaction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({required this.data, super.key});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final String category = (data['category'] as String?) ?? 'Other';
    final bool isExpense = data['type'] == 'expense';
    final Timestamp? timestamp = data['dateTime'] as Timestamp?;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(kCategoryIcons[category] ?? Icons.wallet),
        ),
        title: Text(data['place'] as String? ?? 'Unknown place'),
        subtitle: Text(
          '${timestamp == null ? '' : DateFormat('h:mma • EEE, d MMM').format(timestamp.toDate())}\n$category',
        ),
        isThreeLine: true,
        trailing: Text(
          '${isExpense ? '-' : '+'}${_currency(_asDouble(data['amount']))}',
          style: TextStyle(
            color: isExpense ? Colors.redAccent : Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

Widget _metricPill(
  BuildContext context,
  String title,
  String value,
  Color color,
) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.black.withValues(
          alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.05,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _quickActionChip({
  required BuildContext context,
  required IconData icon,
  required String label,
  VoidCallback? onTap,
}) {
  return Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 18),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _simMetric({
  required BuildContext context,
  required String label,
  required String value,
}) {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    ),
  );
}

Widget _simSlider({
  required BuildContext context,
  required String label,
  required double value,
  required double min,
  required double max,
  required ValueChanged<double> onChanged,
  bool isCurrency = true,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label),
            Text(
              isCurrency ? _currency(value) : value.round().toString(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

Widget _alertLegend(String text, Color color) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: <Widget>[
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: color))),
      ],
    ),
  );
}

Widget _scenarioButton({
  required BuildContext context,
  required String label,
  required VoidCallback onTap,
}) {
  return OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(vertical: 12),
    ),
    child: Text(label),
  );
}

_RiskLevel _computeRisk(double projected, double balanceLeft) {
  if (balanceLeft <= 0 || projected > balanceLeft * 1.4) {
    return const _RiskLevel(
      'Broke mode - you are almost going broke',
      Colors.pinkAccent,
      Color(0x33FF4081),
      Icons.warning_amber_rounded,
    );
  }
  if (projected > balanceLeft) {
    return const _RiskLevel(
      'Danger - reduce spend immediately',
      Colors.redAccent,
      Color(0x33FF5252),
      Icons.error_outline,
    );
  }
  if (projected > balanceLeft * 0.75) {
    return const _RiskLevel(
      'Warning - burning through cash fast',
      Colors.orange,
      Color(0x33FFAB40),
      Icons.report_gmailerrorred_rounded,
    );
  }
  return const _RiskLevel(
    'Safe - money should last this month',
    Colors.green,
    Color(0x3324D16F),
    Icons.check_circle_outline,
  );
}

String _coachAdvice(_RiskLevel risk, double monthlySpent) {
  if (risk.color == Colors.pinkAccent) {
    return 'Cut non-essential spending now and prioritize essentials only for the rest of the month.';
  }
  if (risk.color == Colors.redAccent) {
    return 'You are likely to run out of money. Reduce daily spend by at least 35% starting today.';
  }
  if (risk.color == Colors.orange) {
    return 'Try cutting your biggest spend category by 20-30% to stay on track.';
  }
  if (monthlySpent > 0) {
    return 'Good pace. Keep tracking expenses daily and avoid sudden large purchases.';
  }
  return 'Add more transactions so coaching becomes more accurate.';
}

class _RiskLevel {
  const _RiskLevel(this.headline, this.color, this.bgColor, this.icon);

  final String headline;
  final Color color;
  final Color bgColor;
  final IconData icon;
}

Widget _statCard({
  required BuildContext context,
  required String title,
  required String value,
  required Color color,
}) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title),
          const SizedBox(height: 5),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    ),
  );
}

Widget _budgetCard({
  required BuildContext context,
  required String userId,
  required String category,
  required double limit,
  required double spent,
  required ValueChanged<double> onSave,
}) {
  final double ratio = limit <= 0 ? 0 : (spent / limit).clamp(0, 1);
  final TextEditingController controller =
      TextEditingController(text: limit == 0 ? '' : limit.toStringAsFixed(0));
  final Color barColor = ratio >= 1
      ? Colors.red
      : ratio >= 0.8
          ? Colors.orange
          : Colors.teal;

  return Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(kCategoryIcons[category]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text('${_currency(spent)} / ${_currency(limit)}'),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            borderRadius: BorderRadius.circular(12),
            color: barColor,
            backgroundColor: Colors.grey.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Set limit',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final double? parsed = double.tryParse(controller.text.trim());
                  onSave(parsed ?? 0);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

double _asDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return 0;
}

String _currency(double amount) {
  return NumberFormat.compactCurrency(
    decimalDigits: 1,
    symbol: 'UGX ',
  ).format(amount);
}

Color _categoryColor(String category) {
  switch (category) {
    case 'Food':
      return const Color(0xFF00C853);
    case 'Transport':
      return const Color(0xFF00B8D4);
    case 'Fun':
      return const Color(0xFFFFAB00);
    case 'Shopping':
      return const Color(0xFFFF5252);
    case 'Rent':
      return const Color(0xFF7C4DFF);
    default:
      return const Color(0xFF607D8B);
  }
}
