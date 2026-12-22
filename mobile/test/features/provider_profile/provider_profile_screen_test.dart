import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/features/provider_profile/data/portfolio_photo_picker.dart';
import 'package:mobile/features/provider_profile/presentation/provider_profile_editor.dart';
import 'package:mobile/features/provider_profile/presentation/provider_profile_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../widget_helpers/pump_app.dart';
import 'fixtures.dart';

const _planLimit = ServerProblemException(
  ProblemDetails(
    type: 'https://errors.servimatch.pt/plan-limit-exceeded',
    title: 'Limite do plano',
    status: 422,
    detail: 'O plano Básico permite até 1 categoria.',
  ),
  statusCode: 422,
);

void main() {
  setUpAll(registerProfileFallbacks);

  late MockApi api;
  late MockUploader uploader;
  late FakePicker picker;

  setUp(() {
    api = apiWith();
    uploader = MockUploader();
    picker = FakePicker();
  });

  Future<void> pump(WidgetTester tester, {Widget? home}) async {
    tester.view.physicalSize = const Size(412, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      home ?? const ProviderProfileScreen(),
      overrides: overridesFor(api, uploader: uploader, picker: picker),
    );
    await tester.pumpAndSettle();
  }

  Future<void> typeHeadline(WidgetTester tester, String value) async {
    await tester.enterText(
      find.byKey(const Key('profileHeadlineField')),
      value,
    );
    await tester.pump();
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('profileSaveButton')));
    await tester.pumpAndSettle();
  }

  UpdateProviderProfile lastBody() =>
      verify(
            () => api.updateMyProviderProfile(
              captureAny(),
              idempotencyKey: any(named: 'idempotencyKey'),
            ),
          ).captured.last
          as UpdateProviderProfile;

  void stubUpdateOk() {
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => profile(headline: 'Novo título'));
  }

  ProviderProfileEditor notifier(WidgetTester tester) =>
      ProviderScope.containerOf(
        tester.element(find.byType(ProviderProfileScreen)),
      ).read(providerProfileEditorProvider.notifier);

  Future<void> triggerRefresh(WidgetTester tester) async {
    unawaited(
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show(),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('shows the server profile prefilled, names not ids', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Perfil verificado'), findsOneWidget);
    expect(find.text('Canalizador de confiança'), findsOneWidget);
    expect(find.text('Canalização'), findsOneWidget);
    expect(find.text('KaMpfumo, Cidade de Maputo'), findsOneWidget);
    expect(find.textContaining('c-plumb'), findsNothing);
    expect(find.textContaining('MOZ.'), findsNothing);
    // Nada por guardar: o botão está desativado.
    final save = tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(const Key('profileSaveButton')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(save.onPressed, isNull);
  });

  testWidgets('saves the edited profile with one Idempotency-Key', (
    tester,
  ) async {
    stubUpdateOk();
    await pump(tester);

    await typeHeadline(tester, 'Novo título');
    await tapSave(tester);

    final body = lastBody();
    expect(body.headline, 'Novo título');
    expect(body.categoryIds, ['c-plumb']);
    expect(body.regionCodes, ['MOZ.011.001']);
    expect(body.portfolioImageIds, isEmpty);
    expect(find.text('Alterações guardadas.'), findsOneWidget);
  });

  testWidgets('shows the server message on a 422 plan limit', (tester) async {
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(_planLimit);
    await pump(tester);

    await typeHeadline(tester, 'Outro título');
    await tapSave(tester);

    expect(find.byKey(const Key('profileSaveError')), findsOneWidget);
    expect(
      find.text('O plano Básico permite até 1 categoria.'),
      findsOneWidget,
    );
    // Os dados editados mantêm-se.
    expect(find.text('Outro título'), findsOneWidget);
  });

  testWidgets(
    'retry after offline reuses the key; after a 422 uses a new one',
    (tester) async {
      final keys = <String>[];
      var calls = 0;
      when(
        () => api.updateMyProviderProfile(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String);
        calls++;
        if (calls == 1) throw const OfflineException();
        if (calls == 2) throw _planLimit;
        return profile();
      });
      await pump(tester);
      await typeHeadline(tester, 'Mudança');

      await tapSave(tester); // offline
      expect(
        find.text('Verifica a tua ligação e tenta novamente.'),
        findsWidgets,
      );
      await tapSave(tester); // mesma intenção: mesma chave; responde 422
      await tapSave(tester); // resposta definitiva anterior: chave nova

      expect(keys, hasLength(3));
      expect(keys[1], keys[0]);
      expect(keys[2], isNot(keys[0]));
    },
  );

  testWidgets('a 5xx keeps the key (outcome unknown); a 2xx then drops it', (
    tester,
  ) async {
    final keys = <String>[];
    var calls = 0;
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((inv) async {
      keys.add(inv.namedArguments[#idempotencyKey] as String);
      calls++;
      if (calls == 1) {
        throw const ServerProblemException(
          ProblemDetails(
            type: 'https://errors.servimatch.pt/internal',
            title: 'Erro',
            status: 503,
          ),
          statusCode: 503,
        );
      }
      return profile();
    });
    await pump(tester);
    await typeHeadline(tester, 'Mudança');

    await tapSave(tester); // 503: pode ter gravado
    await tapSave(tester); // mesma intenção: mesma chave
    expect(keys, hasLength(2));
    expect(keys[1], keys[0]);
  });

  testWidgets('blocks saving without a headline and says why', (tester) async {
    api = apiWith(mine: profile(headline: null));
    await pump(tester);

    await tester.enterText(
      find.byKey(const Key('profileBioField')),
      'Só a descrição',
    );
    await tester.pump();
    await tapSave(tester);

    expect(find.text('Escreve uma frase de destaque.'), findsOneWidget);
    verifyNever(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
  });

  testWidgets('chooses categories in a searchable multi-select sheet', (
    tester,
  ) async {
    stubUpdateOk();
    await pump(tester);

    await tester.tap(find.byKey(const Key('profileCategoriesButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pickerSearchField')), 'eletr');
    await tester.pumpAndSettle();
    expect(find.text('Pintura'), findsNothing);
    await tester.tap(find.byKey(const Key('option_c-elec')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('multiSelectDone')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chip_c-elec')), findsOneWidget);
    await tapSave(tester);
    expect(lastBody().categoryIds, unorderedEquals(['c-plumb', 'c-elec']));
  });

  testWidgets('groups districts by province', (tester) async {
    stubUpdateOk();
    await pump(tester);

    await tester.tap(find.byKey(const Key('profileDistrictsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Gaza'), findsOneWidget); // cabeçalho da província
    await tester.tap(find.byKey(const Key('option_MOZ.007.001')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('multiSelectDone')));
    await tester.pumpAndSettle();

    expect(find.text('Bilene, Gaza'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profileSaveButton')));
    await tester.pumpAndSettle();
    expect(
      lastBody().regionCodes,
      unorderedEquals(['MOZ.011.001', 'MOZ.007.001']),
    );
  });

  group('portfolio', () {
    Future<void> addPhoto(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('profileAddPhoto')));
      await tester.pumpAndSettle();
    }

    testWidgets('uploads through a signed target and sends the imageId', (
      tester,
    ) async {
      stubUpdateOk();
      picker.next = pickedPhoto();
      when(
        () => api.createUpload(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => target('img-1'));
      when(
        () => uploader.upload(any(), any()),
      ).thenAnswer((_) async => 'img-1');
      await pump(tester);

      await addPhoto(tester);
      await tapSave(tester);

      final upload =
          verify(
                () => api.createUpload(
                  captureAny(),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as CreateUpload;
      expect(upload.purpose, UploadPurpose.providerPortfolio);
      expect(upload.contentType, 'image/jpeg');
      expect(upload.contentLength, 7);
      expect(lastBody().portfolioImageIds, ['img-1']);
    });

    testWidgets('a GIF (or unknown header) is rejected on the device: no '
        'createUpload and a clear message', (tester) async {
      picker.next = PickedPhoto(
        // "GIF89a": a extensão .jpg não conta, só os bytes.
        bytes: Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 1, 2]),
        fileName: 'obra.jpg',
      );
      await pump(tester);

      await addPhoto(tester);

      verifyNever(
        () => api.createUpload(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );
      expect(find.byKey(const Key('photoUnsupported')), findsOneWidget);
      expect(find.textContaining('JPEG, PNG ou WebP'), findsOneWidget);
    });

    test('sniffImageContentType recognises only JPEG, PNG and WebP', () {
      Uint8List b(List<int> v) => Uint8List.fromList(v);
      expect(sniffImageContentType(b([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
      expect(
        sniffImageContentType(
          b([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]),
        ),
        'image/png',
      );
      expect(
        sniffImageContentType(
          b([0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50]),
        ),
        'image/webp',
      );
      expect(sniffImageContentType(b([0x47, 0x49, 0x46, 0x38])), isNull);
      expect(sniffImageContentType(b([])), isNull);
    });

    testWidgets('a failed upload asks for a NEW target on retry', (
      tester,
    ) async {
      stubUpdateOk();
      picker.next = pickedPhoto();
      final keys = <String>[];
      var n = 0;
      when(
        () => api.createUpload(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((inv) async {
        keys.add(inv.namedArguments[#idempotencyKey] as String);
        return target('img-${++n}');
      });
      var puts = 0;
      when(() => uploader.upload(any(), any())).thenAnswer((inv) async {
        if (++puts == 1) {
          throw const UnexpectedApiException('expired', statusCode: 403);
        }
        return (inv.positionalArguments.first as UploadTarget).imageId;
      });
      await pump(tester);

      await addPhoto(tester);
      expect(find.byKey(const Key('photoRetry')), findsOneWidget);
      // Enquanto há uma foto falhada, não se guarda.
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byKey(const Key('profileSaveButton')),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('photoRetry')));
      await tester.pumpAndSettle();

      expect(keys, hasLength(2));
      expect(keys[0], isNot(keys[1]));
      expect(find.byKey(const Key('photoRetry')), findsNothing);
      await tapSave(tester);
      expect(lastBody().portfolioImageIds, ['img-2']);
    });

    testWidgets('a file over the limit shows the size message', (tester) async {
      picker.next = pickedPhoto();
      when(
        () => api.createUpload(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => target('img-1'));
      when(
        () => uploader.upload(any(), any()),
      ).thenThrow(const UploadRejectedException(maxSizeBytes: 5 * 1024 * 1024));
      await pump(tester);

      await addPhoto(tester);

      expect(
        find.text(
          'O ficheiro é demasiado grande (máximo 5 MB). Escolhe um mais pequeno.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('removing an uploaded photo drops it from the save', (
      tester,
    ) async {
      stubUpdateOk();
      picker.next = pickedPhoto();
      when(
        () => api.createUpload(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async => target('img-1'));
      when(
        () => uploader.upload(any(), any()),
      ).thenAnswer((_) async => 'img-1');
      await pump(tester);
      await addPhoto(tester);

      await tester.tap(find.byKey(const Key('photoRemove')));
      await tester.pumpAndSettle();
      await typeHeadline(tester, 'Mudança');
      await tapSave(tester);

      expect(lastBody().portfolioImageIds, isEmpty);
    });

    testWidgets('existing photos need explicit confirmation before saving', (
      tester,
    ) async {
      api = apiWith(mine: profile(photos: const ['https://img/a.jpg']));
      stubUpdateOk();
      await pump(tester);

      await typeHeadline(tester, 'Mudança');
      await tester.tap(find.byKey(const Key('profileSaveButton')));
      await tester.pumpAndSettle();
      expect(find.text('Alguns itens vão ser removidos'), findsOneWidget);
      verifyNever(
        () => api.updateMyProviderProfile(
          any(),
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      );

      await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
      await tester.pumpAndSettle();
      expect(lastBody().portfolioImageIds, isEmpty);
    });
  });

  testWidgets('asks before leaving with unsaved changes', (tester) async {
    await pump(
      tester,
      home: Builder(
        builder:
            (context) => Scaffold(
              body: TextButton(
                onPressed:
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProviderProfileScreen(),
                      ),
                    ),
                child: const Text('abrir'),
              ),
            ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    // Sem alterações sai logo.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await typeHeadline(tester, 'Mudança');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirmSheetCancel')));
    await tester.pumpAndSettle();
    expect(find.byType(ProviderProfileScreen), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();
    expect(find.byType(ProviderProfileScreen), findsNothing);
  });

  testWidgets('after a reload the notifier still adds photos and saves', (
    tester,
  ) async {
    stubUpdateOk();
    picker.next = pickedPhoto();
    when(
      () =>
          api.createUpload(any(), idempotencyKey: any(named: 'idempotencyKey')),
    ).thenAnswer((_) async => target('img-9'));
    when(() => uploader.upload(any(), any())).thenAnswer((_) async => 'img-9');
    await pump(tester);

    await tester.fling(find.byType(ListView).first, const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Canalizador de confiança'), findsOneWidget);

    await tester.tap(find.byKey(const Key('profileAddPhoto')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photoRemove')), findsOneWidget);
    await tapSave(tester);

    expect(lastBody().portfolioImageIds, ['img-9']);
    expect(find.text('Alterações guardadas.'), findsOneWidget);
  });

  testWidgets('editing is disabled while a save is in flight', (tester) async {
    final done = Completer<ProviderProfile>();
    picker.next = pickedPhoto();
    when(
      () =>
          api.createUpload(any(), idempotencyKey: any(named: 'idempotencyKey')),
    ).thenAnswer((_) async => target('img-1'));
    when(() => uploader.upload(any(), any())).thenAnswer((_) async => 'img-1');
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) => done.future);
    await pump(tester);
    await tester.tap(find.byKey(const Key('profileAddPhoto')));
    await tester.pumpAndSettle();
    await typeHeadline(tester, 'Mudança');

    await tester.tap(find.byKey(const Key('profileSaveButton')));
    await tester.pump();

    bool fieldEnabled(String key) =>
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(TextField),
              ),
            )
            .enabled!;
    VoidCallback? onPressed(String key) =>
        tester
            .widget<OutlinedButton>(
              find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(OutlinedButton),
              ),
            )
            .onPressed;
    expect(fieldEnabled('profileBioField'), isFalse);
    expect(fieldEnabled('profileHeadlineField'), isFalse);
    expect(onPressed('profileAddPhoto'), isNull);
    expect(onPressed('profileCategoriesButton'), isNull);
    expect(onPressed('profileDistrictsButton'), isNull);
    expect(
      tester.widget<InputChip>(find.byKey(const Key('chip_c-plumb'))).onDeleted,
      isNull,
    );
    expect(
      tester.widget<IconButton>(find.byKey(const Key('photoRemove'))).onPressed,
      isNull,
    );
    done.complete(profile(headline: 'Mudança'));
    await tester.pumpAndSettle();
    // Resposta do servidor reflete-se nos campos.
    expect(find.text('Mudança'), findsOneWidget);
  });

  testWidgets('pull-to-refresh is ignored while a save is in flight', (
    tester,
  ) async {
    final done = Completer<ProviderProfile>();
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) => done.future);
    await pump(tester);
    await typeHeadline(tester, 'Mudança');
    await tester.tap(find.byKey(const Key('profileSaveButton')));
    await tester.pump();

    unawaited(
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show(),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Descartar alterações?'), findsNothing);
    verify(api.getMyProviderProfile).called(1);

    done.complete(profile(headline: 'Mudança'));
    await tester.pumpAndSettle();
    expect(find.text('Alterações guardadas.'), findsOneWidget);
  });

  testWidgets('a failed reload after discarding leaves nothing to save', (
    tester,
  ) async {
    await pump(
      tester,
      home: Builder(
        builder:
            (context) => Scaffold(
              body: TextButton(
                onPressed:
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProviderProfileScreen(),
                      ),
                    ),
                child: const Text('abrir'),
              ),
            ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await typeHeadline(tester, 'Mudança descartada');

    when(api.getMyProviderProfile).thenThrow(const OfflineException());
    await triggerRefresh(tester);
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('errorRetryButton')), findsOneWidget);
    expect(find.byKey(const Key('profileSaveButton')), findsNothing);
    expect(await notifier(tester).save(), isFalse);
    verifyNever(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );

    // Voltar sai sem pedir para descartar o que já não se vê.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Descartar alterações?'), findsNothing);
    expect(find.byType(ProviderProfileScreen), findsNothing);
  });

  testWidgets('after saving, the fields show the values the server kept', (
    tester,
  ) async {
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => profile(headline: 'Título do servidor'));
    await pump(tester);

    await typeHeadline(tester, '   Mudança   ');
    await tapSave(tester);

    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('profileHeadlineField')),
        matching: find.byType(TextField),
      ),
    );
    expect(field.controller!.text, 'Título do servidor');
  });

  testWidgets('a save whose generation went stale does not report success', (
    tester,
  ) async {
    final done = Completer<ProviderProfile>();
    when(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) => done.future);
    await pump(tester);
    await typeHeadline(tester, 'Mudança');

    final editor = notifier(tester);
    final result = editor.save();
    await tester.pump();
    ProviderScope.containerOf(
      tester.element(find.byType(ProviderProfileScreen)),
    ).invalidate(providerProfileEditorProvider);
    await tester.pump();
    done.complete(profile(headline: 'Mudança'));

    expect(await result, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('the save bar is gone while the profile reloads', (tester) async {
    await pump(tester);
    await typeHeadline(tester, 'Mudança');
    final reload = Completer<ProviderProfile>();
    var calls = 0;
    when(api.getMyProviderProfile).thenAnswer((_) {
      if (++calls == 1) return reload.future;
      return Future.value(profile());
    });

    unawaited(
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show(),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('profileSaveButton')), findsNothing);
    expect(await notifier(tester).save(), isFalse); // a recarregar
    verifyNever(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
    reload.complete(profile());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profileSaveButton')), findsOneWidget);
  });

  testWidgets('names the categories the save will remove', (tester) async {
    stubUpdateOk();
    api = apiWith(
      mine: profile(categoryNames: const ['Canalização', 'Rega de jardins']),
    );
    stubUpdateOk();
    await pump(tester);

    await typeHeadline(tester, 'Mudança');
    await tester.tap(find.byKey(const Key('profileSaveButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rega de jardins'), findsOneWidget);
    verifyNever(
      () => api.updateMyProviderProfile(
        any(),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    );
    await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
    await tester.pumpAndSettle();
    expect(lastBody().categoryIds, ['c-plumb']);
  });

  testWidgets('an emptied bio is sent as an empty string', (tester) async {
    stubUpdateOk();
    await pump(tester);

    await tester.enterText(find.byKey(const Key('profileBioField')), '');
    await tester.pump();
    await tapSave(tester);

    expect(lastBody().bio, '');
  });

  testWidgets('load failure shows the error with a retry that reloads', (
    tester,
  ) async {
    var calls = 0;
    when(api.getMyProviderProfile).thenAnswer((_) async {
      if (++calls == 1) throw const OfflineException();
      return profile();
    });
    await pump(tester);

    expect(find.text('Sem ligação à internet'), findsWidgets);
    await tester.tap(find.byKey(const Key('errorRetryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Canalizador de confiança'), findsOneWidget);
  });

  testWidgets('a missing profile (404) is not shown as a network error', (
    tester,
  ) async {
    when(api.getMyProviderProfile).thenThrow(
      const ServerProblemException(
        ProblemDetails(title: 'Não encontrado', status: 404),
        statusCode: 404,
      ),
    );
    await pump(tester);

    expect(find.text('Sem ligação à internet'), findsNothing);
    expect(find.textContaining('Não encontrámos'), findsOneWidget);
  });
}
