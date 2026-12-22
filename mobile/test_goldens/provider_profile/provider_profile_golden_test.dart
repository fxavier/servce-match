import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_profile/domain/editor_state.dart';
import 'package:mobile/features/provider_profile/presentation/portfolio_section.dart';
import 'package:mobile/features/provider_profile/presentation/provider_profile_editor.dart';
import 'package:mobile/features/provider_profile/presentation/provider_profile_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../test/features/provider_profile/fixtures.dart';
import '../golden_harness.dart';

/// Abre o editor e, depois de carregado, edita e tenta guardar (para o
/// *golden* do `422` do plano).
class _SaveOnLoad extends ConsumerStatefulWidget {
  const _SaveOnLoad();

  @override
  ConsumerState<_SaveOnLoad> createState() => _SaveOnLoadState();
}

class _SaveOnLoadState extends ConsumerState<_SaveOnLoad> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(providerProfileEditorProvider).hasValue;
    if (loaded && !_done) {
      _done = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final editor = ref.read(providerProfileEditorProvider.notifier)
          ..setHeadline('Canalizador e eletricista');
        editor.save();
      });
    }
    return const ProviderProfileScreen();
  }
}

void main() {
  registerProfileFallbacks();

  final loaded = apiWith(
    mine: profile(
      photos: const [
        'https://img.example/a.jpg',
        'https://img.example/b.jpg',
        'https://img.example/c.jpg',
      ],
      categoryNames: const ['Canalização', 'Eletricidade'],
      zones: const [
        ProviderZone(regionCode: 'MOZ.011.001', label: 'KaMpfumo'),
        ProviderZone(regionCode: 'MOZ.007.001', label: 'Bilene'),
      ],
    ),
  );

  goldenMatrix(
    'provider_profile_editor',
    () => const ProviderProfileScreen(),
    scrollable: false,
    overrides: overridesFor(loaded),
  );

  final planLimited = apiWith();
  when(
    () => planLimited.updateMyProviderProfile(
      any(),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  ).thenThrow(
    const ServerProblemException(
      ProblemDetails(
        title: 'Limite do plano',
        status: 422,
        detail:
            'O teu plano permite até 2 categorias. Escolhe menos categorias '
            'ou muda de plano.',
      ),
      statusCode: 422,
    ),
  );
  goldenMatrix(
    'provider_profile_plan_limit',
    () => const _SaveOnLoad(),
    scrollable: false,
    overrides: overridesFor(planLimited),
  );

  final offline = MockApi();
  when(offline.getMyProviderProfile).thenThrow(const OfflineException());
  when(() => offline.listCategories()).thenAnswer((_) async => categories);
  when(offline.listRegions).thenAnswer((_) async => provinces);
  goldenMatrix(
    'provider_profile_offline',
    () => const ProviderProfileScreen(),
    scrollable: false,
    overrides: overridesFor(offline),
  );

  // Estados do portefólio que o ecrã completo não mostra sem rolar.
  final portfolioState = EditorState(
    profile: profile(),
    categories: categories,
    provinces: provinces,
    zoneLabels: const {},
    headline: 'x',
    bio: '',
    categoryIds: const {},
    regionCodes: const {},
    photos: const [
      PortfolioPhoto(
        localId: '1',
        status: PhotoStatus.existing,
        url: 'https://img.example/a.jpg',
      ),
      PortfolioPhoto(localId: '2', status: PhotoStatus.uploading),
      PortfolioPhoto(
        localId: '3',
        status: PhotoStatus.failed,
        error: UploadRejectedException(maxSizeBytes: 5 * 1024 * 1024),
      ),
    ],
    baseline: const EditorBaseline(
      headline: 'x',
      bio: '',
      categoryIds: {},
      regionCodes: {},
      photoKeys: [],
    ),
  );
  goldenMatrix(
    'provider_profile_portfolio',
    () => PortfolioSection(
      state: portfolioState,
      onAdd: () {},
      onRetry: (_) {},
      onRemove: (_) {},
    ),
  );
}
