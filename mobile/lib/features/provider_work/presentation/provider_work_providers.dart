import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../../regions/data/regions_repository.dart';
import '../data/provider_work_repository.dart';

/// Pedidos elegíveis, acumulados por cursor. Não é uma lista por criação (a
/// caixa de entrada reordena por atividade): se vier a ter *polling*, tem de
/// ser com `refresh()`, nunca com `mergeFirstPage`.
final providerInboxProvider = ChangeNotifierProvider.autoDispose<
  PaginatedController<ServiceRequest>
>((ref) {
  final repository = ref.watch(providerWorkRepositoryProvider);
  return PaginatedController<ServiceRequest>(
    fetchPage: (cursor) async {
      final page = await repository.listInbox(cursor: cursor);
      return PageResult(items: page.items, nextCursor: page.page.nextCursor);
    },
  );
});

/// As minhas propostas, por cursor.
final myProposalsProvider =
    ChangeNotifierProvider.autoDispose<PaginatedController<Proposal>>((ref) {
      final repository = ref.watch(providerWorkRepositoryProvider);
      return PaginatedController<Proposal>(
        fetchPage: (cursor) async {
          final page = await repository.listMine(cursor: cursor);
          return PageResult(
            items: page.items,
            nextCursor: page.page.nextCursor,
          );
        },
      );
    });

/// Detalhe de um pedido para o prestador.
final providerRequestProvider = FutureProvider.autoDispose
    .family<ServiceRequest, String>(
      (ref, requestId) =>
          ref.watch(providerWorkRepositoryProvider).getRequest(requestId),
    );

/// Título do pedido de uma proposta. O contrato (`Proposal`) só traz o
/// `requestId`, por isso o título lê-se do pedido; se falhar (ou enquanto
/// carrega) o ecrã mostra um rótulo neutro, nunca o identificador.
final proposalRequestTitleProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, requestId) async {
      // Título resolvido fica em cache: não volta a pedir ao rolar de volta.
      // A cache é do utilizador: o `sub` muda ou a sessão acaba, recomeça.
      ref.watch(
        authControllerProvider.select(
          (s) => s is AuthStateAuthenticated ? s.user.subject : null,
        ),
      );
      final link = ref.keepAlive();
      try {
        final request = await ref
            .watch(providerWorkRepositoryProvider)
            .getRequest(requestId);
        return request.title;
      } catch (_) {
        link.close(); // falhou: não guardar, a próxima leitura tenta de novo
        rethrow;
      }
    });

/// Perfil do próprio prestador (nome e avaliação para a pré-visualização).
final myProviderProfileProvider = FutureProvider.autoDispose<ProviderProfile>(
  (ref) => ref.watch(providerWorkRepositoryProvider).getMyProfile(),
);

/// Distrito → nome, a partir de `GET /v1/regions` (em cache na sessão). Vazio
/// se a lista ainda não chegou ou falhou: a zona mostra então só o que o
/// pedido traz (cidade), nunca o código.
final districtNamesProvider = Provider.autoDispose<Map<String, String>>((ref) {
  final provinces = ref.watch(regionsProvider).valueOrNull ?? const [];
  return {
    for (final province in provinces)
      for (final district in province.districts) district.code: district.name,
  };
});

/// Nome da província (ISO 3166-2:MZ) para a zona.
final provinceNamesProvider = Provider.autoDispose<Map<String, String>>((ref) {
  final provinces = ref.watch(regionsProvider).valueOrNull ?? const [];
  return {for (final province in provinces) province.code: province.name};
});
