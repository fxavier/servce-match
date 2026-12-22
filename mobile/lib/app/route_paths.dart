/// Caminhos de rota que atravessam *features*. Vivem na base (`lib/app`) para
/// que nenhuma feature importe outra só para navegar: quem precisa de abrir
/// um ecrã alheio usa estas funções com `context.push(...)`; a feature
/// dona regista a `GoRoute` correspondente no seu `*_routes.dart`.
///
/// Cada caminho tem **um** dono (comentário "Dono"). Não existe uma rota
/// genérica `/requests/:requestId`: o detalhe de um pedido do cliente é o
/// ecrã de propostas ([proposalsRoutePath]); o do prestador tem caminho
/// próprio ([providerRequestPath]).
library;

// --- Separadores (raízes dos ramos do shell) -------------------------------

const homePath = '/home';
const accountPath = '/account';

/// Lista de conversas (separador "Conversas" do cliente). Dono: L2 chat.
const conversationsPath = '/conversations';

// --- Ecrãs por cima do shell ----------------------------------------------

/// Início de sessão. Dono: router. Abre-se com `context.push(loginPath)`: ao
/// entrar, volta-se ao ecrã de onde se veio.
const loginPath = '/login';

/// Criar conta (ADR-0021). Dono: router. Abre-se por cima do login; em
/// sucesso fecha-se e o login segue como se tivesse entrado.
const registerPath = '/register';

/// Páginas informativas (públicas). Dono: info.
const infoPathPrefix = '/info/';
const howItWorksPath = '${infoPathPrefix}how-it-works';
const pricingPath = '${infoPathPrefix}pricing';
const faqPath = '${infoPathPrefix}faq';

/// Dono: L6 subscription.
const subscriptionPath = '/subscription';

/// Perfil do próprio prestador (edição). Dono: L3 provider_profile.
const myProviderProfilePath = '/me/provider-profile';

/// Pesquisa de prestadores e catálogo de categorias. Dono: L1 search.
const searchRoutePath = '/search';
const searchCategoriesRoutePath = '/search/categories';

/// Catálogo de componentes (só debug). Dono: debug.
const designSystemRoutePath = '/debug/design-system';

/// Assistente "Publicar um pedido". Dono: requests (base).
const newRequestRoutePath = '/requests/new';

/// Conversa. Dono: L2 chat.
String conversationPath(String conversationId) =>
    '$conversationsPath/$conversationId';

/// Perfil público do prestador. Dono: L1 search.
String providerProfilePath(String providerId) => '/providers/$providerId';

/// Detalhe/avaliação de uma marcação. Dono: L5 customer_flow.
String bookingPath(String bookingId) => '/bookings/$bookingId';

/// Detalhe de um pedido para o **prestador** (e envio de proposta). Dono: L4
/// provider_work, que também é dono de todo o prefixo `/work/**`.
String providerRequestPath(String requestId) => '/work/requests/$requestId';

/// Assistente "Publicar um pedido". Com [categoryId] a categoria vem
/// pré-selecionada (ex. a partir de uma pesquisa por categoria).
String newRequestPath({String? categoryId}) => categoryId == null
    ? newRequestRoutePath
    : Uri(
        path: newRequestRoutePath,
        queryParameters: {'categoryId': categoryId},
      ).toString();

/// Propostas de um pedido = detalhe do pedido do **cliente** (deep link,
/// ADR-0008). Dono: L5 customer_flow (via `lib/features/proposals`).
String proposalsRoutePath(String requestId) => '/requests/$requestId/proposals';

// --- Padrões (para a feature dona registar a GoRoute) ---------------------

const conversationRoutePattern = '$conversationsPath/:conversationId';
const providerProfileRoutePattern = '/providers/:providerId';
const bookingRoutePattern = '/bookings/:bookingId';
const providerRequestRoutePattern = '/work/requests/:requestId';
const proposalsRoutePattern = '/requests/:requestId/proposals';
