class CategorySeed {
  const CategorySeed({
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.kind,
  });

  final String name;
  final String iconKey;
  final int colorValue;
  final String kind;
}

const defaultCategories = [
  CategorySeed(
    name: 'Food',
    iconKey: 'restaurant',
    colorValue: 0xFFE07A3D,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Groceries',
    iconKey: 'groceries',
    colorValue: 0xFF3D8B6E,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Transport',
    iconKey: 'transport',
    colorValue: 0xFF3D7EBF,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Shopping',
    iconKey: 'shopping',
    colorValue: 0xFFC45B8A,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Bills',
    iconKey: 'bills',
    colorValue: 0xFF7A6BB5,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Rent',
    iconKey: 'rent',
    colorValue: 0xFF5C6B7A,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Entertainment',
    iconKey: 'entertainment',
    colorValue: 0xFFD1546A,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Health',
    iconKey: 'health',
    colorValue: 0xFF2E9B8F,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Education',
    iconKey: 'education',
    colorValue: 0xFFC4922A,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Travel',
    iconKey: 'travel',
    colorValue: 0xFF3E7CB1,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Personal',
    iconKey: 'personal',
    colorValue: 0xFFB06A9A,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Other',
    iconKey: 'other',
    colorValue: 0xFF6E7781,
    kind: 'expense',
  ),
  CategorySeed(
    name: 'Salary',
    iconKey: 'salary',
    colorValue: 0xFF1F8A4C,
    kind: 'income',
  ),
  CategorySeed(
    name: 'Business',
    iconKey: 'business',
    colorValue: 0xFF0F6E56,
    kind: 'income',
  ),
  CategorySeed(
    name: 'Gift',
    iconKey: 'gift',
    colorValue: 0xFFC45B8A,
    kind: 'income',
  ),
  CategorySeed(
    name: 'Interest',
    iconKey: 'interest',
    colorValue: 0xFF2E9B8F,
    kind: 'income',
  ),
  CategorySeed(
    name: 'Other income',
    iconKey: 'savings',
    colorValue: 0xFF3D7EBF,
    kind: 'income',
  ),
];
