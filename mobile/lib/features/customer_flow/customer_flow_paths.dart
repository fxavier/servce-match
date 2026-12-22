import '../../app/route_paths.dart';

/// Separador "Pedidos" do cliente (raiz do ramo). Dono: customer_flow.
const myRequestsPath = '/requests';

/// Avaliação de uma marcação (sub-rota de `bookingPath`). Dono: customer_flow.
const bookingReviewRoutePattern = 'review';

String bookingReviewPath(String bookingId) =>
    '${bookingPath(bookingId)}/$bookingReviewRoutePattern';
