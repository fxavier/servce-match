import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/models/auth_state.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../shared/pagination/paginated_controller.dart';
import '../data/customer_flow_repository.dart';

/// Filtro de estado ativo (`null` = todos).
final myRequestsStatusProvider = StateProvider<RequestStatus?>((ref) {
  // Preferência de sessão: muda o utilizador, recomeça em "todos".
  ref.watch(
    authControllerProvider.select(
      (s) => s is AuthStateAuthenticated ? s.user.subject : null,
    ),
  );
  return null;
});

/// Os pedidos do cliente para um filtro, acumulados por cursor. A família é
/// a chave do filtro: mudar de estado cria outro controlador.
final myRequestsProvider = ChangeNotifierProvider.autoDispose
    .family<PaginatedController<ServiceRequest>, RequestStatus?>((ref, status) {
      final repository = ref.watch(customerFlowRepositoryProvider);
      return PaginatedController<ServiceRequest>(
        fetchPage: (cursor) async {
          final page = await repository.listMyRequests(
            status: status,
            cursor: cursor,
          );
          return PageResult(
            items: page.items,
            nextCursor: page.page.nextCursor,
          );
        },
      );
    });
