import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/theme_mode_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(Map<String, Object> stored) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('sem preferência guardada segue o sistema', () async {
    final container = await _container({});
    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('a escolha manual fica guardada e é relida no arranque seguinte', () async {
    final first = await _container({});
    await first.read(themeModeProvider.notifier).set(ThemeMode.dark);
    expect(first.read(themeModeProvider), ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    expect(second.read(themeModeProvider), ThemeMode.dark);
  });

  test('valor guardado inválido volta ao sistema (caso de erro)', () async {
    final container = await _container({'theme_mode': 'sepia'});
    expect(container.read(themeModeProvider), ThemeMode.system);
  });
}
