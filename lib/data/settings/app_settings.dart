import 'package:material_ui/material_ui.dart';

class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.currencyCode,
    required this.currencySymbol,
    required this.monthStartDay,
    required this.onboardingDone,
  });

  static const defaults = AppSettings(
    themeMode: ThemeMode.system,
    currencyCode: 'INR',
    currencySymbol: '₹',
    monthStartDay: 1,
    onboardingDone: false,
  );

  final ThemeMode themeMode;
  final String currencyCode;
  final String currencySymbol;
  final int monthStartDay;
  final bool onboardingDone;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? currencyCode,
    String? currencySymbol,
    int? monthStartDay,
    bool? onboardingDone,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      monthStartDay: monthStartDay ?? this.monthStartDay,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }
}
