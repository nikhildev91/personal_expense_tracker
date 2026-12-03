import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/period/period.dart';
import 'app_settings.dart';

const themeModeKey = 'theme_mode';
const currencyCodeKey = 'currency_code';
const currencySymbolKey = 'currency_symbol';
const monthStartKey = 'month_start_day';
const onboardingKey = 'onboarding_done';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences is provided at startup.');
});

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => _read(ref.read(sharedPreferencesProvider));

  Future<void> setTheme(ThemeMode mode) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(themeModeKey, mode.name);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setCurrency({
    required String code,
    required String symbol,
  }) async {
    final nextCode = _clip(code.trim().toUpperCase(), 8);
    final nextSymbol = _clip(symbol.trim(), 4);
    if (nextCode.isEmpty || nextSymbol.isEmpty) return;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(currencyCodeKey, nextCode);
    await prefs.setString(currencySymbolKey, nextSymbol);
    state = state.copyWith(currencyCode: nextCode, currencySymbol: nextSymbol);
  }

  Future<void> setMonthStart(int day) async {
    final normalized = normalizeMonthStart(day);
    await ref.read(sharedPreferencesProvider).setInt(monthStartKey, normalized);
    state = state.copyWith(monthStartDay: normalized);
  }

  Future<void> completeOnboarding() async {
    await ref.read(sharedPreferencesProvider).setBool(onboardingKey, true);
    state = state.copyWith(onboardingDone: true);
  }

  String _clip(String value, int max) {
    if (value.length <= max) return value;
    return value.substring(0, max);
  }

  AppSettings _read(SharedPreferences prefs) {
    return AppSettings(
      themeMode: switch (prefs.getString(themeModeKey)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      currencyCode:
          prefs.getString(currencyCodeKey) ?? AppSettings.defaults.currencyCode,
      currencySymbol:
          prefs.getString(currencySymbolKey) ??
          AppSettings.defaults.currencySymbol,
      monthStartDay: normalizeMonthStart(
        prefs.getInt(monthStartKey) ?? AppSettings.defaults.monthStartDay,
      ),
      onboardingDone: prefs.getBool(onboardingKey) ?? false,
    );
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
