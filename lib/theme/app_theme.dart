import 'package:flutter/material.dart';

const List<String> kCategories = <String>[
  'Food',
  'Transport',
  'Fun',
  'Shopping',
  'Rent',
  'Other',
];

const Map<String, IconData> kCategoryIcons = <String, IconData>{
  'Food': Icons.local_dining_outlined,
  'Transport': Icons.directions_bus_outlined,
  'Fun': Icons.celebration_outlined,
  'Shopping': Icons.shopping_bag_outlined,
  'Rent': Icons.home_work_outlined,
  'Other': Icons.category_outlined,
};

const Map<String, Color> kCategoryColors = <String, Color>{
  'Food': Color(0xFFFAEEDA),
  'Transport': Color(0xFFE6F1FB),
  'Fun': Color(0xFFFBEAF0),
  'Shopping': Color(0xFFEEEDFE),
  'Rent': Color(0xFFEAF3DE),
  'Other': Color(0xFFF1EFE8),
};

const Map<String, Color> kCategoryIconColors = <String, Color>{
  'Food': Color(0xFF854F0B),
  'Transport': Color(0xFF185FA5),
  'Fun': Color(0xFF993556),
  'Shopping': Color(0xFF3C3489),
  'Rent': Color(0xFF3B6D11),
  'Other': Color(0xFF5F5E5A),
};

const Map<String, String> kCategoryEmojis = <String, String>{
  'Food': '🍔',
  'Transport': '🚗',
  'Fun': '🎮',
  'Shopping': '🛍️',
  'Rent': '🏠',
  'Other': '📦',
};

const Map<String, String> kCategoryAssetIcons = <String, String>{
  'Food': 'assets/images/icons/food.png',
  'Shopping': 'assets/images/icons/shopping1.png',
  'Rent': 'assets/images/icons/rent.png',
};

const Color kNavyCard = Color(0xFF1a1a2e);
const Color kAppBg = Color(0xFF2C2D2A);
const Color kPanel = Color(0xFF20211F);
const Color kLine = Color(0xFF444541);
const Color kTeal = Color(0xFF1D9E75);
const Color kTealLight = Color(0xFF5DCAA5);
const Color kDanger = Color(0xFFE24B4A);
const Color kWarning = Color(0xFFEF9F27);

// New Vibrant Blue Theme Colors
const Color kDeepBlue = Color(0xFF3028D4);
const Color kBrightBlue = Color(0xFF00C6FF);
const List<Color> kBlueGradient = [Color(0xFF3028D4), Color(0xFF0072FF)];

Color getCategoryColor(String cat) {
  switch (cat) {
    case 'Food':
      return const Color(0xFF1D9E75);
    case 'Transport':
      return const Color(0xFF378ADD);
    case 'Fun':
      return const Color(0xFFD4537E);
    case 'Shopping':
      return const Color(0xFF7F77DD);
    case 'Rent':
      return const Color(0xFF639922);
    default:
      return const Color(0xFF888780);
  }
}
