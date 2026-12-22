import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/auth/models/app_user.dart';
import 'package:mobile/core/auth/models/auth_state.dart';
import 'package:mobile/core/network/dio_provider.dart';
import 'package:mobile/features/provider_work/presentation/provider_work_providers.dart';
import 'package:mocktail/mocktail.dart';

import 'provider_work_test_kit.dart';

void main() {
  test('a cache de títulos não sobrevive à troca de utilizador', () async {
    final subject = StateProvider<String?>((ref) => 'kc-A');
    final api = MockServiMatchApi();
    when(
      () => api.getRequest('r1'),
    ).thenAnswer((_) async => request('r1', title: 'Pedido do A'));
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => _FakeAuth(subject)),
        serviMatchApiProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);

    // Mantém a subscrição viva como o ecrã faria.
    final sub = container.listen(proposalRequestTitleProvider('r1'), (_, _) {});
    expect(
      await container.read(proposalRequestTitleProvider('r1').future),
      'Pedido do A',
    );
    verify(() => api.getRequest('r1')).called(1);

    container.read(subject.notifier).state = 'kc-B';
    await container.read(proposalRequestTitleProvider('r1').future);
    verify(() => api.getRequest('r1')).called(1); // voltou a pedir
    sub.close();
  });
}

class _FakeAuth extends AuthController {
  _FakeAuth(this._subject);
  final StateProvider<String?> _subject;

  @override
  AuthState build() {
    final sub = ref.watch(_subject);
    return sub == null
        ? const AuthState.unauthenticated()
        : AuthState.authenticated(
          user: AppUser(subject: sub),
          accessToken: 't',
          accessTokenExpiry: DateTime.utc(2100),
        );
  }
}
