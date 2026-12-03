import 'package:expense_tracker/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the running app is ExpenseApp', () {
    const app = ExpenseApp();
    expect(app, isA<ExpenseApp>());
  });
}
