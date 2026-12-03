import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const seed = Color(0xFF0F6E56);
  static const expense = Color(0xFFE15A4A);
  static const income = Color(0xFF1F8A4C);
  static const expenseDark = Color(0xFFFF8B7A);
  static const incomeDark = Color(0xFF3DDB8A);
}

Color expenseColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? AppColors.expenseDark
      : AppColors.expense;
}

Color incomeColor(Brightness brightness) {
  return brightness == Brightness.dark
      ? AppColors.incomeDark
      : AppColors.income;
}
