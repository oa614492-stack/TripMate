import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/theme/app_theme.dart';

void main() {
  test('light theme uses ocean blue and sunset amber', () {
    expect(AppTheme.light.colorScheme.primary, AppTheme.ocean);
    expect(AppTheme.light.colorScheme.secondary, AppTheme.sunset);
    expect(AppTheme.light.scaffoldBackgroundColor, AppTheme.daylight);
  });

  test('dark theme uses deep navy and sunset amber', () {
    expect(AppTheme.dark.brightness, Brightness.dark);
    expect(AppTheme.dark.colorScheme.secondary, AppTheme.sunset);
    expect(AppTheme.dark.scaffoldBackgroundColor, AppTheme.midnight);
  });
}
