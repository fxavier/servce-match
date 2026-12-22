import '../test/widget_helpers/screen_fixtures.dart';
import 'golden_harness.dart';

/// Goldens dos ecrãs principais na matriz completa (claro/escuro ×
/// 360×640/412×915 × texto 1x/2x).
void main() {
  for (final screen in mainScreens) {
    goldenMatrix(
      screen.name,
      screen.build,
      scrollable: false,
      overrides: screen.overrides,
    );
  }
}
