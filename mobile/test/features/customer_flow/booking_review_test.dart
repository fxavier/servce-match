import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/route_paths.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/core/network/generated/servimatch_api.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/customer_flow/customer_flow_paths.dart';
import 'package:mobile/features/customer_flow/presentation/booking_screen.dart';
import 'package:mobile/features/customer_flow/presentation/review_screen.dart';
import 'package:mobile/l10n/generated/app_localizations.dart';
import 'package:mobile/shared/connectivity/connectivity_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockServiMatchApi extends Mock implements ServiMatchApi {}

class _FakeCreateReview extends Fake implements CreateReview {}

BookingDetail _detail({
  BookingStatus status = BookingStatus.confirmed,
  bool canReview = false,
}) => BookingDetail(
  id: 'b1',
  proposalId: 'p1',
  scheduledStart: DateTime.utc(2026, 3, 1, 8),
  status: status,
  requestTitle: 'Fuga de água',
  counterpartUserId: 'u-prestador',
  counterpartName: 'Canalizações Matola',
  canReview: canReview,
);

ServerProblemException _problem(int status, {String? detail}) =>
    ServerProblemException(
      ProblemDetails(title: 'Erro', status: status, detail: detail),
      statusCode: status,
    );

void main() {
  late _MockServiMatchApi api;

  setUpAll(() => registerFallbackValue(_FakeCreateReview()));
  setUp(() => api = _MockServiMatchApi());

  Future<void> pump(WidgetTester tester, {String initial = '/bookings/b1'}) async {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: bookingRoutePattern,
          builder:
              (_, state) =>
                  BookingScreen(bookingId: state.pathParameters['bookingId']!),
          routes: [
            GoRoute(
              path: bookingReviewRoutePattern,
              builder:
                  (_, state) => ReviewScreen(
                    bookingId: state.pathParameters['bookingId']!,
                  ),
            ),
          ],
        ),
        GoRoute(
          path: myRequestsPath,
          builder: (_, _) => const Scaffold(body: Text('lista de pedidos')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serviMatchApiProvider.overrideWithValue(api),
          isOnlineProvider.overrideWithValue(true),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('marcação', () {
    testWidgets('mostra os detalhes em pt, sem enums nem ids', (tester) async {
      when(() => api.getBooking('b1')).thenAnswer((_) async => _detail());
      await pump(tester);

      expect(find.text('Fuga de água'), findsOneWidget);
      expect(find.text('Com Canalizações Matola'), findsOneWidget);
      expect(find.text('Confirmada'), findsOneWidget);
      expect(find.text('CONFIRMED'), findsNothing);
      expect(find.textContaining('10:00'), findsOneWidget); // 08:00Z = 10:00 CAT
      expect(find.byKey(const Key('completeBooking')), findsOneWidget);
      expect(find.byKey(const Key('reviewBooking')), findsNothing);
    });

    testWidgets('concluir: confirmação, uma chamada, depois "Avaliar"', (
      tester,
    ) async {
      var completed = false;
      when(() => api.getBooking('b1')).thenAnswer(
        (_) async =>
            completed
                ? _detail(status: BookingStatus.completed, canReview: true)
                : _detail(),
      );
      when(
        () => api.completeBooking(
          'b1',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async {
        completed = true;
        return Booking(
          id: 'b1',
          proposalId: 'p1',
          status: BookingStatus.completed,
        );
      });
      await pump(tester);

      await tapKey(tester, 'completeBooking');
      expect(find.text('Concluir o serviço?'), findsOneWidget);
      verifyNever(
        () => api.completeBooking(any(), idempotencyKey: any(named: 'idempotencyKey')),
      );
      await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
      await tester.pumpAndSettle();

      verify(
        () => api.completeBooking(
          'b1',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).called(1);
      expect(find.byKey(const Key('completeSuccess')), findsOneWidget);
      expect(find.byKey(const Key('completeBooking')), findsNothing);
      expect(find.byKey(const Key('reviewBooking')), findsOneWidget);
    });

    testWidgets('concluir com 409 mostra a explicação do servidor', (
      tester,
    ) async {
      when(() => api.getBooking('b1')).thenAnswer((_) async => _detail());
      when(
        () => api.completeBooking(any(), idempotencyKey: any(named: 'idempotencyKey')),
      ).thenThrow(_problem(409, detail: 'A marcação já foi cancelada.'));
      await pump(tester);

      await tapKey(tester, 'completeBooking');
      await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
      await tester.pumpAndSettle();

      expect(find.text('A marcação já foi cancelada.'), findsOneWidget);
      expect(find.byKey(const Key('completeSuccess')), findsNothing);
    });

    testWidgets('retry após falha de rede reutiliza a Idempotency-Key', (
      tester,
    ) async {
      when(() => api.getBooking('b1')).thenAnswer((_) async => _detail());
      final keys = <String>[];
      when(
        () => api.completeBooking(any(), idempotencyKey: any(named: 'idempotencyKey')),
      ).thenAnswer((invocation) async {
        keys.add(invocation.namedArguments[#idempotencyKey] as String);
        throw const OfflineException();
      });
      await pump(tester);

      for (var i = 0; i < 2; i++) {
        await tapKey(tester, 'completeBooking');
        await tester.tap(find.byKey(const Key('confirmSheetConfirm')));
        await tester.pumpAndSettle();
      }

      expect(keys, hasLength(2));
      expect(keys[1], keys[0]);
    });

    testWidgets('erro ao carregar mostra o estado offline e tenta de novo', (
      tester,
    ) async {
      when(() => api.getBooking('b1')).thenThrow(const OfflineException());
      await pump(tester);
      expect(find.text('Sem ligação à internet'), findsOneWidget);

      when(() => api.getBooking('b1')).thenAnswer((_) async => _detail());
      await tester.tap(find.byKey(const Key('errorRetryButton')));
      await tester.pumpAndSettle();
      expect(find.text('Fuga de água'), findsOneWidget);
    });
  });

  group('avaliação', () {
    const reviewPath = '/bookings/b1/review';

    Review review() => Review(
      id: 'r1',
      bookingId: 'b1',
      authorId: 'me',
      targetId: 'u-prestador',
      rating: 4,
      createdAt: DateTime.utc(2026, 3, 2),
    );

    setUp(() {
      when(
        () => api.getBooking('b1'),
      ).thenAnswer((_) async => _detail(status: BookingStatus.completed, canReview: true));
    });

    testWidgets('sem estrelas o envio está desativado; envia 1–5 e comentário', (
      tester,
    ) async {
      when(
        () => api.createReview(any(), idempotencyKey: any(named: 'idempotencyKey')),
      ).thenAnswer((_) async => review());
      await pump(tester, initial: reviewPath);

      expect(find.text('Como correu com Canalizações Matola?'), findsOneWidget);
      final submit = find.byKey(const Key('submitReview'));
      expect(
        tester.widget<FilledButton>(
          find.descendant(of: submit, matching: find.byType(FilledButton)),
        ).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('star_4')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('reviewComment')), '  Muito bom  ');
      await tapKey(tester, 'submitReview');

      final body =
          verify(
                () => api.createReview(
                  captureAny(),
                  idempotencyKey: any(named: 'idempotencyKey'),
                ),
              ).captured.single
              as CreateReview;
      expect(body.bookingId, 'b1');
      expect(body.targetId, 'u-prestador');
      expect(body.rating, 4);
      expect(body.comment, 'Muito bom');
      expect(find.text('Obrigado pela avaliação!'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reviewDone')));
      await tester.pumpAndSettle();
      expect(find.text('lista de pedidos'), findsOneWidget);
    });

    testWidgets('cada estrela tem nome acessível e alvo de 48 dp', (tester) async {
      await pump(tester, initial: reviewPath);

      expect(
        find.bySemanticsLabel('3 estrelas'),
        findsOneWidget,
      );
      final size = tester.getSize(find.byKey(const Key('star_1')));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('409 sem detalhe diz que já foi avaliada', (tester) async {
      when(
        () => api.createReview(any(), idempotencyKey: any(named: 'idempotencyKey')),
      ).thenThrow(_problem(409));
      await pump(tester, initial: reviewPath);

      await tester.tap(find.byKey(const Key('star_5')));
      await tester.pump();
      await tapKey(tester, 'submitReview');

      expect(find.text('Já avaliaste esta marcação.'), findsOneWidget);
      expect(find.text('Obrigado pela avaliação!'), findsNothing);
    });

    testWidgets('falha de rede mantém o texto e o retry reutiliza a chave', (
      tester,
    ) async {
      final keys = <String>[];
      when(
        () => api.createReview(any(), idempotencyKey: any(named: 'idempotencyKey')),
      ).thenAnswer((invocation) async {
        keys.add(invocation.namedArguments[#idempotencyKey] as String);
        throw const OfflineException();
      });
      await pump(tester, initial: reviewPath);

      await tester.tap(find.byKey(const Key('star_3')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('reviewComment')), 'Ok');
      await tapKey(tester, 'submitReview');
      await tapKey(tester, 'submitReview');

      expect(keys, hasLength(2));
      expect(keys[1], keys[0]);
      expect(find.text('Ok'), findsOneWidget);
    });

    testWidgets('marcação ainda não concluída não pode ser avaliada', (
      tester,
    ) async {
      when(() => api.getBooking('b1')).thenAnswer((_) async => _detail());
      await pump(tester, initial: reviewPath);

      expect(
        find.textContaining('Só é possível avaliar depois de concluída'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('submitReview')), findsNothing);
    });
  });
}
