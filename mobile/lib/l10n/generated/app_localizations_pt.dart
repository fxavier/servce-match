// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'ServiMatch';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get commonLoading => 'A carregar...';

  @override
  String get commonOfflineTitle => 'Sem ligação à internet';

  @override
  String get commonOfflineMessage =>
      'Verifica a tua ligação e tenta novamente.';

  @override
  String get commonGenericErrorTitle => 'Algo correu mal';

  @override
  String get commonGenericErrorMessage =>
      'Não foi possível concluir o pedido. Tenta novamente.';

  @override
  String get commonEmptyTitle => 'Nada para mostrar';

  @override
  String get commonUnknown => 'Desconhecido';

  @override
  String get authLoginTitle => 'Entrar no ServiMatch';

  @override
  String get authLoginSubtitle =>
      'Encontra prestadores de confiança perto de ti.';

  @override
  String get authLoginButton => 'Entrar';

  @override
  String get authLoggingIn => 'A abrir sessão...';

  @override
  String get authCancelled => 'Início de sessão cancelado.';

  @override
  String get authSessionExpired => 'A tua sessão expirou. Entra novamente.';

  @override
  String get authLogout => 'Terminar sessão';

  @override
  String get versionUpdateRequiredTitle => 'Atualização necessária';

  @override
  String get versionUpdateRequiredMessage =>
      'Esta versão da app já não é suportada. Atualiza para continuares a usar o ServiMatch.';

  @override
  String get versionUpdateButton => 'Atualizar agora';

  @override
  String get versionUpdateRecommendedMessage =>
      'Existe uma nova versão do ServiMatch disponível.';

  @override
  String homeCustomerGreeting(String name) {
    return 'Olá, $name';
  }

  @override
  String get homeCreateRequestCta => 'Publicar pedido';

  @override
  String get homeSearchProvidersCta => 'Procurar profissionais';

  @override
  String get homeProviderComingSoonTitle => 'Área do prestador';

  @override
  String get homeProviderComingSoonMessage =>
      'A caixa de entrada de pedidos para prestadores chega numa próxima versão.';

  @override
  String get requestFormTitle => 'Publicar um pedido';

  @override
  String get requestFormCategoryLabel => 'Categoria';

  @override
  String get requestFormTitleLabel => 'Título do pedido';

  @override
  String get requestFormDescriptionLabel => 'Descrição';

  @override
  String get requestFormCityLabel => 'Localidade';

  @override
  String get requestFormProvinceLabel => 'Província';

  @override
  String get requestFormDistrictLabel => 'Distrito';

  @override
  String get requestFormLine1Label => 'Rua/avenida e bairro';

  @override
  String get requestFormLine2Label => 'Ponto de referência';

  @override
  String get requestFormUrgencyLabel => 'Urgência';

  @override
  String get requestFormSubmit => 'Publicar pedido';

  @override
  String get requestFormSubmitting => 'A publicar...';

  @override
  String get requestFormSuccess => 'Pedido publicado com sucesso.';

  @override
  String get requestFormValidationRequired => 'Campo obrigatório.';

  @override
  String get requestFormValidationTitleLength =>
      'O título deve ter entre 3 e 140 carateres.';

  @override
  String get urgencyLow => 'Sem pressa';

  @override
  String get urgencyNormal => 'Normal';

  @override
  String get urgencyHigh => 'Alta';

  @override
  String get urgencyUrgent => 'Urgente';

  @override
  String get proposalsTitle => 'Orçamentos';

  @override
  String get proposalsEmptyMessage =>
      'Assim que um prestador enviar um orçamento, aparece aqui.';

  @override
  String proposalsCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count propostas',
      one: '1 proposta',
      zero: 'Sem propostas',
    );
    return '$_temp0';
  }

  @override
  String get proposalPriceLabel => 'Preço';

  @override
  String proposalLeadTimeLabel(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Prazo: $days dias',
      one: 'Prazo: 1 dia',
    );
    return '$_temp0';
  }

  @override
  String get subscriptionRequiredTitle => 'Subscrição necessária';

  @override
  String get subscriptionRequiredMessage =>
      'Precisas de uma subscrição ativa para usar esta funcionalidade.';

  @override
  String get homeProviderSubscriptionCta => 'A minha subscrição';

  @override
  String get subscriptionTitle => 'A minha subscrição';

  @override
  String get subscriptionNoneTitle => 'Sem subscrição';

  @override
  String get subscriptionNoneMessage =>
      'Ainda não tens uma subscrição. Escolhe um plano para começar a receber pedidos.';

  @override
  String get subscriptionStatusLabel => 'Estado';

  @override
  String get subscriptionStatusPending => 'Pendente';

  @override
  String get subscriptionStatusActive => 'Ativa';

  @override
  String get subscriptionStatusPastDue => 'Pagamento em atraso';

  @override
  String get subscriptionStatusCancelled => 'Cancelada';

  @override
  String get subscriptionStatusUnknown => 'Estado desconhecido';

  @override
  String get subscriptionPriceLabel => 'Preço mensal';

  @override
  String get subscriptionPeriodEndLabel => 'Período até';

  @override
  String get subscriptionPayerLabel => 'Pagador';

  @override
  String get subscriptionPayerNone => 'Sem pagador definido';

  @override
  String subscriptionGraceActive(String date) {
    return 'Em período de graça até $date.';
  }

  @override
  String get subscriptionGraceEnded =>
      'O período de graça terminou. A subscrição vai ser cancelada se não pagares.';

  @override
  String get subscriptionManageOnWeb =>
      'A mudança de plano e a não renovação fazem-se no site.';

  @override
  String get walletMpesa => 'M-Pesa';

  @override
  String get walletEmola => 'e-Mola';

  @override
  String get walletMkesh => 'mKesh';

  @override
  String get walletUnknown => 'Carteira móvel';

  @override
  String get payerSetCta => 'Definir pagador';

  @override
  String get payerChangeCta => 'Alterar pagador';

  @override
  String get payerFormTitle => 'Número pagador';

  @override
  String get payerFormMsisdnLabel => 'Número de telemóvel';

  @override
  String get payerFormMsisdnHint => '84 000 0012';

  @override
  String get payerFormMsisdnInvalid =>
      'Indica um número móvel válido de Moçambique (82 a 87).';

  @override
  String get payerFormWalletLabel => 'Carteira móvel';

  @override
  String get payerFormSave => 'Guardar pagador';

  @override
  String get payerSaved => 'Pagador atualizado.';

  @override
  String get payerConflictMessage =>
      'Há um pedido de pagamento em curso. Aguarda que seja concluído ou expire antes de mudar o pagador.';

  @override
  String get checkoutPayNowCta => 'Pagar agora';

  @override
  String get checkoutNeedsPayer => 'Define um pagador para poderes pagar.';

  @override
  String get checkoutSending => 'A enviar o pedido de pagamento...';

  @override
  String get checkoutWaitingTitle => 'Confirma no telemóvel';

  @override
  String checkoutWaitingMessage(String phone, String wallet) {
    return 'Enviámos um pedido de pagamento para $phone ($wallet). Confirma-o no teu telemóvel.';
  }

  @override
  String checkoutWaitingUntil(String time) {
    return 'Aguardamos a confirmação até $time.';
  }

  @override
  String get checkoutPaidMessage =>
      'Pagamento confirmado. A tua subscrição está ativa.';

  @override
  String get checkoutExpiredTitle => 'O pedido de pagamento expirou';

  @override
  String get checkoutExpiredMessage =>
      'Não recebemos a confirmação a tempo. Podes pedir um novo pagamento.';

  @override
  String get checkoutRetryCta => 'Pedir novo pagamento';

  @override
  String get checkoutRejectedMessage =>
      'O pagamento foi recusado (saldo, conta ou limite). Verifica a tua carteira ou muda o pagador.';

  @override
  String get checkoutUnknownMessage =>
      'Ainda não há uma resposta conclusiva. O estado atualiza-se sozinho; consulta esta página daqui a pouco.';

  @override
  String checkoutRateLimitedMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return 'Atingiste o limite de pedidos de pagamento. Tenta novamente daqui a $_temp0.';
  }

  @override
  String get checkoutRateLimitedNoWait =>
      'Atingiste o limite de pedidos de pagamento. Tenta novamente mais tarde.';

  @override
  String get checkoutNothingToPayMessage =>
      'Não há nada para pagar neste momento.';

  @override
  String get commonConfirm => 'Confirmar';

  @override
  String get commonStatusUnknown => 'Estado desconhecido';

  @override
  String get requestStatusDraft => 'Rascunho';

  @override
  String get requestStatusPublished => 'Publicado';

  @override
  String get requestStatusInNegotiation => 'Em negociação';

  @override
  String get requestStatusConfirmed => 'Confirmado';

  @override
  String get requestStatusInProgress => 'Em curso';

  @override
  String get requestStatusCompleted => 'Concluído';

  @override
  String get requestStatusCancelled => 'Cancelado';

  @override
  String get requestCancelledNotice => 'Pedido cancelado';

  @override
  String get proposalStatusSent => 'Enviada';

  @override
  String get proposalStatusAccepted => 'Aceite';

  @override
  String get proposalStatusRejected => 'Rejeitada';

  @override
  String get proposalStatusCancelled => 'Cancelada';

  @override
  String get proposalStatusExpired => 'Expirada';

  @override
  String get proposalStatusSuperseded => 'Substituída';

  @override
  String requestStepperSemantics(String label, int step, int total) {
    return 'Estado do pedido: $label, passo $step de $total';
  }

  @override
  String requestStepperProgress(int step, int total) {
    return '$step de $total';
  }

  @override
  String errorReference(String id) {
    return 'REF $id';
  }

  @override
  String ratingSemantics(String value) {
    return '$value de 5 estrelas';
  }

  @override
  String get pickerSearchHint => 'Pesquisar';

  @override
  String get pickerNoResults => 'Sem resultados para esta pesquisa.';

  @override
  String get navHome => 'Início';

  @override
  String get navDashboard => 'Painel';

  @override
  String get navAccount => 'Conta';

  @override
  String get accountTitle => 'Conta';

  @override
  String get accountRoleCustomer => 'Cliente';

  @override
  String get accountRoleProvider => 'Prestador';

  @override
  String get accountAppearance => 'Aparência';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get accountProviderProfile => 'O meu perfil';

  @override
  String get accountProviderProfileHint =>
      'Destaque, categorias, zonas e portfólio';

  @override
  String get accountSubscription => 'Subscrição';

  @override
  String get accountSubscriptionHint => 'Estado, pagador e pagamentos';

  @override
  String get versionUpdateLater => 'Agora não';

  @override
  String get versionUpdateShort => 'Atualizar';

  @override
  String get homeCustomerEyebrow => 'O meu painel';

  @override
  String get homeCustomerIntroTitle =>
      'Recebe orçamentos de profissionais verificados';

  @override
  String get homeCustomerIntroMessage =>
      'Publica o teu pedido e começa a receber orçamentos. Comparas e escolhes o que te convém.';

  @override
  String get homeProviderEyebrow => 'Painel do prestador';

  @override
  String get homeProviderSubscriptionLabel => 'Estado da subscrição';

  @override
  String homeProviderPeriodEnd(String date) {
    return 'Período até $date';
  }

  @override
  String get commonNext => 'Seguinte';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonClose => 'Fechar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonChoose => 'Escolher';

  @override
  String get requestWizardEyebrow => 'Novo pedido';

  @override
  String requestWizardProgress(int step, int total, String label) {
    return 'Passo $step de $total · $label';
  }

  @override
  String get requestStepCategory => 'Categoria';

  @override
  String get requestStepDetails => 'Descrição';

  @override
  String get requestStepAddress => 'Morada';

  @override
  String get requestStepReview => 'Rever';

  @override
  String get requestFormTitleHint =>
      'Ex.: Fuga de água por baixo do lava-loiça';

  @override
  String get requestFormDescriptionHelper =>
      'Opcional, mas ajuda a receber orçamentos mais precisos.';

  @override
  String get requestFormLine1Hint => 'Av. Julius Nyerere, bairro da Polana';

  @override
  String get requestFormLine2Helper => 'Opcional. Ex.: junto à farmácia.';

  @override
  String get requestFormDistrictNeedsProvince =>
      'Escolhe primeiro a província.';

  @override
  String get requestFormOfflineDisabled =>
      'Sem ligação à internet. Liga-te para publicar o pedido; o rascunho fica guardado.';

  @override
  String get requestReviewNotProvided => 'Não indicado';

  @override
  String get proposalsEmptyTitle => 'Ainda sem propostas';

  @override
  String get proposalsRequestEyebrow => 'Pedido';

  @override
  String proposalsRequestCategory(String name) {
    return 'Categoria: $name';
  }

  @override
  String proposalsRequestAddress(String address) {
    return 'Morada: $address';
  }

  @override
  String get proposalProviderFallback => 'Prestador';

  @override
  String proposalReceivedAt(String date) {
    return 'Recebida $date';
  }

  @override
  String get providerVerified => 'Verificado';

  @override
  String get providerPremium => 'Premium';

  @override
  String get subscriptionPlanEyebrow => 'Plano';

  @override
  String get subscriptionPriceMonthly => 'por mês';

  @override
  String subscriptionPeriodEnd(String date) {
    return 'Período até $date';
  }

  @override
  String get subscriptionOpenWeb => 'Abrir no site';

  @override
  String get subscriptionSeePlans => 'Ver planos no site';

  @override
  String get payerConfirmTitle => 'Alterar o número pagador?';

  @override
  String payerConfirmMessage(String phone, String wallet) {
    return 'Os próximos pedidos de pagamento vão para $phone ($wallet).';
  }

  @override
  String get bookingStatusConfirmed => 'Confirmada';

  @override
  String get bookingStatusInProgress => 'Em curso';

  @override
  String get bookingStatusCompleted => 'Concluída';

  @override
  String get bookingStatusCancelled => 'Cancelada';

  @override
  String get bookingStatusNoShow => 'Não compareceu';

  @override
  String get chargeStatusPushSent => 'Pedido enviado';

  @override
  String get chargeStatusAlreadyPending => 'Pedido em curso';

  @override
  String get chargeStatusPayerRejected => 'Pagamento recusado';

  @override
  String get chargeStatusOutcomeUnknown => 'Por confirmar';

  @override
  String get problemUnauthorized => 'A tua sessão expirou. Entra novamente.';

  @override
  String get problemBadRequest =>
      'Os dados enviados não são válidos. Verifica e tenta novamente.';

  @override
  String get problemForbidden => 'Não tens permissão para fazer isto.';

  @override
  String get problemSubscriptionRequired =>
      'Precisas de uma subscrição ativa para fazer isto.';

  @override
  String get problemNotFound =>
      'Não encontrámos o que procuras. Pode já não existir.';

  @override
  String get problemConflict =>
      'Isto já não é possível no estado atual. Atualiza e tenta novamente.';

  @override
  String get problemUnprocessable =>
      'Não foi possível aceitar estes dados. Verifica e tenta novamente.';

  @override
  String get problemRateLimited =>
      'Demasiados pedidos. Aguarda um pouco e tenta novamente.';

  @override
  String get problemServer =>
      'Algo correu mal do nosso lado. Tenta novamente daqui a pouco.';

  @override
  String get problemUploadTooLarge =>
      'O ficheiro é demasiado grande. Escolhe um mais pequeno.';

  @override
  String problemUploadTooLargeLimit(String limit) {
    return 'O ficheiro é demasiado grande (máximo $limit MB). Escolhe um mais pequeno.';
  }

  @override
  String get authRegisterButton => 'Criar conta';

  @override
  String get signInGateTitle => 'Entra para continuar';

  @override
  String get signInGateMessage =>
      'Podes explorar sem conta. Para publicares pedidos, receberes propostas e conversares, entra ou cria uma conta grátis.';

  @override
  String get accountAbout => 'Sobre o ServiMatch';

  @override
  String get guestHomeEyebrow => 'Serviços locais em Moçambique';

  @override
  String get guestHomeTitle =>
      'Encontra profissionais de confiança perto de ti';

  @override
  String get guestHomeMessage =>
      'Publica um pedido grátis e compara propostas de prestadores verificados, sem ligar a ninguém.';

  @override
  String get guestHomeCategoriesEyebrow => 'O que precisas?';

  @override
  String get guestHomeCategoriesTitle => 'Categorias';

  @override
  String get guestHomeProvidersEyebrow => 'Prestadores';

  @override
  String get guestHomeProvidersTitle => 'Prestadores em destaque';

  @override
  String get guestHomePricingEyebrow => 'Para prestadores';

  @override
  String get guestHomePricingTitle => 'Planos simples, sem letra miúda';

  @override
  String get guestHomeSeeAll => 'Ver todos';

  @override
  String get guestHomeSeePricing => 'Ver planos';

  @override
  String get registerTitle => 'Criar conta';

  @override
  String get registerSubtitle => 'Grátis e em menos de um minuto.';

  @override
  String get registerRoleLabel => 'Tipo de conta';

  @override
  String get registerRoleCustomer => 'Sou cliente';

  @override
  String get registerRoleProvider => 'Sou prestador';

  @override
  String get registerRoleCustomerHelp =>
      'Quero publicar pedidos e receber propostas.';

  @override
  String get registerRoleProviderHelp =>
      'Quero receber pedidos e enviar propostas.';

  @override
  String get registerName => 'Nome';

  @override
  String get registerNameError => 'Indica o teu nome, sem símbolos.';

  @override
  String get registerEmail => 'Email';

  @override
  String get registerEmailError => 'Indica um email válido.';

  @override
  String get registerPassword => 'Palavra-passe';

  @override
  String get registerPasswordHelp =>
      'Pelo menos 10 caracteres, com maiúscula, minúscula, número e caráter especial.';

  @override
  String get registerPasswordShow => 'Mostrar palavra-passe';

  @override
  String get registerPasswordHide => 'Esconder palavra-passe';

  @override
  String get registerSignInFailed =>
      'Não foi possível entrar com estes dados. Se já tens conta, entra com ela.';

  @override
  String get registerGoToLogin => 'Ir para Entrar';

  @override
  String get registerUnavailable =>
      'O registo na app está indisponível de momento. Podes criar a conta no site.';

  @override
  String get registerOpenWeb => 'Criar conta no site';

  @override
  String get loginEmailError => 'Indica o teu email.';

  @override
  String get loginPasswordError => 'Indica a tua palavra-passe.';

  @override
  String get loginInvalid => 'Email ou palavra-passe incorretos.';

  @override
  String get loginNotAllowed => 'Esta conta não pode ser usada na app.';

  @override
  String get loginUnavailable =>
      'O início de sessão na app está indisponível de momento. Podes entrar pelo browser.';

  @override
  String get loginInBrowser => 'Entrar pelo browser';

  @override
  String get loginForgot => 'Esqueceste-te da palavra-passe? Fala connosco';

  @override
  String get chat_tab => 'Conversas';

  @override
  String get chat_listTitle => 'Conversas';

  @override
  String get chat_threadTitleFallback => 'Conversa';

  @override
  String get chat_listEmptyTitle => 'Ainda não tens conversas';

  @override
  String get chat_listEmptyMessage =>
      'As conversas começam quando uma proposta é aceite. Volta aqui para falar com a outra parte.';

  @override
  String get chat_listNoMessages => 'Ainda sem mensagens';

  @override
  String chat_unreadBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mensagens por ler',
      one: '1 mensagem por ler',
    );
    return '$_temp0';
  }

  @override
  String chat_conversationSemantics(String name, String title) {
    return 'Conversa com $name, sobre $title';
  }

  @override
  String get chat_threadEmptyTitle => 'Ainda sem mensagens';

  @override
  String get chat_threadEmptyMessage =>
      'Escreve a primeira mensagem para começar a conversa.';

  @override
  String get chat_composerLabel => 'Escrever mensagem';

  @override
  String get chat_composerHint => 'Escreve uma mensagem…';

  @override
  String get chat_send => 'Enviar mensagem';

  @override
  String get chat_statusSending => 'A enviar…';

  @override
  String get chat_statusFailed => 'Não enviada';

  @override
  String get chat_statusSent => 'Enviada';

  @override
  String get chat_statusRead => 'Lida';

  @override
  String get chat_retrySend => 'Tentar novamente';

  @override
  String chat_pendingSemantics(String sender, String status, String body) {
    return '$sender, $status: $body';
  }

  @override
  String get chat_olderRetry => 'Tentar novamente';

  @override
  String get chat_subscribeCta => 'Ver subscrição';

  @override
  String chat_messageSemanticsNeutral(String time, String body) {
    return '$time: $body';
  }

  @override
  String get chat_olderLoading => 'A carregar mensagens anteriores';

  @override
  String get chat_mine => 'Tu';

  @override
  String get chat_otherParty => 'Outra parte';

  @override
  String chat_messageSemantics(String sender, String time, String body) {
    return '$sender, $time: $body';
  }

  @override
  String get customer_flow_tab => 'Pedidos';

  @override
  String get customer_flow_my_requests_title => 'Os meus pedidos';

  @override
  String get customer_flow_new_request_action => 'Publicar um pedido';

  @override
  String get customer_flow_filter_label => 'Filtrar por estado';

  @override
  String get customer_flow_filter_all => 'Todos';

  @override
  String get customer_flow_empty_title => 'Ainda não tens pedidos';

  @override
  String get customer_flow_empty_message =>
      'Publica o teu primeiro pedido e recebe orçamentos de prestadores.';

  @override
  String get customer_flow_empty_cta => 'Publicar um pedido';

  @override
  String get customer_flow_empty_filtered_title =>
      'Sem pedidos para este filtro';

  @override
  String get customer_flow_empty_filtered_message =>
      'Experimenta outro estado ou volta a ver todos.';

  @override
  String get customer_flow_empty_filtered_cta => 'Ver todos';

  @override
  String customer_flow_request_created(String date) {
    return 'Criado $date';
  }

  @override
  String get customer_flow_sort_label => 'Ordenar por';

  @override
  String get customer_flow_sort_price => 'Preço';

  @override
  String get customer_flow_sort_lead_time => 'Prazo';

  @override
  String get customer_flow_sort_rating => 'Avaliação';

  @override
  String get customer_flow_accept_action => 'Aceitar';

  @override
  String get customer_flow_accept_title => 'Aceitar esta proposta?';

  @override
  String get customer_flow_accept_message =>
      'As restantes propostas deste pedido deixam de estar disponíveis.';

  @override
  String get customer_flow_accept_confirm => 'Aceitar proposta';

  @override
  String get customer_flow_accept_success =>
      'Proposta aceite. O prestador foi informado.';

  @override
  String get customer_flow_accept_summary_provider => 'Prestador';

  @override
  String get customer_flow_accept_summary_price => 'Preço';

  @override
  String get customer_flow_accept_summary_lead_time => 'Prazo';

  @override
  String get customer_flow_accept_failed_title =>
      'Não foi possível aceitar a proposta';

  @override
  String get customer_flow_booking_title => 'Marcação';

  @override
  String get customer_flow_booking_eyebrow => 'Serviço';

  @override
  String customer_flow_booking_provider(String name) {
    return 'Com $name';
  }

  @override
  String customer_flow_booking_start(String date) {
    return 'Início previsto: $date';
  }

  @override
  String customer_flow_booking_end(String date) {
    return 'Fim previsto: $date';
  }

  @override
  String customer_flow_booking_completed_at(String date) {
    return 'Concluída em $date';
  }

  @override
  String get customer_flow_complete_action => 'Concluir serviço';

  @override
  String get customer_flow_complete_title => 'Concluir o serviço?';

  @override
  String get customer_flow_complete_message =>
      'Confirma que o serviço foi realizado. Depois podes avaliar o prestador.';

  @override
  String get customer_flow_complete_confirm => 'Concluir';

  @override
  String get customer_flow_complete_success => 'Serviço concluído.';

  @override
  String get customer_flow_complete_failed_title =>
      'Não foi possível concluir o serviço';

  @override
  String get customer_flow_review_action => 'Avaliar';

  @override
  String get customer_flow_review_title => 'Avaliar prestador';

  @override
  String customer_flow_review_heading(String name) {
    return 'Como correu com $name?';
  }

  @override
  String get customer_flow_review_rating_label => 'Avaliação';

  @override
  String customer_flow_review_star(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estrelas',
      one: '1 estrela',
    );
    return '$_temp0';
  }

  @override
  String get customer_flow_review_comment_label => 'Comentário (opcional)';

  @override
  String get customer_flow_review_submit => 'Enviar avaliação';

  @override
  String get customer_flow_review_not_ready =>
      'Esta marcação ainda não pode ser avaliada. Só é possível avaliar depois de concluída.';

  @override
  String get customer_flow_review_done_title => 'Obrigado pela avaliação!';

  @override
  String get customer_flow_review_done_message =>
      'A tua opinião ajuda outros clientes a escolher.';

  @override
  String get customer_flow_review_done_cta => 'Voltar aos meus pedidos';

  @override
  String get customer_flow_review_already => 'Já avaliaste esta marcação.';

  @override
  String get customer_flow_review_failed_title =>
      'Não foi possível enviar a avaliação';

  @override
  String get info_howItWorksTitle => 'Como funciona';

  @override
  String get info_howItWorksEyebrow => 'Como funciona';

  @override
  String get info_howItWorksHeading => 'Do pedido ao trabalho feito';

  @override
  String get info_howItWorksIntro =>
      'O cliente nunca paga para usar a plataforma. O prestador precisa de subscrição ativa para ser visível e enviar orçamentos.';

  @override
  String get info_personaCustomer => 'Sou cliente';

  @override
  String get info_personaProvider => 'Sou profissional';

  @override
  String get info_customerStep1Title => 'Descreve o pedido';

  @override
  String get info_customerStep1Text =>
      'Categoria, detalhes e morada, sem conta obrigatória até publicares.';

  @override
  String get info_customerStep2Title => 'Recebe orçamentos';

  @override
  String get info_customerStep2Text =>
      'Prestadores elegíveis da tua zona respondem com preço e prazo.';

  @override
  String get info_customerStep3Title => 'Compara e aceita';

  @override
  String get info_customerStep3Text =>
      'Vê avaliações, conversa e escolhe o orçamento certo. O resto combina-se diretamente.';

  @override
  String get info_providerStep1Title => 'Ativa a subscrição';

  @override
  String get info_providerStep1Text =>
      'Escolhe um plano e define categorias e zonas de atuação para passares a ser visível.';

  @override
  String get info_providerStep2Title => 'Recebe pedidos elegíveis';

  @override
  String get info_providerStep2Text =>
      'Os pedidos da tua categoria e zona chegam à tua caixa de entrada.';

  @override
  String get info_providerStep3Title => 'Envia orçamentos';

  @override
  String get info_providerStep3Text =>
      'Propõe preço e prazo, conversa com o cliente e fecha o serviço.';

  @override
  String get info_pricingTitle => 'Planos e preços';

  @override
  String get info_pricingIntro =>
      'O cliente nunca paga para usar o ServiMatch. A subscrição do prestador mantém o perfil visível, elegível para pedidos e a poder enviar orçamentos.';

  @override
  String get info_pricingEmpty => 'Ainda não há planos disponíveis';

  @override
  String get info_faqTitle => 'Perguntas frequentes';

  @override
  String get info_faqCustomers => 'Para clientes';

  @override
  String get info_faqProviders => 'Para prestadores';

  @override
  String get info_faqFreeQ => 'É mesmo grátis publicar um pedido?';

  @override
  String get info_faqFreeA =>
      'Sim, sempre. Publicar pedidos, receber propostas, conversar com prestadores e avaliar é grátis para clientes, sem limite.';

  @override
  String get info_faqTrustQ => 'Como sei se um prestador é de confiança?';

  @override
  String get info_faqTrustA =>
      'Todos os perfis passam por aprovação manual. Vê as avaliações (só de trabalhos concluídos), o selo de verificação e o histórico na plataforma.';

  @override
  String get info_faqCancelQ => 'Posso cancelar um pedido?';

  @override
  String get info_faqCancelA =>
      'Sim, a partir do detalhe do pedido, enquanto ainda não tiveres aceitado uma proposta.';

  @override
  String get info_faqMatchingQ => 'Como recebo pedidos?';

  @override
  String get info_faqMatchingA =>
      'Recebes pedidos elegíveis com base na tua subscrição ativa e nas categorias e zonas de atuação do teu perfil.';

  @override
  String get info_faqPlanQ => 'Posso mudar de plano?';

  @override
  String get info_faqPlanA =>
      'Sim, a qualquer momento em \"A minha subscrição\". A mudança aplica-se no início do período seguinte.';

  @override
  String get info_faqPaymentQ => 'Como e quando recebo o pagamento do serviço?';

  @override
  String get info_faqPaymentA =>
      'O pagamento do serviço é combinado diretamente com o cliente, fora da plataforma. A subscrição é o único valor pago ao ServiMatch.';

  @override
  String get info_aboutLink => 'Sobre nós';

  @override
  String get info_contactLink => 'Contactos';

  @override
  String get info_termsLink => 'Termos e condições';

  @override
  String get info_privacyLink => 'Política de privacidade';

  @override
  String get provider_profile_title => 'O meu perfil';

  @override
  String get provider_profile_verified => 'Perfil verificado';

  @override
  String get provider_profile_not_verified => 'Perfil ainda não verificado';

  @override
  String get provider_profile_headline_label => 'Frase de destaque';

  @override
  String get provider_profile_headline_hint =>
      'Ex.: Canalizador com 10 anos de experiência';

  @override
  String get provider_profile_headline_required =>
      'Escreve uma frase de destaque.';

  @override
  String get provider_profile_bio_label => 'Sobre o teu trabalho';

  @override
  String get provider_profile_bio_helper => 'Visível no teu perfil público.';

  @override
  String get provider_profile_categories_title => 'Categorias';

  @override
  String get provider_profile_categories_empty =>
      'Ainda não escolheste categorias.';

  @override
  String get provider_profile_categories_choose => 'Escolher categorias';

  @override
  String get provider_profile_categories_edit => 'Alterar categorias';

  @override
  String get provider_profile_districts_title => 'Distritos de atuação';

  @override
  String get provider_profile_districts_empty =>
      'Ainda não escolheste distritos.';

  @override
  String get provider_profile_districts_choose => 'Escolher distritos';

  @override
  String get provider_profile_districts_edit => 'Alterar distritos';

  @override
  String get provider_profile_plan_hint =>
      'Categorias, distritos e fotos estão limitados pelo teu plano.';

  @override
  String get provider_profile_picker_done => 'Concluir';

  @override
  String provider_profile_picker_selected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionadas',
      one: '1 selecionada',
      zero: 'Nenhuma selecionada',
    );
    return '$_temp0';
  }

  @override
  String provider_profile_remove_item(String name) {
    return 'Remover $name';
  }

  @override
  String get provider_profile_portfolio_title => 'Portefólio';

  @override
  String get provider_profile_portfolio_empty =>
      'Ainda não tens fotos. Mostra o teu trabalho aos clientes.';

  @override
  String get provider_profile_portfolio_add => 'Adicionar foto';

  @override
  String get provider_profile_portfolio_uploading => 'A enviar foto';

  @override
  String get provider_profile_portfolio_failed =>
      'Falhou o envio. Toca para tentar novamente.';

  @override
  String get provider_profile_portfolio_retry => 'Tentar enviar de novo';

  @override
  String get provider_profile_portfolio_remove => 'Remover foto';

  @override
  String get provider_profile_portfolio_photo => 'Foto do portefólio';

  @override
  String get provider_profile_portfolio_pick_failed =>
      'Não foi possível abrir a galeria.';

  @override
  String get provider_profile_portfolio_unsupported_type =>
      'Formato de foto não suportado. Escolhe uma imagem JPEG, PNG ou WebP.';

  @override
  String get provider_profile_portfolio_pending =>
      'Aguarda o fim do envio das fotos ou remove as que falharam para guardar.';

  @override
  String get provider_profile_save => 'Guardar alterações';

  @override
  String get provider_profile_saving => 'A guardar';

  @override
  String get provider_profile_saved => 'Alterações guardadas.';

  @override
  String get provider_profile_save_confirm_title =>
      'Alguns itens vão ser removidos';

  @override
  String provider_profile_save_confirm_categories(String names) {
    return 'Estas categorias não podem ser mantidas por esta edição e serão removidas: $names.';
  }

  @override
  String provider_profile_save_confirm_message(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'As $count fotos que já tens no portefólio não podem ser mantidas individualmente',
      one:
          'A foto que já tens no portefólio não pode ser mantida individualmente',
    );
    return '$_temp0. Ao guardar, o portefólio fica só com as fotos novas desta edição.';
  }

  @override
  String get provider_profile_save_confirm_action => 'Guardar mesmo assim';

  @override
  String get provider_profile_discard_title => 'Descartar alterações?';

  @override
  String get provider_profile_discard_message =>
      'Tens alterações por guardar. Se saíres, perdem-se.';

  @override
  String get provider_profile_discard_action => 'Descartar';

  @override
  String get provider_profile_reload_message =>
      'Tens alterações por guardar. Ao recarregar, perdem-se.';

  @override
  String get provider_work_tab_requests => 'Pedidos';

  @override
  String get provider_work_tab_proposals => 'Propostas';

  @override
  String get provider_work_inbox_title => 'Pedidos elegíveis';

  @override
  String get provider_work_inbox_empty_title =>
      'Sem pedidos elegíveis de momento';

  @override
  String get provider_work_inbox_empty_message =>
      'Assim que houver um pedido novo na tua categoria e zona, aparece aqui.';

  @override
  String provider_work_published_at(String date) {
    return 'Publicado $date';
  }

  @override
  String provider_work_proposal_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count propostas',
      one: '1 proposta',
      zero: 'Sem propostas',
    );
    return '$_temp0';
  }

  @override
  String get provider_work_zone_unknown => 'Zona não indicada';

  @override
  String get provider_work_detail_title => 'Pedido';

  @override
  String get provider_work_detail_zone => 'Zona';

  @override
  String get provider_work_detail_zone_note =>
      'Só mostramos a zona do pedido, não a morada exata.';

  @override
  String get provider_work_detail_description => 'Descrição';

  @override
  String get provider_work_detail_urgency => 'Urgência';

  @override
  String get provider_work_detail_photos => 'Fotografias';

  @override
  String get provider_work_detail_photo_label => 'Fotografia do pedido';

  @override
  String get provider_work_detail_closed =>
      'Este pedido já não recebe propostas.';

  @override
  String get provider_work_send_cta => 'Enviar orçamento';

  @override
  String get provider_work_send_title => 'Enviar orçamento';

  @override
  String provider_work_send_request_label(String title) {
    return 'Pedido: $title';
  }

  @override
  String get provider_work_send_price_label => 'Preço (MZN)';

  @override
  String get provider_work_send_price_hint => 'Ex.: 1500,00';

  @override
  String get provider_work_send_price_invalid =>
      'Introduz um preço válido, por exemplo 1500,00.';

  @override
  String get provider_work_send_description_label => 'Descrição do orçamento';

  @override
  String get provider_work_send_description_required =>
      'Descreve o que está incluído no orçamento.';

  @override
  String get provider_work_send_lead_time_label => 'Prazo estimado (dias)';

  @override
  String get provider_work_send_lead_time_invalid =>
      'Indica um número de dias inteiro, por exemplo 3.';

  @override
  String get provider_work_send_valid_until_label => 'Válido até (opcional)';

  @override
  String get provider_work_send_valid_until_none => 'Sem data limite';

  @override
  String get provider_work_send_valid_until_clear => 'Remover data limite';

  @override
  String get provider_work_send_preview_action => 'Pré-visualizar';

  @override
  String get provider_work_send_preview_title => 'Assim vê o cliente';

  @override
  String get provider_work_send_preview_provider_fallback => 'O teu perfil';

  @override
  String provider_work_send_preview_valid_until(String date) {
    return 'Válido até $date';
  }

  @override
  String get provider_work_send_edit => 'Editar';

  @override
  String get provider_work_send_submit => 'Enviar orçamento';

  @override
  String get provider_work_send_sent => 'Orçamento enviado.';

  @override
  String get provider_work_mine_title => 'As minhas propostas';

  @override
  String get provider_work_mine_empty_title => 'Ainda sem propostas enviadas';

  @override
  String get provider_work_mine_empty_message =>
      'As propostas que enviares aparecem aqui com o respetivo estado.';

  @override
  String get provider_work_mine_request_fallback => 'Pedido sem título';

  @override
  String provider_work_mine_sent_at(String date) {
    return 'Enviada $date';
  }

  @override
  String provider_work_mine_valid_until(String date) {
    return 'Válida até $date';
  }

  @override
  String get provider_work_gate_title =>
      'Subscrição inativa ou perfil por aprovar';

  @override
  String get provider_work_gate_message =>
      'Para ver pedidos e enviar orçamentos, o teu perfil tem de estar aprovado e a subscrição ativa.';

  @override
  String get provider_work_gate_subscription_action => 'Ver a subscrição';

  @override
  String get provider_work_gate_profile_action => 'Ver o meu perfil';

  @override
  String get search_title => 'Encontrar prestadores';

  @override
  String get search_hint => 'Pesquisar por serviço ou nome';

  @override
  String get search_filtersButton => 'Filtros';

  @override
  String search_filtersButtonCount(int count) {
    return 'Filtros ($count)';
  }

  @override
  String get search_filtersTitle => 'Filtros';

  @override
  String get search_filtersApply => 'Ver resultados';

  @override
  String get search_filtersClear => 'Limpar filtros';

  @override
  String get search_categoriesAction => 'Categorias';

  @override
  String get search_filterCategory => 'Categoria';

  @override
  String get search_filterProvince => 'Província';

  @override
  String get search_filterDistrict => 'Distrito';

  @override
  String get search_filterDistrictHint => 'Escolha primeiro a província';

  @override
  String get search_filterMinRating => 'Avaliação mínima';

  @override
  String get search_ratingAny => 'Qualquer';

  @override
  String get search_rating4 => '4,0 ou mais';

  @override
  String get search_rating45 => '4,5 ou mais';

  @override
  String get search_filterBadges => 'Selos';

  @override
  String get search_verified => 'Verificado';

  @override
  String get search_premium => 'Premium';

  @override
  String get search_sortLabel => 'Ordenar por';

  @override
  String get search_sortRelevance => 'Relevância';

  @override
  String get search_sortRating => 'Melhor avaliação';

  @override
  String search_removeFilter(String name) {
    return 'Remover filtro $name';
  }

  @override
  String get search_emptyTitle => 'Sem prestadores para estes filtros';

  @override
  String get search_emptyFiltered => 'Tente alargar os filtros escolhidos.';

  @override
  String get search_emptyNone => 'Ainda não há prestadores disponíveis.';

  @override
  String get search_noReviewsYet => 'Ainda sem avaliações';

  @override
  String get search_categoriesTitle => 'Todas as categorias';

  @override
  String get search_categoriesIntro =>
      'Escolha uma categoria para ver os prestadores disponíveis.';

  @override
  String get search_categoriesEmptyTitle => 'Sem categorias disponíveis';

  @override
  String get search_categoriesEmptyDescription =>
      'Volte a tentar dentro de momentos.';

  @override
  String search_categoriesSeeProviders(String name) {
    return 'Ver prestadores de $name';
  }

  @override
  String get search_providerTitle => 'Prestador';

  @override
  String get search_aboutTitle => 'Sobre';

  @override
  String get search_noBio =>
      'Este prestador ainda não adicionou uma descrição.';

  @override
  String get search_zonesTitle => 'Zonas de atuação';

  @override
  String get search_portfolioTitle => 'Trabalhos realizados';

  @override
  String search_reviewsTitle(int count) {
    return 'Avaliações ($count)';
  }

  @override
  String get search_reviewsEmptyTitle => 'Ainda sem avaliações';

  @override
  String get search_reviewsEmptyDescription =>
      'Este prestador ainda não tem avaliações.';

  @override
  String search_distributionRow(int stars, int count) {
    return '$stars estrelas: $count';
  }

  @override
  String get search_providerResponse => 'Resposta do prestador';

  @override
  String search_memberSince(String date) {
    return 'No ServiMatch desde $date';
  }

  @override
  String get search_requestQuote => 'Pedir orçamento';

  @override
  String get search_chooseCategoryTitle => 'Para que serviço?';

  @override
  String get subscription_see_plans => 'Ver planos';

  @override
  String get subscription_plans_title => 'Planos';

  @override
  String get subscription_plans_intro =>
      'Escolhe o plano do teu negócio. O pagamento é pedido por push no teu telemóvel.';

  @override
  String get subscription_plans_empty_title => 'Sem planos disponíveis';

  @override
  String get subscription_plans_empty_message =>
      'Não há planos ativos neste momento. Tenta mais tarde.';

  @override
  String get subscription_interval_monthly => 'por mês';

  @override
  String get subscription_interval_unknown => 'por período';

  @override
  String get subscription_plan_categories_unlimited => 'Categorias ilimitadas';

  @override
  String subscription_plan_categories_max(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Até $count categorias',
      one: 'Até 1 categoria',
    );
    return '$_temp0';
  }

  @override
  String get subscription_plan_areas_unlimited => 'Zonas de atuação ilimitadas';

  @override
  String subscription_plan_areas_max(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Até $count zonas de atuação',
      one: 'Até 1 zona de atuação',
    );
    return '$_temp0';
  }

  @override
  String get subscription_plan_boost =>
      'Mais destaque nos resultados de pesquisa';

  @override
  String get subscription_plan_badge => 'Selo de prestador no perfil';

  @override
  String get subscription_plan_choose => 'Escolher este plano';

  @override
  String subscription_subscribe_title(String plan) {
    return 'Subscrever $plan';
  }

  @override
  String get subscription_subscribe_hint =>
      'Enviamos um pedido de pagamento por push para este número. Tens 15 minutos para o confirmar no telemóvel.';

  @override
  String get subscription_subscribe_cta => 'Enviar pedido de pagamento';

  @override
  String get subscription_push_active =>
      'Já existe um pedido de pagamento em curso. Conclui-o no telemóvel ou aguarda que expire.';

  @override
  String get subscription_change_payer_cta => 'Mudar de pagador';

  @override
  String get subscription_non_renewal_cta => 'Não renovar';

  @override
  String get subscription_resume_renewal_cta => 'Retomar renovação';

  @override
  String get subscription_non_renewal_confirm_title =>
      'Não renovar a subscrição?';

  @override
  String subscription_non_renewal_confirm_message(String date) {
    return 'A subscrição mantém-se ativa até $date e termina nessa data, sem nova cobrança. Podes retomar a renovação antes disso.';
  }

  @override
  String get subscription_non_renewal_confirm_message_no_date =>
      'A subscrição mantém-se ativa até ao fim do período atual e termina nessa data, sem nova cobrança. Podes retomar a renovação antes disso.';

  @override
  String subscription_non_renewal_active(String date) {
    return 'Não vai renovar. O acesso mantém-se até $date.';
  }

  @override
  String get subscription_non_renewal_active_no_date =>
      'Não vai renovar. O acesso mantém-se até ao fim do período atual.';

  @override
  String get subscription_non_renewal_declared => 'Não renovação registada.';

  @override
  String get subscription_renewal_resumed => 'Renovação retomada.';

  @override
  String get subscription_change_plan_on_web =>
      'A mudança de plano faz-se no site.';
}
