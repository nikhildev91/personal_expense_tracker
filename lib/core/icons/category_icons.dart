import 'package:material_ui/material_ui.dart';

const categoryIcons = <String, IconData>{
  'restaurant': Icons.restaurant_rounded,
  'groceries': Icons.shopping_basket_rounded,
  'transport': Icons.directions_bus_rounded,
  'shopping': Icons.shopping_bag_rounded,
  'bills': Icons.receipt_long_rounded,
  'rent': Icons.home_rounded,
  'entertainment': Icons.movie_rounded,
  'health': Icons.medical_services_rounded,
  'education': Icons.school_rounded,
  'travel': Icons.flight_rounded,
  'personal': Icons.spa_rounded,
  'other': Icons.category_rounded,
  'salary': Icons.payments_rounded,
  'business': Icons.storefront_rounded,
  'gift': Icons.card_giftcard_rounded,
  'interest': Icons.trending_up_rounded,
  'savings': Icons.savings_rounded,
  'cafe': Icons.local_cafe_rounded,
  'car': Icons.directions_car_rounded,
  'pets': Icons.pets_rounded,
  'games': Icons.sports_esports_rounded,
  'fitness': Icons.fitness_center_rounded,
  'phone': Icons.phone_android_rounded,
  'bolt': Icons.bolt_rounded,
  'work': Icons.work_rounded,
};

const categoryPalette = <int>[
  0xFFE07A3D,
  0xFF3D8B6E,
  0xFF3D7EBF,
  0xFFC45B8A,
  0xFF7A6BB5,
  0xFF5C6B7A,
  0xFFD1546A,
  0xFF2E9B8F,
  0xFFC4922A,
  0xFF3E7CB1,
  0xFFB06A9A,
  0xFF6E7781,
  0xFF1F8A4C,
  0xFF0078F6,
];

IconData categoryIcon(String key) =>
    categoryIcons[key] ?? Icons.category_rounded;

Color colorFromValue(int value) {
  return Color.fromARGB(
    (value >> 24) & 0xFF,
    (value >> 16) & 0xFF,
    (value >> 8) & 0xFF,
    value & 0xFF,
  );
}
