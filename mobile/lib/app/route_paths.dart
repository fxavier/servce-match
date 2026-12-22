/// Caminhos de rota que atravessam *features*. Vivem na base (`lib/app`) para
/// que nenhuma feature importe outra só para navegar: quem precisa de abrir
/// um ecrã alheio usa estas funções com `context.push(...)`; a feature
/// dona regista a `GoRoute` correspondente no seu `*_routes.dart`.
library;

// --- Separadores (raízes dos ramos do shell) -------------------------------

const homePath = '/home';
const accountPath = '/account';

/// Lista de conversas (separador "Conversas" do cliente).
const conversationsPath = '/conversations';

// --- Ecrãs por cima do shell ----------------------------------------------

const subscriptionPath = '/subscription';

/// Perfil do próprio prestador (edição).
const myProviderProfilePath = '/me/provider-profile';

/// Catálogo de componentes (só debug).
const designSystemRoutePath = '/debug/design-system';

String conversationPath(String conversationId) =>
    '$conversationsPath/$conversationId';

String providerProfilePath(String providerId) => '/providers/$providerId';

String bookingPath(String bookingId) => '/bookings/$bookingId';

/// Assistente "Publicar um pedido". Com [categoryId] a categoria vem
/// pré-selecionada (ex. a partir de uma pesquisa por categoria).
String newRequestPath({String? categoryId}) =>
    categoryId == null
        ? '/requests/new'
        : Uri(
          path: '/requests/new',
          queryParameters: {'categoryId': categoryId},
        ).toString();

/// Deep link para o ecrã de propostas de um pedido — reutilizável por um
/// push de "nova proposta" quando o `core/push` estiver ligado ao FCM
/// (ADR-0008: "deep links via go_router").
String proposalsRoutePath(String requestId) => '/requests/$requestId/proposals';

// --- Padrões (para a feature dona registar a GoRoute) ---------------------

const conversationRoutePattern = '$conversationsPath/:conversationId';
const providerProfileRoutePattern = '/providers/:providerId';
const bookingRoutePattern = '/bookings/:bookingId';
const proposalsRoutePattern = '/requests/:requestId/proposals';
