import 'package:flutter/material.dart';
import 'package:mobile/features/debug/presentation/design_system_screen.dart';

import 'golden_harness.dart';

/// Um golden por secção do catálogo `/debug/design-system`, na matriz
/// completa (claro/escuro × 360×640/412×915 × texto 1x/2x).
void main() {
  for (final section in designSystemSections) {
    goldenMatrix(
      'component_${section.name}',
      () => Builder(builder: section.builder),
    );
  }
}
