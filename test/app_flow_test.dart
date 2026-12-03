import 'package:drift/native.dart';
import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/data/database/app_database.dart';
import 'package:expense_tracker/data/settings/settings_controller.dart';
import 'package:expense_tracker/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding leads into logging an expense', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final database = AppDatabase(executor: NativeDatabase.memory());
    await database.seedIfEmpty();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        databaseProvider.overrideWithValue(database),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await database.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ExpenseApp(),
      ),
    );
    await _until(tester, find.text('See where money goes'));

    await tester.tap(find.text('Next'));
    await _until(tester, find.text('Stay inside your budget'));
    await tester.tap(find.text('Next'));
    await _until(tester, find.text('Private on this phone'));
    await tester.tap(find.text('Start tracking'));
    await _until(tester, find.text('Add'));

    await tester.tap(find.byType(FloatingActionButton));
    await _until(tester, find.text('Save'));
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('0'));
    await tester.pump();
    await tester.tap(find.text('Food').last);
    await tester.pump();
    await tester.tap(find.text('Save'));
    await _until(tester, find.text('₹120.00'));

    expect(find.text('Save'), findsNothing);
    expect(find.textContaining('₹120.00'), findsWidgets);
    expect(find.text('Add'), findsOneWidget);
  });
}

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail(
    'Did not find $finder. Visible text: ${find.byType(Text).evaluate().map((element) => (element.widget as Text).data).join(' | ')}',
  );
}
