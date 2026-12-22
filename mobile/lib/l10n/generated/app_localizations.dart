import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'ServiMatch'**
  String get appTitle;

  /// No description provided for @commonRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In pt, this message translates to:
  /// **'Guardar'**
  String get commonSave;

  /// No description provided for @commonLoading.
  ///
  /// In pt, this message translates to:
  /// **'A carregar...'**
  String get commonLoading;

  /// No description provided for @commonOfflineTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sem ligação à internet'**
  String get commonOfflineTitle;

  /// No description provided for @commonOfflineMessage.
  ///
  /// In pt, this message translates to:
  /// **'Verifica a tua ligação e tenta novamente.'**
  String get commonOfflineMessage;

  /// No description provided for @commonGenericErrorTitle.
  ///
  /// In pt, this message translates to:
  /// **'Algo correu mal'**
  String get commonGenericErrorTitle;

  /// No description provided for @commonGenericErrorMessage.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir o pedido. Tenta novamente.'**
  String get commonGenericErrorMessage;

  /// No description provided for @commonEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Nada para mostrar'**
  String get commonEmptyTitle;

  /// No description provided for @commonUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Desconhecido'**
  String get commonUnknown;

  /// No description provided for @authLoginTitle.
  ///
  /// In pt, this message translates to:
  /// **'Entrar no ServiMatch'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Encontra prestadores de confiança perto de ti.'**
  String get authLoginSubtitle;

  /// No description provided for @authLoginButton.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get authLoginButton;

  /// No description provided for @authLoggingIn.
  ///
  /// In pt, this message translates to:
  /// **'A abrir sessão...'**
  String get authLoggingIn;

  /// No description provided for @authCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Início de sessão cancelado.'**
  String get authCancelled;

  /// No description provided for @authSessionExpired.
  ///
  /// In pt, this message translates to:
  /// **'A tua sessão expirou. Entra novamente.'**
  String get authSessionExpired;

  /// No description provided for @authLogout.
  ///
  /// In pt, this message translates to:
  /// **'Terminar sessão'**
  String get authLogout;

  /// No description provided for @versionUpdateRequiredTitle.
  ///
  /// In pt, this message translates to:
  /// **'Atualização necessária'**
  String get versionUpdateRequiredTitle;

  /// No description provided for @versionUpdateRequiredMessage.
  ///
  /// In pt, this message translates to:
  /// **'Esta versão da app já não é suportada. Atualiza para continuares a usar o ServiMatch.'**
  String get versionUpdateRequiredMessage;

  /// No description provided for @versionUpdateButton.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar agora'**
  String get versionUpdateButton;

  /// No description provided for @versionUpdateRecommendedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Existe uma nova versão do ServiMatch disponível.'**
  String get versionUpdateRecommendedMessage;

  /// No description provided for @homeCustomerGreeting.
  ///
  /// In pt, this message translates to:
  /// **'Olá, {name}'**
  String homeCustomerGreeting(String name);

  /// No description provided for @homeCreateRequestCta.
  ///
  /// In pt, this message translates to:
  /// **'Publicar pedido'**
  String get homeCreateRequestCta;

  /// No description provided for @homeSearchProvidersCta.
  ///
  /// In pt, this message translates to:
  /// **'Procurar profissionais'**
  String get homeSearchProvidersCta;

  /// No description provided for @homeProviderComingSoonTitle.
  ///
  /// In pt, this message translates to:
  /// **'Área do prestador'**
  String get homeProviderComingSoonTitle;

  /// No description provided for @homeProviderComingSoonMessage.
  ///
  /// In pt, this message translates to:
  /// **'A caixa de entrada de pedidos para prestadores chega numa próxima versão.'**
  String get homeProviderComingSoonMessage;

  /// No description provided for @requestFormTitle.
  ///
  /// In pt, this message translates to:
  /// **'Publicar um pedido'**
  String get requestFormTitle;

  /// No description provided for @requestFormCategoryLabel.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get requestFormCategoryLabel;

  /// No description provided for @requestFormTitleLabel.
  ///
  /// In pt, this message translates to:
  /// **'Título do pedido'**
  String get requestFormTitleLabel;

  /// No description provided for @requestFormDescriptionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get requestFormDescriptionLabel;

  /// No description provided for @requestFormCityLabel.
  ///
  /// In pt, this message translates to:
  /// **'Localidade'**
  String get requestFormCityLabel;

  /// No description provided for @requestFormProvinceLabel.
  ///
  /// In pt, this message translates to:
  /// **'Província'**
  String get requestFormProvinceLabel;

  /// No description provided for @requestFormDistrictLabel.
  ///
  /// In pt, this message translates to:
  /// **'Distrito'**
  String get requestFormDistrictLabel;

  /// No description provided for @requestFormLine1Label.
  ///
  /// In pt, this message translates to:
  /// **'Rua/avenida e bairro'**
  String get requestFormLine1Label;

  /// No description provided for @requestFormLine2Label.
  ///
  /// In pt, this message translates to:
  /// **'Ponto de referência'**
  String get requestFormLine2Label;

  /// No description provided for @requestFormUrgencyLabel.
  ///
  /// In pt, this message translates to:
  /// **'Urgência'**
  String get requestFormUrgencyLabel;

  /// No description provided for @requestFormSubmit.
  ///
  /// In pt, this message translates to:
  /// **'Publicar pedido'**
  String get requestFormSubmit;

  /// No description provided for @requestFormSubmitting.
  ///
  /// In pt, this message translates to:
  /// **'A publicar...'**
  String get requestFormSubmitting;

  /// No description provided for @requestFormSuccess.
  ///
  /// In pt, this message translates to:
  /// **'Pedido publicado com sucesso.'**
  String get requestFormSuccess;

  /// No description provided for @requestFormValidationRequired.
  ///
  /// In pt, this message translates to:
  /// **'Campo obrigatório.'**
  String get requestFormValidationRequired;

  /// No description provided for @requestFormValidationTitleLength.
  ///
  /// In pt, this message translates to:
  /// **'O título deve ter entre 3 e 140 carateres.'**
  String get requestFormValidationTitleLength;

  /// No description provided for @urgencyLow.
  ///
  /// In pt, this message translates to:
  /// **'Sem pressa'**
  String get urgencyLow;

  /// No description provided for @urgencyNormal.
  ///
  /// In pt, this message translates to:
  /// **'Normal'**
  String get urgencyNormal;

  /// No description provided for @urgencyHigh.
  ///
  /// In pt, this message translates to:
  /// **'Alta'**
  String get urgencyHigh;

  /// No description provided for @urgencyUrgent.
  ///
  /// In pt, this message translates to:
  /// **'Urgente'**
  String get urgencyUrgent;

  /// No description provided for @proposalsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Orçamentos'**
  String get proposalsTitle;

  /// No description provided for @proposalsEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Assim que um prestador enviar um orçamento, aparece aqui.'**
  String get proposalsEmptyMessage;

  /// No description provided for @proposalsCountLabel.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Sem propostas} one{1 proposta} other{{count} propostas}}'**
  String proposalsCountLabel(int count);

  /// No description provided for @proposalPriceLabel.
  ///
  /// In pt, this message translates to:
  /// **'Preço'**
  String get proposalPriceLabel;

  /// No description provided for @proposalLeadTimeLabel.
  ///
  /// In pt, this message translates to:
  /// **'{days, plural, one{Prazo: 1 dia} other{Prazo: {days} dias}}'**
  String proposalLeadTimeLabel(int days);

  /// No description provided for @subscriptionRequiredTitle.
  ///
  /// In pt, this message translates to:
  /// **'Subscrição necessária'**
  String get subscriptionRequiredTitle;

  /// No description provided for @subscriptionRequiredMessage.
  ///
  /// In pt, this message translates to:
  /// **'Precisas de uma subscrição ativa para usar esta funcionalidade.'**
  String get subscriptionRequiredMessage;

  /// No description provided for @homeProviderSubscriptionCta.
  ///
  /// In pt, this message translates to:
  /// **'A minha subscrição'**
  String get homeProviderSubscriptionCta;

  /// No description provided for @subscriptionTitle.
  ///
  /// In pt, this message translates to:
  /// **'A minha subscrição'**
  String get subscriptionTitle;

  /// No description provided for @subscriptionNoneTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sem subscrição'**
  String get subscriptionNoneTitle;

  /// No description provided for @subscriptionNoneMessage.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tens uma subscrição. Escolhe um plano para começar a receber pedidos.'**
  String get subscriptionNoneMessage;

  /// No description provided for @subscriptionStatusLabel.
  ///
  /// In pt, this message translates to:
  /// **'Estado'**
  String get subscriptionStatusLabel;

  /// No description provided for @subscriptionStatusPending.
  ///
  /// In pt, this message translates to:
  /// **'Pendente'**
  String get subscriptionStatusPending;

  /// No description provided for @subscriptionStatusActive.
  ///
  /// In pt, this message translates to:
  /// **'Ativa'**
  String get subscriptionStatusActive;

  /// No description provided for @subscriptionStatusPastDue.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento em atraso'**
  String get subscriptionStatusPastDue;

  /// No description provided for @subscriptionStatusCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get subscriptionStatusCancelled;

  /// No description provided for @subscriptionStatusUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Estado desconhecido'**
  String get subscriptionStatusUnknown;

  /// No description provided for @subscriptionPriceLabel.
  ///
  /// In pt, this message translates to:
  /// **'Preço mensal'**
  String get subscriptionPriceLabel;

  /// No description provided for @subscriptionPeriodEndLabel.
  ///
  /// In pt, this message translates to:
  /// **'Período até'**
  String get subscriptionPeriodEndLabel;

  /// No description provided for @subscriptionPayerLabel.
  ///
  /// In pt, this message translates to:
  /// **'Pagador'**
  String get subscriptionPayerLabel;

  /// No description provided for @subscriptionPayerNone.
  ///
  /// In pt, this message translates to:
  /// **'Sem pagador definido'**
  String get subscriptionPayerNone;

  /// No description provided for @subscriptionGraceActive.
  ///
  /// In pt, this message translates to:
  /// **'Em período de graça até {date}.'**
  String subscriptionGraceActive(String date);

  /// No description provided for @subscriptionGraceEnded.
  ///
  /// In pt, this message translates to:
  /// **'O período de graça terminou. A subscrição vai ser cancelada se não pagares.'**
  String get subscriptionGraceEnded;

  /// No description provided for @subscriptionManageOnWeb.
  ///
  /// In pt, this message translates to:
  /// **'A mudança de plano e a não renovação fazem-se no site.'**
  String get subscriptionManageOnWeb;

  /// No description provided for @walletMpesa.
  ///
  /// In pt, this message translates to:
  /// **'M-Pesa'**
  String get walletMpesa;

  /// No description provided for @walletEmola.
  ///
  /// In pt, this message translates to:
  /// **'e-Mola'**
  String get walletEmola;

  /// No description provided for @walletMkesh.
  ///
  /// In pt, this message translates to:
  /// **'mKesh'**
  String get walletMkesh;

  /// No description provided for @walletUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Carteira móvel'**
  String get walletUnknown;

  /// No description provided for @payerSetCta.
  ///
  /// In pt, this message translates to:
  /// **'Definir pagador'**
  String get payerSetCta;

  /// No description provided for @payerChangeCta.
  ///
  /// In pt, this message translates to:
  /// **'Alterar pagador'**
  String get payerChangeCta;

  /// No description provided for @payerFormTitle.
  ///
  /// In pt, this message translates to:
  /// **'Número pagador'**
  String get payerFormTitle;

  /// No description provided for @payerFormMsisdnLabel.
  ///
  /// In pt, this message translates to:
  /// **'Número de telemóvel'**
  String get payerFormMsisdnLabel;

  /// No description provided for @payerFormMsisdnHint.
  ///
  /// In pt, this message translates to:
  /// **'84 000 0012'**
  String get payerFormMsisdnHint;

  /// No description provided for @payerFormMsisdnInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Indica um número móvel válido de Moçambique (82 a 87).'**
  String get payerFormMsisdnInvalid;

  /// No description provided for @payerFormWalletLabel.
  ///
  /// In pt, this message translates to:
  /// **'Carteira móvel'**
  String get payerFormWalletLabel;

  /// No description provided for @payerFormSave.
  ///
  /// In pt, this message translates to:
  /// **'Guardar pagador'**
  String get payerFormSave;

  /// No description provided for @payerSaved.
  ///
  /// In pt, this message translates to:
  /// **'Pagador atualizado.'**
  String get payerSaved;

  /// No description provided for @payerConflictMessage.
  ///
  /// In pt, this message translates to:
  /// **'Há um pedido de pagamento em curso. Aguarda que seja concluído ou expire antes de mudar o pagador.'**
  String get payerConflictMessage;

  /// No description provided for @checkoutPayNowCta.
  ///
  /// In pt, this message translates to:
  /// **'Pagar agora'**
  String get checkoutPayNowCta;

  /// No description provided for @checkoutNeedsPayer.
  ///
  /// In pt, this message translates to:
  /// **'Define um pagador para poderes pagar.'**
  String get checkoutNeedsPayer;

  /// No description provided for @checkoutSending.
  ///
  /// In pt, this message translates to:
  /// **'A enviar o pedido de pagamento...'**
  String get checkoutSending;

  /// No description provided for @checkoutWaitingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Confirma no telemóvel'**
  String get checkoutWaitingTitle;

  /// No description provided for @checkoutWaitingMessage.
  ///
  /// In pt, this message translates to:
  /// **'Enviámos um pedido de pagamento para {phone} ({wallet}). Confirma-o no teu telemóvel.'**
  String checkoutWaitingMessage(String phone, String wallet);

  /// No description provided for @checkoutWaitingUntil.
  ///
  /// In pt, this message translates to:
  /// **'Aguardamos a confirmação até {time}.'**
  String checkoutWaitingUntil(String time);

  /// No description provided for @checkoutPaidMessage.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento confirmado. A tua subscrição está ativa.'**
  String get checkoutPaidMessage;

  /// No description provided for @checkoutExpiredTitle.
  ///
  /// In pt, this message translates to:
  /// **'O pedido de pagamento expirou'**
  String get checkoutExpiredTitle;

  /// No description provided for @checkoutExpiredMessage.
  ///
  /// In pt, this message translates to:
  /// **'Não recebemos a confirmação a tempo. Podes pedir um novo pagamento.'**
  String get checkoutExpiredMessage;

  /// No description provided for @checkoutRetryCta.
  ///
  /// In pt, this message translates to:
  /// **'Pedir novo pagamento'**
  String get checkoutRetryCta;

  /// No description provided for @checkoutRejectedMessage.
  ///
  /// In pt, this message translates to:
  /// **'O pagamento foi recusado (saldo, conta ou limite). Verifica a tua carteira ou muda o pagador.'**
  String get checkoutRejectedMessage;

  /// No description provided for @checkoutUnknownMessage.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há uma resposta conclusiva. O estado atualiza-se sozinho; consulta esta página daqui a pouco.'**
  String get checkoutUnknownMessage;

  /// No description provided for @checkoutRateLimitedMessage.
  ///
  /// In pt, this message translates to:
  /// **'Atingiste o limite de pedidos de pagamento. Tenta novamente daqui a {minutes, plural, one{1 minuto} other{{minutes} minutos}}.'**
  String checkoutRateLimitedMessage(int minutes);

  /// No description provided for @checkoutRateLimitedNoWait.
  ///
  /// In pt, this message translates to:
  /// **'Atingiste o limite de pedidos de pagamento. Tenta novamente mais tarde.'**
  String get checkoutRateLimitedNoWait;

  /// No description provided for @checkoutNothingToPayMessage.
  ///
  /// In pt, this message translates to:
  /// **'Não há nada para pagar neste momento.'**
  String get checkoutNothingToPayMessage;

  /// No description provided for @commonConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Confirmar'**
  String get commonConfirm;

  /// No description provided for @commonStatusUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Estado desconhecido'**
  String get commonStatusUnknown;

  /// No description provided for @requestStatusDraft.
  ///
  /// In pt, this message translates to:
  /// **'Rascunho'**
  String get requestStatusDraft;

  /// No description provided for @requestStatusPublished.
  ///
  /// In pt, this message translates to:
  /// **'Publicado'**
  String get requestStatusPublished;

  /// No description provided for @requestStatusInNegotiation.
  ///
  /// In pt, this message translates to:
  /// **'Em negociação'**
  String get requestStatusInNegotiation;

  /// No description provided for @requestStatusConfirmed.
  ///
  /// In pt, this message translates to:
  /// **'Confirmado'**
  String get requestStatusConfirmed;

  /// No description provided for @requestStatusInProgress.
  ///
  /// In pt, this message translates to:
  /// **'Em curso'**
  String get requestStatusInProgress;

  /// No description provided for @requestStatusCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Concluído'**
  String get requestStatusCompleted;

  /// No description provided for @requestStatusCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelado'**
  String get requestStatusCancelled;

  /// No description provided for @requestCancelledNotice.
  ///
  /// In pt, this message translates to:
  /// **'Pedido cancelado'**
  String get requestCancelledNotice;

  /// No description provided for @proposalStatusSent.
  ///
  /// In pt, this message translates to:
  /// **'Enviada'**
  String get proposalStatusSent;

  /// No description provided for @proposalStatusAccepted.
  ///
  /// In pt, this message translates to:
  /// **'Aceite'**
  String get proposalStatusAccepted;

  /// No description provided for @proposalStatusRejected.
  ///
  /// In pt, this message translates to:
  /// **'Rejeitada'**
  String get proposalStatusRejected;

  /// No description provided for @proposalStatusCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get proposalStatusCancelled;

  /// No description provided for @proposalStatusExpired.
  ///
  /// In pt, this message translates to:
  /// **'Expirada'**
  String get proposalStatusExpired;

  /// No description provided for @proposalStatusSuperseded.
  ///
  /// In pt, this message translates to:
  /// **'Substituída'**
  String get proposalStatusSuperseded;

  /// No description provided for @requestStepperSemantics.
  ///
  /// In pt, this message translates to:
  /// **'Estado do pedido: {label}, passo {step} de {total}'**
  String requestStepperSemantics(String label, int step, int total);

  /// No description provided for @requestStepperProgress.
  ///
  /// In pt, this message translates to:
  /// **'{step} de {total}'**
  String requestStepperProgress(int step, int total);

  /// No description provided for @errorReference.
  ///
  /// In pt, this message translates to:
  /// **'REF {id}'**
  String errorReference(String id);

  /// No description provided for @ratingSemantics.
  ///
  /// In pt, this message translates to:
  /// **'{value} de 5 estrelas'**
  String ratingSemantics(String value);

  /// No description provided for @pickerSearchHint.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar'**
  String get pickerSearchHint;

  /// No description provided for @pickerNoResults.
  ///
  /// In pt, this message translates to:
  /// **'Sem resultados para esta pesquisa.'**
  String get pickerNoResults;

  /// No description provided for @navHome.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get navHome;

  /// No description provided for @navDashboard.
  ///
  /// In pt, this message translates to:
  /// **'Painel'**
  String get navDashboard;

  /// No description provided for @navAccount.
  ///
  /// In pt, this message translates to:
  /// **'Conta'**
  String get navAccount;

  /// No description provided for @accountTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conta'**
  String get accountTitle;

  /// No description provided for @accountRoleCustomer.
  ///
  /// In pt, this message translates to:
  /// **'Cliente'**
  String get accountRoleCustomer;

  /// No description provided for @accountRoleProvider.
  ///
  /// In pt, this message translates to:
  /// **'Prestador'**
  String get accountRoleProvider;

  /// No description provided for @accountAppearance.
  ///
  /// In pt, this message translates to:
  /// **'Aparência'**
  String get accountAppearance;

  /// No description provided for @themeSystem.
  ///
  /// In pt, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In pt, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In pt, this message translates to:
  /// **'Escuro'**
  String get themeDark;

  /// No description provided for @accountProviderProfile.
  ///
  /// In pt, this message translates to:
  /// **'O meu perfil'**
  String get accountProviderProfile;

  /// No description provided for @accountProviderProfileHint.
  ///
  /// In pt, this message translates to:
  /// **'Destaque, categorias, zonas e portfólio'**
  String get accountProviderProfileHint;

  /// No description provided for @accountSubscription.
  ///
  /// In pt, this message translates to:
  /// **'Subscrição'**
  String get accountSubscription;

  /// No description provided for @accountSubscriptionHint.
  ///
  /// In pt, this message translates to:
  /// **'Estado, pagador e pagamentos'**
  String get accountSubscriptionHint;

  /// No description provided for @versionUpdateLater.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get versionUpdateLater;

  /// No description provided for @versionUpdateShort.
  ///
  /// In pt, this message translates to:
  /// **'Atualizar'**
  String get versionUpdateShort;

  /// No description provided for @homeCustomerEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'O meu painel'**
  String get homeCustomerEyebrow;

  /// No description provided for @homeCustomerIntroTitle.
  ///
  /// In pt, this message translates to:
  /// **'Recebe orçamentos de profissionais verificados'**
  String get homeCustomerIntroTitle;

  /// No description provided for @homeCustomerIntroMessage.
  ///
  /// In pt, this message translates to:
  /// **'Publica o teu pedido e começa a receber orçamentos. Comparas e escolhes o que te convém.'**
  String get homeCustomerIntroMessage;

  /// No description provided for @homeProviderEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Painel do prestador'**
  String get homeProviderEyebrow;

  /// No description provided for @homeProviderSubscriptionLabel.
  ///
  /// In pt, this message translates to:
  /// **'Estado da subscrição'**
  String get homeProviderSubscriptionLabel;

  /// No description provided for @homeProviderPeriodEnd.
  ///
  /// In pt, this message translates to:
  /// **'Período até {date}'**
  String homeProviderPeriodEnd(String date);

  /// No description provided for @commonNext.
  ///
  /// In pt, this message translates to:
  /// **'Seguinte'**
  String get commonNext;

  /// No description provided for @commonBack.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get commonBack;

  /// No description provided for @commonClose.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get commonClose;

  /// No description provided for @commonEdit.
  ///
  /// In pt, this message translates to:
  /// **'Editar'**
  String get commonEdit;

  /// No description provided for @commonChoose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher'**
  String get commonChoose;

  /// No description provided for @requestWizardEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Novo pedido'**
  String get requestWizardEyebrow;

  /// No description provided for @requestWizardProgress.
  ///
  /// In pt, this message translates to:
  /// **'Passo {step} de {total} · {label}'**
  String requestWizardProgress(int step, int total, String label);

  /// No description provided for @requestStepCategory.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get requestStepCategory;

  /// No description provided for @requestStepDetails.
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get requestStepDetails;

  /// No description provided for @requestStepAddress.
  ///
  /// In pt, this message translates to:
  /// **'Morada'**
  String get requestStepAddress;

  /// No description provided for @requestStepReview.
  ///
  /// In pt, this message translates to:
  /// **'Rever'**
  String get requestStepReview;

  /// No description provided for @requestFormTitleHint.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: Fuga de água por baixo do lava-loiça'**
  String get requestFormTitleHint;

  /// No description provided for @requestFormDescriptionHelper.
  ///
  /// In pt, this message translates to:
  /// **'Opcional, mas ajuda a receber orçamentos mais precisos.'**
  String get requestFormDescriptionHelper;

  /// No description provided for @requestFormLine1Hint.
  ///
  /// In pt, this message translates to:
  /// **'Av. Julius Nyerere, bairro da Polana'**
  String get requestFormLine1Hint;

  /// No description provided for @requestFormLine2Helper.
  ///
  /// In pt, this message translates to:
  /// **'Opcional. Ex.: junto à farmácia.'**
  String get requestFormLine2Helper;

  /// No description provided for @requestFormDistrictNeedsProvince.
  ///
  /// In pt, this message translates to:
  /// **'Escolhe primeiro a província.'**
  String get requestFormDistrictNeedsProvince;

  /// No description provided for @requestFormOfflineDisabled.
  ///
  /// In pt, this message translates to:
  /// **'Sem ligação à internet. Liga-te para publicar o pedido; o rascunho fica guardado.'**
  String get requestFormOfflineDisabled;

  /// No description provided for @requestReviewNotProvided.
  ///
  /// In pt, this message translates to:
  /// **'Não indicado'**
  String get requestReviewNotProvided;

  /// No description provided for @proposalsEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem propostas'**
  String get proposalsEmptyTitle;

  /// No description provided for @proposalsRequestEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Pedido'**
  String get proposalsRequestEyebrow;

  /// No description provided for @proposalsRequestCategory.
  ///
  /// In pt, this message translates to:
  /// **'Categoria: {name}'**
  String proposalsRequestCategory(String name);

  /// No description provided for @proposalsRequestAddress.
  ///
  /// In pt, this message translates to:
  /// **'Morada: {address}'**
  String proposalsRequestAddress(String address);

  /// No description provided for @proposalProviderFallback.
  ///
  /// In pt, this message translates to:
  /// **'Prestador'**
  String get proposalProviderFallback;

  /// No description provided for @proposalReceivedAt.
  ///
  /// In pt, this message translates to:
  /// **'Recebida {date}'**
  String proposalReceivedAt(String date);

  /// No description provided for @providerVerified.
  ///
  /// In pt, this message translates to:
  /// **'Verificado'**
  String get providerVerified;

  /// No description provided for @providerPremium.
  ///
  /// In pt, this message translates to:
  /// **'Premium'**
  String get providerPremium;

  /// No description provided for @subscriptionPlanEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Plano'**
  String get subscriptionPlanEyebrow;

  /// No description provided for @subscriptionPriceMonthly.
  ///
  /// In pt, this message translates to:
  /// **'por mês'**
  String get subscriptionPriceMonthly;

  /// No description provided for @subscriptionPeriodEnd.
  ///
  /// In pt, this message translates to:
  /// **'Período até {date}'**
  String subscriptionPeriodEnd(String date);

  /// No description provided for @subscriptionOpenWeb.
  ///
  /// In pt, this message translates to:
  /// **'Abrir no site'**
  String get subscriptionOpenWeb;

  /// No description provided for @subscriptionSeePlans.
  ///
  /// In pt, this message translates to:
  /// **'Ver planos no site'**
  String get subscriptionSeePlans;

  /// No description provided for @payerConfirmTitle.
  ///
  /// In pt, this message translates to:
  /// **'Alterar o número pagador?'**
  String get payerConfirmTitle;

  /// No description provided for @payerConfirmMessage.
  ///
  /// In pt, this message translates to:
  /// **'Os próximos pedidos de pagamento vão para {phone} ({wallet}).'**
  String payerConfirmMessage(String phone, String wallet);

  /// No description provided for @bookingStatusConfirmed.
  ///
  /// In pt, this message translates to:
  /// **'Confirmada'**
  String get bookingStatusConfirmed;

  /// No description provided for @bookingStatusInProgress.
  ///
  /// In pt, this message translates to:
  /// **'Em curso'**
  String get bookingStatusInProgress;

  /// No description provided for @bookingStatusCompleted.
  ///
  /// In pt, this message translates to:
  /// **'Concluída'**
  String get bookingStatusCompleted;

  /// No description provided for @bookingStatusCancelled.
  ///
  /// In pt, this message translates to:
  /// **'Cancelada'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusNoShow.
  ///
  /// In pt, this message translates to:
  /// **'Não compareceu'**
  String get bookingStatusNoShow;

  /// No description provided for @chargeStatusPushSent.
  ///
  /// In pt, this message translates to:
  /// **'Pedido enviado'**
  String get chargeStatusPushSent;

  /// No description provided for @chargeStatusAlreadyPending.
  ///
  /// In pt, this message translates to:
  /// **'Pedido em curso'**
  String get chargeStatusAlreadyPending;

  /// No description provided for @chargeStatusPayerRejected.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento recusado'**
  String get chargeStatusPayerRejected;

  /// No description provided for @chargeStatusOutcomeUnknown.
  ///
  /// In pt, this message translates to:
  /// **'Por confirmar'**
  String get chargeStatusOutcomeUnknown;

  /// No description provided for @problemUnauthorized.
  ///
  /// In pt, this message translates to:
  /// **'A tua sessão expirou. Entra novamente.'**
  String get problemUnauthorized;

  /// No description provided for @problemBadRequest.
  ///
  /// In pt, this message translates to:
  /// **'Os dados enviados não são válidos. Verifica e tenta novamente.'**
  String get problemBadRequest;

  /// No description provided for @problemForbidden.
  ///
  /// In pt, this message translates to:
  /// **'Não tens permissão para fazer isto.'**
  String get problemForbidden;

  /// No description provided for @problemSubscriptionRequired.
  ///
  /// In pt, this message translates to:
  /// **'Precisas de uma subscrição ativa para fazer isto.'**
  String get problemSubscriptionRequired;

  /// No description provided for @problemNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Não encontrámos o que procuras. Pode já não existir.'**
  String get problemNotFound;

  /// No description provided for @problemConflict.
  ///
  /// In pt, this message translates to:
  /// **'Isto já não é possível no estado atual. Atualiza e tenta novamente.'**
  String get problemConflict;

  /// No description provided for @problemUnprocessable.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível aceitar estes dados. Verifica e tenta novamente.'**
  String get problemUnprocessable;

  /// No description provided for @problemRateLimited.
  ///
  /// In pt, this message translates to:
  /// **'Demasiados pedidos. Aguarda um pouco e tenta novamente.'**
  String get problemRateLimited;

  /// No description provided for @problemServer.
  ///
  /// In pt, this message translates to:
  /// **'Algo correu mal do nosso lado. Tenta novamente daqui a pouco.'**
  String get problemServer;

  /// No description provided for @problemUploadTooLarge.
  ///
  /// In pt, this message translates to:
  /// **'O ficheiro é demasiado grande. Escolhe um mais pequeno.'**
  String get problemUploadTooLarge;

  /// No description provided for @problemUploadTooLargeLimit.
  ///
  /// In pt, this message translates to:
  /// **'O ficheiro é demasiado grande (máximo {limit} MB). Escolhe um mais pequeno.'**
  String problemUploadTooLargeLimit(String limit);

  /// No description provided for @authRegisterButton.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get authRegisterButton;

  /// No description provided for @signInGateTitle.
  ///
  /// In pt, this message translates to:
  /// **'Entra para continuar'**
  String get signInGateTitle;

  /// No description provided for @signInGateMessage.
  ///
  /// In pt, this message translates to:
  /// **'Podes explorar sem conta. Para publicares pedidos, receberes propostas e conversares, entra ou cria uma conta grátis.'**
  String get signInGateMessage;

  /// No description provided for @accountAbout.
  ///
  /// In pt, this message translates to:
  /// **'Sobre o ServiMatch'**
  String get accountAbout;

  /// No description provided for @guestHomeEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Serviços locais em Moçambique'**
  String get guestHomeEyebrow;

  /// No description provided for @guestHomeTitle.
  ///
  /// In pt, this message translates to:
  /// **'Encontra profissionais de confiança perto de ti'**
  String get guestHomeTitle;

  /// No description provided for @guestHomeMessage.
  ///
  /// In pt, this message translates to:
  /// **'Publica um pedido grátis e compara propostas de prestadores verificados, sem ligar a ninguém.'**
  String get guestHomeMessage;

  /// No description provided for @guestHomeCategoriesEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'O que precisas?'**
  String get guestHomeCategoriesEyebrow;

  /// No description provided for @guestHomeCategoriesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Categorias'**
  String get guestHomeCategoriesTitle;

  /// No description provided for @guestHomeProvidersEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Prestadores'**
  String get guestHomeProvidersEyebrow;

  /// No description provided for @guestHomeProvidersTitle.
  ///
  /// In pt, this message translates to:
  /// **'Prestadores em destaque'**
  String get guestHomeProvidersTitle;

  /// No description provided for @guestHomePricingEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Para prestadores'**
  String get guestHomePricingEyebrow;

  /// No description provided for @guestHomePricingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Planos simples, sem letra miúda'**
  String get guestHomePricingTitle;

  /// No description provided for @guestHomeSeeAll.
  ///
  /// In pt, this message translates to:
  /// **'Ver todos'**
  String get guestHomeSeeAll;

  /// No description provided for @guestHomeSeePricing.
  ///
  /// In pt, this message translates to:
  /// **'Ver planos'**
  String get guestHomeSeePricing;

  /// No description provided for @registerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In pt, this message translates to:
  /// **'Grátis e em menos de um minuto.'**
  String get registerSubtitle;

  /// No description provided for @registerRoleLabel.
  ///
  /// In pt, this message translates to:
  /// **'Tipo de conta'**
  String get registerRoleLabel;

  /// No description provided for @registerRoleCustomer.
  ///
  /// In pt, this message translates to:
  /// **'Sou cliente'**
  String get registerRoleCustomer;

  /// No description provided for @registerRoleProvider.
  ///
  /// In pt, this message translates to:
  /// **'Sou prestador'**
  String get registerRoleProvider;

  /// No description provided for @registerRoleCustomerHelp.
  ///
  /// In pt, this message translates to:
  /// **'Quero publicar pedidos e receber propostas.'**
  String get registerRoleCustomerHelp;

  /// No description provided for @registerRoleProviderHelp.
  ///
  /// In pt, this message translates to:
  /// **'Quero receber pedidos e enviar propostas.'**
  String get registerRoleProviderHelp;

  /// No description provided for @registerName.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get registerName;

  /// No description provided for @registerNameError.
  ///
  /// In pt, this message translates to:
  /// **'Indica o teu nome, sem símbolos.'**
  String get registerNameError;

  /// No description provided for @registerEmail.
  ///
  /// In pt, this message translates to:
  /// **'Email'**
  String get registerEmail;

  /// No description provided for @registerEmailError.
  ///
  /// In pt, this message translates to:
  /// **'Indica um email válido.'**
  String get registerEmailError;

  /// No description provided for @registerPassword.
  ///
  /// In pt, this message translates to:
  /// **'Palavra-passe'**
  String get registerPassword;

  /// No description provided for @registerPasswordHelp.
  ///
  /// In pt, this message translates to:
  /// **'Pelo menos 10 caracteres, com maiúscula, minúscula, número e caráter especial.'**
  String get registerPasswordHelp;

  /// No description provided for @registerPasswordShow.
  ///
  /// In pt, this message translates to:
  /// **'Mostrar palavra-passe'**
  String get registerPasswordShow;

  /// No description provided for @registerPasswordHide.
  ///
  /// In pt, this message translates to:
  /// **'Esconder palavra-passe'**
  String get registerPasswordHide;

  /// No description provided for @registerSignInFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível entrar com estes dados. Se já tens conta, entra com ela.'**
  String get registerSignInFailed;

  /// No description provided for @registerGoToLogin.
  ///
  /// In pt, this message translates to:
  /// **'Ir para Entrar'**
  String get registerGoToLogin;

  /// No description provided for @registerUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'O registo na app está indisponível de momento. Podes criar a conta no site.'**
  String get registerUnavailable;

  /// No description provided for @registerOpenWeb.
  ///
  /// In pt, this message translates to:
  /// **'Criar conta no site'**
  String get registerOpenWeb;

  /// No description provided for @loginEmailError.
  ///
  /// In pt, this message translates to:
  /// **'Indica o teu email.'**
  String get loginEmailError;

  /// No description provided for @loginPasswordError.
  ///
  /// In pt, this message translates to:
  /// **'Indica a tua palavra-passe.'**
  String get loginPasswordError;

  /// No description provided for @loginInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Email ou palavra-passe incorretos.'**
  String get loginInvalid;

  /// No description provided for @loginNotAllowed.
  ///
  /// In pt, this message translates to:
  /// **'Esta conta não pode ser usada na app.'**
  String get loginNotAllowed;

  /// No description provided for @loginUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'O início de sessão na app está indisponível de momento. Podes entrar pelo browser.'**
  String get loginUnavailable;

  /// No description provided for @loginInBrowser.
  ///
  /// In pt, this message translates to:
  /// **'Entrar pelo browser'**
  String get loginInBrowser;

  /// No description provided for @loginForgot.
  ///
  /// In pt, this message translates to:
  /// **'Esqueceste-te da palavra-passe? Fala connosco'**
  String get loginForgot;

  /// No description provided for @chat_tab.
  ///
  /// In pt, this message translates to:
  /// **'Conversas'**
  String get chat_tab;

  /// No description provided for @chat_listTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conversas'**
  String get chat_listTitle;

  /// No description provided for @chat_threadTitleFallback.
  ///
  /// In pt, this message translates to:
  /// **'Conversa'**
  String get chat_threadTitleFallback;

  /// No description provided for @chat_listEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tens conversas'**
  String get chat_listEmptyTitle;

  /// No description provided for @chat_listEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'As conversas começam quando uma proposta é aceite. Volta aqui para falar com a outra parte.'**
  String get chat_listEmptyMessage;

  /// No description provided for @chat_listNoMessages.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem mensagens'**
  String get chat_listNoMessages;

  /// No description provided for @chat_unreadBadge.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 mensagem por ler} other{{count} mensagens por ler}}'**
  String chat_unreadBadge(int count);

  /// No description provided for @chat_conversationSemantics.
  ///
  /// In pt, this message translates to:
  /// **'Conversa com {name}, sobre {title}'**
  String chat_conversationSemantics(String name, String title);

  /// No description provided for @chat_threadEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem mensagens'**
  String get chat_threadEmptyTitle;

  /// No description provided for @chat_threadEmptyMessage.
  ///
  /// In pt, this message translates to:
  /// **'Escreve a primeira mensagem para começar a conversa.'**
  String get chat_threadEmptyMessage;

  /// No description provided for @chat_composerLabel.
  ///
  /// In pt, this message translates to:
  /// **'Escrever mensagem'**
  String get chat_composerLabel;

  /// No description provided for @chat_composerHint.
  ///
  /// In pt, this message translates to:
  /// **'Escreve uma mensagem…'**
  String get chat_composerHint;

  /// No description provided for @chat_send.
  ///
  /// In pt, this message translates to:
  /// **'Enviar mensagem'**
  String get chat_send;

  /// No description provided for @chat_statusSending.
  ///
  /// In pt, this message translates to:
  /// **'A enviar…'**
  String get chat_statusSending;

  /// No description provided for @chat_statusFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não enviada'**
  String get chat_statusFailed;

  /// No description provided for @chat_statusSent.
  ///
  /// In pt, this message translates to:
  /// **'Enviada'**
  String get chat_statusSent;

  /// No description provided for @chat_statusRead.
  ///
  /// In pt, this message translates to:
  /// **'Lida'**
  String get chat_statusRead;

  /// No description provided for @chat_retrySend.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get chat_retrySend;

  /// No description provided for @chat_pendingSemantics.
  ///
  /// In pt, this message translates to:
  /// **'{sender}, {status}: {body}'**
  String chat_pendingSemantics(String sender, String status, String body);

  /// No description provided for @chat_olderRetry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get chat_olderRetry;

  /// No description provided for @chat_subscribeCta.
  ///
  /// In pt, this message translates to:
  /// **'Ver subscrição'**
  String get chat_subscribeCta;

  /// No description provided for @chat_messageSemanticsNeutral.
  ///
  /// In pt, this message translates to:
  /// **'{time}: {body}'**
  String chat_messageSemanticsNeutral(String time, String body);

  /// No description provided for @chat_olderLoading.
  ///
  /// In pt, this message translates to:
  /// **'A carregar mensagens anteriores'**
  String get chat_olderLoading;

  /// No description provided for @chat_mine.
  ///
  /// In pt, this message translates to:
  /// **'Tu'**
  String get chat_mine;

  /// No description provided for @chat_otherParty.
  ///
  /// In pt, this message translates to:
  /// **'Outra parte'**
  String get chat_otherParty;

  /// No description provided for @chat_messageSemantics.
  ///
  /// In pt, this message translates to:
  /// **'{sender}, {time}: {body}'**
  String chat_messageSemantics(String sender, String time, String body);

  /// No description provided for @customer_flow_tab.
  ///
  /// In pt, this message translates to:
  /// **'Pedidos'**
  String get customer_flow_tab;

  /// No description provided for @customer_flow_my_requests_title.
  ///
  /// In pt, this message translates to:
  /// **'Os meus pedidos'**
  String get customer_flow_my_requests_title;

  /// No description provided for @customer_flow_new_request_action.
  ///
  /// In pt, this message translates to:
  /// **'Publicar um pedido'**
  String get customer_flow_new_request_action;

  /// No description provided for @customer_flow_filter_label.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por estado'**
  String get customer_flow_filter_label;

  /// No description provided for @customer_flow_filter_all.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get customer_flow_filter_all;

  /// No description provided for @customer_flow_empty_title.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tens pedidos'**
  String get customer_flow_empty_title;

  /// No description provided for @customer_flow_empty_message.
  ///
  /// In pt, this message translates to:
  /// **'Publica o teu primeiro pedido e recebe orçamentos de prestadores.'**
  String get customer_flow_empty_message;

  /// No description provided for @customer_flow_empty_cta.
  ///
  /// In pt, this message translates to:
  /// **'Publicar um pedido'**
  String get customer_flow_empty_cta;

  /// No description provided for @customer_flow_empty_filtered_title.
  ///
  /// In pt, this message translates to:
  /// **'Sem pedidos para este filtro'**
  String get customer_flow_empty_filtered_title;

  /// No description provided for @customer_flow_empty_filtered_message.
  ///
  /// In pt, this message translates to:
  /// **'Experimenta outro estado ou volta a ver todos.'**
  String get customer_flow_empty_filtered_message;

  /// No description provided for @customer_flow_empty_filtered_cta.
  ///
  /// In pt, this message translates to:
  /// **'Ver todos'**
  String get customer_flow_empty_filtered_cta;

  /// No description provided for @customer_flow_request_created.
  ///
  /// In pt, this message translates to:
  /// **'Criado {date}'**
  String customer_flow_request_created(String date);

  /// No description provided for @customer_flow_sort_label.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por'**
  String get customer_flow_sort_label;

  /// No description provided for @customer_flow_sort_price.
  ///
  /// In pt, this message translates to:
  /// **'Preço'**
  String get customer_flow_sort_price;

  /// No description provided for @customer_flow_sort_lead_time.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get customer_flow_sort_lead_time;

  /// No description provided for @customer_flow_sort_rating.
  ///
  /// In pt, this message translates to:
  /// **'Avaliação'**
  String get customer_flow_sort_rating;

  /// No description provided for @customer_flow_accept_action.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar'**
  String get customer_flow_accept_action;

  /// No description provided for @customer_flow_accept_title.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar esta proposta?'**
  String get customer_flow_accept_title;

  /// No description provided for @customer_flow_accept_message.
  ///
  /// In pt, this message translates to:
  /// **'As restantes propostas deste pedido deixam de estar disponíveis.'**
  String get customer_flow_accept_message;

  /// No description provided for @customer_flow_accept_confirm.
  ///
  /// In pt, this message translates to:
  /// **'Aceitar proposta'**
  String get customer_flow_accept_confirm;

  /// No description provided for @customer_flow_accept_success.
  ///
  /// In pt, this message translates to:
  /// **'Proposta aceite. O prestador foi informado.'**
  String get customer_flow_accept_success;

  /// No description provided for @customer_flow_accept_summary_provider.
  ///
  /// In pt, this message translates to:
  /// **'Prestador'**
  String get customer_flow_accept_summary_provider;

  /// No description provided for @customer_flow_accept_summary_price.
  ///
  /// In pt, this message translates to:
  /// **'Preço'**
  String get customer_flow_accept_summary_price;

  /// No description provided for @customer_flow_accept_summary_lead_time.
  ///
  /// In pt, this message translates to:
  /// **'Prazo'**
  String get customer_flow_accept_summary_lead_time;

  /// No description provided for @customer_flow_accept_failed_title.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível aceitar a proposta'**
  String get customer_flow_accept_failed_title;

  /// No description provided for @customer_flow_booking_title.
  ///
  /// In pt, this message translates to:
  /// **'Marcação'**
  String get customer_flow_booking_title;

  /// No description provided for @customer_flow_booking_eyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Serviço'**
  String get customer_flow_booking_eyebrow;

  /// No description provided for @customer_flow_booking_provider.
  ///
  /// In pt, this message translates to:
  /// **'Com {name}'**
  String customer_flow_booking_provider(String name);

  /// No description provided for @customer_flow_booking_start.
  ///
  /// In pt, this message translates to:
  /// **'Início previsto: {date}'**
  String customer_flow_booking_start(String date);

  /// No description provided for @customer_flow_booking_end.
  ///
  /// In pt, this message translates to:
  /// **'Fim previsto: {date}'**
  String customer_flow_booking_end(String date);

  /// No description provided for @customer_flow_booking_completed_at.
  ///
  /// In pt, this message translates to:
  /// **'Concluída em {date}'**
  String customer_flow_booking_completed_at(String date);

  /// No description provided for @customer_flow_complete_action.
  ///
  /// In pt, this message translates to:
  /// **'Concluir serviço'**
  String get customer_flow_complete_action;

  /// No description provided for @customer_flow_complete_title.
  ///
  /// In pt, this message translates to:
  /// **'Concluir o serviço?'**
  String get customer_flow_complete_title;

  /// No description provided for @customer_flow_complete_message.
  ///
  /// In pt, this message translates to:
  /// **'Confirma que o serviço foi realizado. Depois podes avaliar o prestador.'**
  String get customer_flow_complete_message;

  /// No description provided for @customer_flow_complete_confirm.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get customer_flow_complete_confirm;

  /// No description provided for @customer_flow_complete_success.
  ///
  /// In pt, this message translates to:
  /// **'Serviço concluído.'**
  String get customer_flow_complete_success;

  /// No description provided for @customer_flow_complete_failed_title.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir o serviço'**
  String get customer_flow_complete_failed_title;

  /// No description provided for @customer_flow_review_action.
  ///
  /// In pt, this message translates to:
  /// **'Avaliar'**
  String get customer_flow_review_action;

  /// No description provided for @customer_flow_review_title.
  ///
  /// In pt, this message translates to:
  /// **'Avaliar prestador'**
  String get customer_flow_review_title;

  /// No description provided for @customer_flow_review_heading.
  ///
  /// In pt, this message translates to:
  /// **'Como correu com {name}?'**
  String customer_flow_review_heading(String name);

  /// No description provided for @customer_flow_review_rating_label.
  ///
  /// In pt, this message translates to:
  /// **'Avaliação'**
  String get customer_flow_review_rating_label;

  /// No description provided for @customer_flow_review_star.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, one{1 estrela} other{{count} estrelas}}'**
  String customer_flow_review_star(int count);

  /// No description provided for @customer_flow_review_comment_label.
  ///
  /// In pt, this message translates to:
  /// **'Comentário (opcional)'**
  String get customer_flow_review_comment_label;

  /// No description provided for @customer_flow_review_submit.
  ///
  /// In pt, this message translates to:
  /// **'Enviar avaliação'**
  String get customer_flow_review_submit;

  /// No description provided for @customer_flow_review_not_ready.
  ///
  /// In pt, this message translates to:
  /// **'Esta marcação ainda não pode ser avaliada. Só é possível avaliar depois de concluída.'**
  String get customer_flow_review_not_ready;

  /// No description provided for @customer_flow_review_done_title.
  ///
  /// In pt, this message translates to:
  /// **'Obrigado pela avaliação!'**
  String get customer_flow_review_done_title;

  /// No description provided for @customer_flow_review_done_message.
  ///
  /// In pt, this message translates to:
  /// **'A tua opinião ajuda outros clientes a escolher.'**
  String get customer_flow_review_done_message;

  /// No description provided for @customer_flow_review_done_cta.
  ///
  /// In pt, this message translates to:
  /// **'Voltar aos meus pedidos'**
  String get customer_flow_review_done_cta;

  /// No description provided for @customer_flow_review_already.
  ///
  /// In pt, this message translates to:
  /// **'Já avaliaste esta marcação.'**
  String get customer_flow_review_already;

  /// No description provided for @customer_flow_review_failed_title.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível enviar a avaliação'**
  String get customer_flow_review_failed_title;

  /// No description provided for @info_howItWorksTitle.
  ///
  /// In pt, this message translates to:
  /// **'Como funciona'**
  String get info_howItWorksTitle;

  /// No description provided for @info_howItWorksEyebrow.
  ///
  /// In pt, this message translates to:
  /// **'Como funciona'**
  String get info_howItWorksEyebrow;

  /// No description provided for @info_howItWorksHeading.
  ///
  /// In pt, this message translates to:
  /// **'Do pedido ao trabalho feito'**
  String get info_howItWorksHeading;

  /// No description provided for @info_howItWorksIntro.
  ///
  /// In pt, this message translates to:
  /// **'O cliente nunca paga para usar a plataforma. O prestador precisa de subscrição ativa para ser visível e enviar orçamentos.'**
  String get info_howItWorksIntro;

  /// No description provided for @info_personaCustomer.
  ///
  /// In pt, this message translates to:
  /// **'Sou cliente'**
  String get info_personaCustomer;

  /// No description provided for @info_personaProvider.
  ///
  /// In pt, this message translates to:
  /// **'Sou profissional'**
  String get info_personaProvider;

  /// No description provided for @info_customerStep1Title.
  ///
  /// In pt, this message translates to:
  /// **'Descreve o pedido'**
  String get info_customerStep1Title;

  /// No description provided for @info_customerStep1Text.
  ///
  /// In pt, this message translates to:
  /// **'Categoria, detalhes e morada, sem conta obrigatória até publicares.'**
  String get info_customerStep1Text;

  /// No description provided for @info_customerStep2Title.
  ///
  /// In pt, this message translates to:
  /// **'Recebe orçamentos'**
  String get info_customerStep2Title;

  /// No description provided for @info_customerStep2Text.
  ///
  /// In pt, this message translates to:
  /// **'Prestadores elegíveis da tua zona respondem com preço e prazo.'**
  String get info_customerStep2Text;

  /// No description provided for @info_customerStep3Title.
  ///
  /// In pt, this message translates to:
  /// **'Compara e aceita'**
  String get info_customerStep3Title;

  /// No description provided for @info_customerStep3Text.
  ///
  /// In pt, this message translates to:
  /// **'Vê avaliações, conversa e escolhe o orçamento certo. O resto combina-se diretamente.'**
  String get info_customerStep3Text;

  /// No description provided for @info_providerStep1Title.
  ///
  /// In pt, this message translates to:
  /// **'Ativa a subscrição'**
  String get info_providerStep1Title;

  /// No description provided for @info_providerStep1Text.
  ///
  /// In pt, this message translates to:
  /// **'Escolhe um plano e define categorias e zonas de atuação para passares a ser visível.'**
  String get info_providerStep1Text;

  /// No description provided for @info_providerStep2Title.
  ///
  /// In pt, this message translates to:
  /// **'Recebe pedidos elegíveis'**
  String get info_providerStep2Title;

  /// No description provided for @info_providerStep2Text.
  ///
  /// In pt, this message translates to:
  /// **'Os pedidos da tua categoria e zona chegam à tua caixa de entrada.'**
  String get info_providerStep2Text;

  /// No description provided for @info_providerStep3Title.
  ///
  /// In pt, this message translates to:
  /// **'Envia orçamentos'**
  String get info_providerStep3Title;

  /// No description provided for @info_providerStep3Text.
  ///
  /// In pt, this message translates to:
  /// **'Propõe preço e prazo, conversa com o cliente e fecha o serviço.'**
  String get info_providerStep3Text;

  /// No description provided for @info_pricingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Planos e preços'**
  String get info_pricingTitle;

  /// No description provided for @info_pricingIntro.
  ///
  /// In pt, this message translates to:
  /// **'O cliente nunca paga para usar o ServiMatch. A subscrição do prestador mantém o perfil visível, elegível para pedidos e a poder enviar orçamentos.'**
  String get info_pricingIntro;

  /// No description provided for @info_pricingEmpty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há planos disponíveis'**
  String get info_pricingEmpty;

  /// No description provided for @info_faqTitle.
  ///
  /// In pt, this message translates to:
  /// **'Perguntas frequentes'**
  String get info_faqTitle;

  /// No description provided for @info_faqCustomers.
  ///
  /// In pt, this message translates to:
  /// **'Para clientes'**
  String get info_faqCustomers;

  /// No description provided for @info_faqProviders.
  ///
  /// In pt, this message translates to:
  /// **'Para prestadores'**
  String get info_faqProviders;

  /// No description provided for @info_faqFreeQ.
  ///
  /// In pt, this message translates to:
  /// **'É mesmo grátis publicar um pedido?'**
  String get info_faqFreeQ;

  /// No description provided for @info_faqFreeA.
  ///
  /// In pt, this message translates to:
  /// **'Sim, sempre. Publicar pedidos, receber propostas, conversar com prestadores e avaliar é grátis para clientes, sem limite.'**
  String get info_faqFreeA;

  /// No description provided for @info_faqTrustQ.
  ///
  /// In pt, this message translates to:
  /// **'Como sei se um prestador é de confiança?'**
  String get info_faqTrustQ;

  /// No description provided for @info_faqTrustA.
  ///
  /// In pt, this message translates to:
  /// **'Todos os perfis passam por aprovação manual. Vê as avaliações (só de trabalhos concluídos), o selo de verificação e o histórico na plataforma.'**
  String get info_faqTrustA;

  /// No description provided for @info_faqCancelQ.
  ///
  /// In pt, this message translates to:
  /// **'Posso cancelar um pedido?'**
  String get info_faqCancelQ;

  /// No description provided for @info_faqCancelA.
  ///
  /// In pt, this message translates to:
  /// **'Sim, a partir do detalhe do pedido, enquanto ainda não tiveres aceitado uma proposta.'**
  String get info_faqCancelA;

  /// No description provided for @info_faqMatchingQ.
  ///
  /// In pt, this message translates to:
  /// **'Como recebo pedidos?'**
  String get info_faqMatchingQ;

  /// No description provided for @info_faqMatchingA.
  ///
  /// In pt, this message translates to:
  /// **'Recebes pedidos elegíveis com base na tua subscrição ativa e nas categorias e zonas de atuação do teu perfil.'**
  String get info_faqMatchingA;

  /// No description provided for @info_faqPlanQ.
  ///
  /// In pt, this message translates to:
  /// **'Posso mudar de plano?'**
  String get info_faqPlanQ;

  /// No description provided for @info_faqPlanA.
  ///
  /// In pt, this message translates to:
  /// **'Sim, a qualquer momento em \"A minha subscrição\". A mudança aplica-se no início do período seguinte.'**
  String get info_faqPlanA;

  /// No description provided for @info_faqPaymentQ.
  ///
  /// In pt, this message translates to:
  /// **'Como e quando recebo o pagamento do serviço?'**
  String get info_faqPaymentQ;

  /// No description provided for @info_faqPaymentA.
  ///
  /// In pt, this message translates to:
  /// **'O pagamento do serviço é combinado diretamente com o cliente, fora da plataforma. A subscrição é o único valor pago ao ServiMatch.'**
  String get info_faqPaymentA;

  /// No description provided for @info_aboutLink.
  ///
  /// In pt, this message translates to:
  /// **'Sobre nós'**
  String get info_aboutLink;

  /// No description provided for @info_contactLink.
  ///
  /// In pt, this message translates to:
  /// **'Contactos'**
  String get info_contactLink;

  /// No description provided for @info_termsLink.
  ///
  /// In pt, this message translates to:
  /// **'Termos e condições'**
  String get info_termsLink;

  /// No description provided for @info_privacyLink.
  ///
  /// In pt, this message translates to:
  /// **'Política de privacidade'**
  String get info_privacyLink;

  /// No description provided for @provider_profile_title.
  ///
  /// In pt, this message translates to:
  /// **'O meu perfil'**
  String get provider_profile_title;

  /// No description provided for @provider_profile_verified.
  ///
  /// In pt, this message translates to:
  /// **'Perfil verificado'**
  String get provider_profile_verified;

  /// No description provided for @provider_profile_not_verified.
  ///
  /// In pt, this message translates to:
  /// **'Perfil ainda não verificado'**
  String get provider_profile_not_verified;

  /// No description provided for @provider_profile_headline_label.
  ///
  /// In pt, this message translates to:
  /// **'Frase de destaque'**
  String get provider_profile_headline_label;

  /// No description provided for @provider_profile_headline_hint.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: Canalizador com 10 anos de experiência'**
  String get provider_profile_headline_hint;

  /// No description provided for @provider_profile_headline_required.
  ///
  /// In pt, this message translates to:
  /// **'Escreve uma frase de destaque.'**
  String get provider_profile_headline_required;

  /// No description provided for @provider_profile_bio_label.
  ///
  /// In pt, this message translates to:
  /// **'Sobre o teu trabalho'**
  String get provider_profile_bio_label;

  /// No description provided for @provider_profile_bio_helper.
  ///
  /// In pt, this message translates to:
  /// **'Visível no teu perfil público.'**
  String get provider_profile_bio_helper;

  /// No description provided for @provider_profile_categories_title.
  ///
  /// In pt, this message translates to:
  /// **'Categorias'**
  String get provider_profile_categories_title;

  /// No description provided for @provider_profile_categories_empty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não escolheste categorias.'**
  String get provider_profile_categories_empty;

  /// No description provided for @provider_profile_categories_choose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher categorias'**
  String get provider_profile_categories_choose;

  /// No description provided for @provider_profile_categories_edit.
  ///
  /// In pt, this message translates to:
  /// **'Alterar categorias'**
  String get provider_profile_categories_edit;

  /// No description provided for @provider_profile_districts_title.
  ///
  /// In pt, this message translates to:
  /// **'Distritos de atuação'**
  String get provider_profile_districts_title;

  /// No description provided for @provider_profile_districts_empty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não escolheste distritos.'**
  String get provider_profile_districts_empty;

  /// No description provided for @provider_profile_districts_choose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher distritos'**
  String get provider_profile_districts_choose;

  /// No description provided for @provider_profile_districts_edit.
  ///
  /// In pt, this message translates to:
  /// **'Alterar distritos'**
  String get provider_profile_districts_edit;

  /// No description provided for @provider_profile_plan_hint.
  ///
  /// In pt, this message translates to:
  /// **'Categorias, distritos e fotos estão limitados pelo teu plano.'**
  String get provider_profile_plan_hint;

  /// No description provided for @provider_profile_picker_done.
  ///
  /// In pt, this message translates to:
  /// **'Concluir'**
  String get provider_profile_picker_done;

  /// No description provided for @provider_profile_picker_selected.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhuma selecionada} =1{1 selecionada} other{{count} selecionadas}}'**
  String provider_profile_picker_selected(int count);

  /// No description provided for @provider_profile_remove_item.
  ///
  /// In pt, this message translates to:
  /// **'Remover {name}'**
  String provider_profile_remove_item(String name);

  /// No description provided for @provider_profile_portfolio_title.
  ///
  /// In pt, this message translates to:
  /// **'Portefólio'**
  String get provider_profile_portfolio_title;

  /// No description provided for @provider_profile_portfolio_empty.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tens fotos. Mostra o teu trabalho aos clientes.'**
  String get provider_profile_portfolio_empty;

  /// No description provided for @provider_profile_portfolio_add.
  ///
  /// In pt, this message translates to:
  /// **'Adicionar foto'**
  String get provider_profile_portfolio_add;

  /// No description provided for @provider_profile_portfolio_uploading.
  ///
  /// In pt, this message translates to:
  /// **'A enviar foto'**
  String get provider_profile_portfolio_uploading;

  /// No description provided for @provider_profile_portfolio_failed.
  ///
  /// In pt, this message translates to:
  /// **'Falhou o envio. Toca para tentar novamente.'**
  String get provider_profile_portfolio_failed;

  /// No description provided for @provider_profile_portfolio_retry.
  ///
  /// In pt, this message translates to:
  /// **'Tentar enviar de novo'**
  String get provider_profile_portfolio_retry;

  /// No description provided for @provider_profile_portfolio_remove.
  ///
  /// In pt, this message translates to:
  /// **'Remover foto'**
  String get provider_profile_portfolio_remove;

  /// No description provided for @provider_profile_portfolio_photo.
  ///
  /// In pt, this message translates to:
  /// **'Foto do portefólio'**
  String get provider_profile_portfolio_photo;

  /// No description provided for @provider_profile_portfolio_pick_failed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir a galeria.'**
  String get provider_profile_portfolio_pick_failed;

  /// No description provided for @provider_profile_portfolio_unsupported_type.
  ///
  /// In pt, this message translates to:
  /// **'Formato de foto não suportado. Escolhe uma imagem JPEG, PNG ou WebP.'**
  String get provider_profile_portfolio_unsupported_type;

  /// No description provided for @provider_profile_portfolio_pending.
  ///
  /// In pt, this message translates to:
  /// **'Aguarda o fim do envio das fotos ou remove as que falharam para guardar.'**
  String get provider_profile_portfolio_pending;

  /// No description provided for @provider_profile_save.
  ///
  /// In pt, this message translates to:
  /// **'Guardar alterações'**
  String get provider_profile_save;

  /// No description provided for @provider_profile_saving.
  ///
  /// In pt, this message translates to:
  /// **'A guardar'**
  String get provider_profile_saving;

  /// No description provided for @provider_profile_saved.
  ///
  /// In pt, this message translates to:
  /// **'Alterações guardadas.'**
  String get provider_profile_saved;

  /// No description provided for @provider_profile_save_confirm_title.
  ///
  /// In pt, this message translates to:
  /// **'Alguns itens vão ser removidos'**
  String get provider_profile_save_confirm_title;

  /// No description provided for @provider_profile_save_confirm_categories.
  ///
  /// In pt, this message translates to:
  /// **'Estas categorias não podem ser mantidas por esta edição e serão removidas: {names}.'**
  String provider_profile_save_confirm_categories(String names);

  /// No description provided for @provider_profile_save_confirm_message.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{A foto que já tens no portefólio não pode ser mantida individualmente} other{As {count} fotos que já tens no portefólio não podem ser mantidas individualmente}}. Ao guardar, o portefólio fica só com as fotos novas desta edição.'**
  String provider_profile_save_confirm_message(int count);

  /// No description provided for @provider_profile_save_confirm_action.
  ///
  /// In pt, this message translates to:
  /// **'Guardar mesmo assim'**
  String get provider_profile_save_confirm_action;

  /// No description provided for @provider_profile_discard_title.
  ///
  /// In pt, this message translates to:
  /// **'Descartar alterações?'**
  String get provider_profile_discard_title;

  /// No description provided for @provider_profile_discard_message.
  ///
  /// In pt, this message translates to:
  /// **'Tens alterações por guardar. Se saíres, perdem-se.'**
  String get provider_profile_discard_message;

  /// No description provided for @provider_profile_discard_action.
  ///
  /// In pt, this message translates to:
  /// **'Descartar'**
  String get provider_profile_discard_action;

  /// No description provided for @provider_profile_reload_message.
  ///
  /// In pt, this message translates to:
  /// **'Tens alterações por guardar. Ao recarregar, perdem-se.'**
  String get provider_profile_reload_message;

  /// No description provided for @provider_work_tab_requests.
  ///
  /// In pt, this message translates to:
  /// **'Pedidos'**
  String get provider_work_tab_requests;

  /// No description provided for @provider_work_tab_proposals.
  ///
  /// In pt, this message translates to:
  /// **'Propostas'**
  String get provider_work_tab_proposals;

  /// No description provided for @provider_work_inbox_title.
  ///
  /// In pt, this message translates to:
  /// **'Pedidos elegíveis'**
  String get provider_work_inbox_title;

  /// No description provided for @provider_work_inbox_empty_title.
  ///
  /// In pt, this message translates to:
  /// **'Sem pedidos elegíveis de momento'**
  String get provider_work_inbox_empty_title;

  /// No description provided for @provider_work_inbox_empty_message.
  ///
  /// In pt, this message translates to:
  /// **'Assim que houver um pedido novo na tua categoria e zona, aparece aqui.'**
  String get provider_work_inbox_empty_message;

  /// No description provided for @provider_work_published_at.
  ///
  /// In pt, this message translates to:
  /// **'Publicado {date}'**
  String provider_work_published_at(String date);

  /// No description provided for @provider_work_proposal_count.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Sem propostas} one{1 proposta} other{{count} propostas}}'**
  String provider_work_proposal_count(int count);

  /// No description provided for @provider_work_zone_unknown.
  ///
  /// In pt, this message translates to:
  /// **'Zona não indicada'**
  String get provider_work_zone_unknown;

  /// No description provided for @provider_work_detail_title.
  ///
  /// In pt, this message translates to:
  /// **'Pedido'**
  String get provider_work_detail_title;

  /// No description provided for @provider_work_detail_zone.
  ///
  /// In pt, this message translates to:
  /// **'Zona'**
  String get provider_work_detail_zone;

  /// No description provided for @provider_work_detail_zone_note.
  ///
  /// In pt, this message translates to:
  /// **'Só mostramos a zona do pedido, não a morada exata.'**
  String get provider_work_detail_zone_note;

  /// No description provided for @provider_work_detail_description.
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get provider_work_detail_description;

  /// No description provided for @provider_work_detail_urgency.
  ///
  /// In pt, this message translates to:
  /// **'Urgência'**
  String get provider_work_detail_urgency;

  /// No description provided for @provider_work_detail_photos.
  ///
  /// In pt, this message translates to:
  /// **'Fotografias'**
  String get provider_work_detail_photos;

  /// No description provided for @provider_work_detail_photo_label.
  ///
  /// In pt, this message translates to:
  /// **'Fotografia do pedido'**
  String get provider_work_detail_photo_label;

  /// No description provided for @provider_work_detail_closed.
  ///
  /// In pt, this message translates to:
  /// **'Este pedido já não recebe propostas.'**
  String get provider_work_detail_closed;

  /// No description provided for @provider_work_send_cta.
  ///
  /// In pt, this message translates to:
  /// **'Enviar orçamento'**
  String get provider_work_send_cta;

  /// No description provided for @provider_work_send_title.
  ///
  /// In pt, this message translates to:
  /// **'Enviar orçamento'**
  String get provider_work_send_title;

  /// No description provided for @provider_work_send_request_label.
  ///
  /// In pt, this message translates to:
  /// **'Pedido: {title}'**
  String provider_work_send_request_label(String title);

  /// No description provided for @provider_work_send_price_label.
  ///
  /// In pt, this message translates to:
  /// **'Preço (MZN)'**
  String get provider_work_send_price_label;

  /// No description provided for @provider_work_send_price_hint.
  ///
  /// In pt, this message translates to:
  /// **'Ex.: 1500,00'**
  String get provider_work_send_price_hint;

  /// No description provided for @provider_work_send_price_invalid.
  ///
  /// In pt, this message translates to:
  /// **'Introduz um preço válido, por exemplo 1500,00.'**
  String get provider_work_send_price_invalid;

  /// No description provided for @provider_work_send_description_label.
  ///
  /// In pt, this message translates to:
  /// **'Descrição do orçamento'**
  String get provider_work_send_description_label;

  /// No description provided for @provider_work_send_description_required.
  ///
  /// In pt, this message translates to:
  /// **'Descreve o que está incluído no orçamento.'**
  String get provider_work_send_description_required;

  /// No description provided for @provider_work_send_lead_time_label.
  ///
  /// In pt, this message translates to:
  /// **'Prazo estimado (dias)'**
  String get provider_work_send_lead_time_label;

  /// No description provided for @provider_work_send_lead_time_invalid.
  ///
  /// In pt, this message translates to:
  /// **'Indica um número de dias inteiro, por exemplo 3.'**
  String get provider_work_send_lead_time_invalid;

  /// No description provided for @provider_work_send_valid_until_label.
  ///
  /// In pt, this message translates to:
  /// **'Válido até (opcional)'**
  String get provider_work_send_valid_until_label;

  /// No description provided for @provider_work_send_valid_until_none.
  ///
  /// In pt, this message translates to:
  /// **'Sem data limite'**
  String get provider_work_send_valid_until_none;

  /// No description provided for @provider_work_send_valid_until_clear.
  ///
  /// In pt, this message translates to:
  /// **'Remover data limite'**
  String get provider_work_send_valid_until_clear;

  /// No description provided for @provider_work_send_preview_action.
  ///
  /// In pt, this message translates to:
  /// **'Pré-visualizar'**
  String get provider_work_send_preview_action;

  /// No description provided for @provider_work_send_preview_title.
  ///
  /// In pt, this message translates to:
  /// **'Assim vê o cliente'**
  String get provider_work_send_preview_title;

  /// No description provided for @provider_work_send_preview_provider_fallback.
  ///
  /// In pt, this message translates to:
  /// **'O teu perfil'**
  String get provider_work_send_preview_provider_fallback;

  /// No description provided for @provider_work_send_preview_valid_until.
  ///
  /// In pt, this message translates to:
  /// **'Válido até {date}'**
  String provider_work_send_preview_valid_until(String date);

  /// No description provided for @provider_work_send_edit.
  ///
  /// In pt, this message translates to:
  /// **'Editar'**
  String get provider_work_send_edit;

  /// No description provided for @provider_work_send_submit.
  ///
  /// In pt, this message translates to:
  /// **'Enviar orçamento'**
  String get provider_work_send_submit;

  /// No description provided for @provider_work_send_sent.
  ///
  /// In pt, this message translates to:
  /// **'Orçamento enviado.'**
  String get provider_work_send_sent;

  /// No description provided for @provider_work_mine_title.
  ///
  /// In pt, this message translates to:
  /// **'As minhas propostas'**
  String get provider_work_mine_title;

  /// No description provided for @provider_work_mine_empty_title.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem propostas enviadas'**
  String get provider_work_mine_empty_title;

  /// No description provided for @provider_work_mine_empty_message.
  ///
  /// In pt, this message translates to:
  /// **'As propostas que enviares aparecem aqui com o respetivo estado.'**
  String get provider_work_mine_empty_message;

  /// No description provided for @provider_work_mine_request_fallback.
  ///
  /// In pt, this message translates to:
  /// **'Pedido sem título'**
  String get provider_work_mine_request_fallback;

  /// No description provided for @provider_work_mine_sent_at.
  ///
  /// In pt, this message translates to:
  /// **'Enviada {date}'**
  String provider_work_mine_sent_at(String date);

  /// No description provided for @provider_work_mine_valid_until.
  ///
  /// In pt, this message translates to:
  /// **'Válida até {date}'**
  String provider_work_mine_valid_until(String date);

  /// No description provided for @provider_work_gate_title.
  ///
  /// In pt, this message translates to:
  /// **'Subscrição inativa ou perfil por aprovar'**
  String get provider_work_gate_title;

  /// No description provided for @provider_work_gate_message.
  ///
  /// In pt, this message translates to:
  /// **'Para ver pedidos e enviar orçamentos, o teu perfil tem de estar aprovado e a subscrição ativa.'**
  String get provider_work_gate_message;

  /// No description provided for @provider_work_gate_subscription_action.
  ///
  /// In pt, this message translates to:
  /// **'Ver a subscrição'**
  String get provider_work_gate_subscription_action;

  /// No description provided for @provider_work_gate_profile_action.
  ///
  /// In pt, this message translates to:
  /// **'Ver o meu perfil'**
  String get provider_work_gate_profile_action;

  /// No description provided for @search_title.
  ///
  /// In pt, this message translates to:
  /// **'Encontrar prestadores'**
  String get search_title;

  /// No description provided for @search_hint.
  ///
  /// In pt, this message translates to:
  /// **'Pesquisar por serviço ou nome'**
  String get search_hint;

  /// No description provided for @search_filtersButton.
  ///
  /// In pt, this message translates to:
  /// **'Filtros'**
  String get search_filtersButton;

  /// No description provided for @search_filtersButtonCount.
  ///
  /// In pt, this message translates to:
  /// **'Filtros ({count})'**
  String search_filtersButtonCount(int count);

  /// No description provided for @search_filtersTitle.
  ///
  /// In pt, this message translates to:
  /// **'Filtros'**
  String get search_filtersTitle;

  /// No description provided for @search_filtersApply.
  ///
  /// In pt, this message translates to:
  /// **'Ver resultados'**
  String get search_filtersApply;

  /// No description provided for @search_filtersClear.
  ///
  /// In pt, this message translates to:
  /// **'Limpar filtros'**
  String get search_filtersClear;

  /// No description provided for @search_categoriesAction.
  ///
  /// In pt, this message translates to:
  /// **'Categorias'**
  String get search_categoriesAction;

  /// No description provided for @search_filterCategory.
  ///
  /// In pt, this message translates to:
  /// **'Categoria'**
  String get search_filterCategory;

  /// No description provided for @search_filterProvince.
  ///
  /// In pt, this message translates to:
  /// **'Província'**
  String get search_filterProvince;

  /// No description provided for @search_filterDistrict.
  ///
  /// In pt, this message translates to:
  /// **'Distrito'**
  String get search_filterDistrict;

  /// No description provided for @search_filterDistrictHint.
  ///
  /// In pt, this message translates to:
  /// **'Escolha primeiro a província'**
  String get search_filterDistrictHint;

  /// No description provided for @search_filterMinRating.
  ///
  /// In pt, this message translates to:
  /// **'Avaliação mínima'**
  String get search_filterMinRating;

  /// No description provided for @search_ratingAny.
  ///
  /// In pt, this message translates to:
  /// **'Qualquer'**
  String get search_ratingAny;

  /// No description provided for @search_rating4.
  ///
  /// In pt, this message translates to:
  /// **'4,0 ou mais'**
  String get search_rating4;

  /// No description provided for @search_rating45.
  ///
  /// In pt, this message translates to:
  /// **'4,5 ou mais'**
  String get search_rating45;

  /// No description provided for @search_filterBadges.
  ///
  /// In pt, this message translates to:
  /// **'Selos'**
  String get search_filterBadges;

  /// No description provided for @search_verified.
  ///
  /// In pt, this message translates to:
  /// **'Verificado'**
  String get search_verified;

  /// No description provided for @search_premium.
  ///
  /// In pt, this message translates to:
  /// **'Premium'**
  String get search_premium;

  /// No description provided for @search_sortLabel.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por'**
  String get search_sortLabel;

  /// No description provided for @search_sortRelevance.
  ///
  /// In pt, this message translates to:
  /// **'Relevância'**
  String get search_sortRelevance;

  /// No description provided for @search_sortRating.
  ///
  /// In pt, this message translates to:
  /// **'Melhor avaliação'**
  String get search_sortRating;

  /// No description provided for @search_removeFilter.
  ///
  /// In pt, this message translates to:
  /// **'Remover filtro {name}'**
  String search_removeFilter(String name);

  /// No description provided for @search_emptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sem prestadores para estes filtros'**
  String get search_emptyTitle;

  /// No description provided for @search_emptyFiltered.
  ///
  /// In pt, this message translates to:
  /// **'Tente alargar os filtros escolhidos.'**
  String get search_emptyFiltered;

  /// No description provided for @search_emptyNone.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há prestadores disponíveis.'**
  String get search_emptyNone;

  /// No description provided for @search_noReviewsYet.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem avaliações'**
  String get search_noReviewsYet;

  /// No description provided for @search_categoriesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Todas as categorias'**
  String get search_categoriesTitle;

  /// No description provided for @search_categoriesIntro.
  ///
  /// In pt, this message translates to:
  /// **'Escolha uma categoria para ver os prestadores disponíveis.'**
  String get search_categoriesIntro;

  /// No description provided for @search_categoriesEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sem categorias disponíveis'**
  String get search_categoriesEmptyTitle;

  /// No description provided for @search_categoriesEmptyDescription.
  ///
  /// In pt, this message translates to:
  /// **'Volte a tentar dentro de momentos.'**
  String get search_categoriesEmptyDescription;

  /// No description provided for @search_categoriesSeeProviders.
  ///
  /// In pt, this message translates to:
  /// **'Ver prestadores de {name}'**
  String search_categoriesSeeProviders(String name);

  /// No description provided for @search_providerTitle.
  ///
  /// In pt, this message translates to:
  /// **'Prestador'**
  String get search_providerTitle;

  /// No description provided for @search_aboutTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sobre'**
  String get search_aboutTitle;

  /// No description provided for @search_noBio.
  ///
  /// In pt, this message translates to:
  /// **'Este prestador ainda não adicionou uma descrição.'**
  String get search_noBio;

  /// No description provided for @search_zonesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Zonas de atuação'**
  String get search_zonesTitle;

  /// No description provided for @search_portfolioTitle.
  ///
  /// In pt, this message translates to:
  /// **'Trabalhos realizados'**
  String get search_portfolioTitle;

  /// No description provided for @search_reviewsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Avaliações ({count})'**
  String search_reviewsTitle(int count);

  /// No description provided for @search_reviewsEmptyTitle.
  ///
  /// In pt, this message translates to:
  /// **'Ainda sem avaliações'**
  String get search_reviewsEmptyTitle;

  /// No description provided for @search_reviewsEmptyDescription.
  ///
  /// In pt, this message translates to:
  /// **'Este prestador ainda não tem avaliações.'**
  String get search_reviewsEmptyDescription;

  /// No description provided for @search_distributionRow.
  ///
  /// In pt, this message translates to:
  /// **'{stars} estrelas: {count}'**
  String search_distributionRow(int stars, int count);

  /// No description provided for @search_providerResponse.
  ///
  /// In pt, this message translates to:
  /// **'Resposta do prestador'**
  String get search_providerResponse;

  /// No description provided for @search_memberSince.
  ///
  /// In pt, this message translates to:
  /// **'No ServiMatch desde {date}'**
  String search_memberSince(String date);

  /// No description provided for @search_requestQuote.
  ///
  /// In pt, this message translates to:
  /// **'Pedir orçamento'**
  String get search_requestQuote;

  /// No description provided for @search_chooseCategoryTitle.
  ///
  /// In pt, this message translates to:
  /// **'Para que serviço?'**
  String get search_chooseCategoryTitle;

  /// No description provided for @subscription_see_plans.
  ///
  /// In pt, this message translates to:
  /// **'Ver planos'**
  String get subscription_see_plans;

  /// No description provided for @subscription_plans_title.
  ///
  /// In pt, this message translates to:
  /// **'Planos'**
  String get subscription_plans_title;

  /// No description provided for @subscription_plans_intro.
  ///
  /// In pt, this message translates to:
  /// **'Escolhe o plano do teu negócio. O pagamento é pedido por push no teu telemóvel.'**
  String get subscription_plans_intro;

  /// No description provided for @subscription_plans_empty_title.
  ///
  /// In pt, this message translates to:
  /// **'Sem planos disponíveis'**
  String get subscription_plans_empty_title;

  /// No description provided for @subscription_plans_empty_message.
  ///
  /// In pt, this message translates to:
  /// **'Não há planos ativos neste momento. Tenta mais tarde.'**
  String get subscription_plans_empty_message;

  /// No description provided for @subscription_interval_monthly.
  ///
  /// In pt, this message translates to:
  /// **'por mês'**
  String get subscription_interval_monthly;

  /// No description provided for @subscription_interval_unknown.
  ///
  /// In pt, this message translates to:
  /// **'por período'**
  String get subscription_interval_unknown;

  /// No description provided for @subscription_plan_categories_unlimited.
  ///
  /// In pt, this message translates to:
  /// **'Categorias ilimitadas'**
  String get subscription_plan_categories_unlimited;

  /// No description provided for @subscription_plan_categories_max.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, one{Até 1 categoria} other{Até {count} categorias}}'**
  String subscription_plan_categories_max(int count);

  /// No description provided for @subscription_plan_areas_unlimited.
  ///
  /// In pt, this message translates to:
  /// **'Zonas de atuação ilimitadas'**
  String get subscription_plan_areas_unlimited;

  /// No description provided for @subscription_plan_areas_max.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, one{Até 1 zona de atuação} other{Até {count} zonas de atuação}}'**
  String subscription_plan_areas_max(int count);

  /// No description provided for @subscription_plan_boost.
  ///
  /// In pt, this message translates to:
  /// **'Mais destaque nos resultados de pesquisa'**
  String get subscription_plan_boost;

  /// No description provided for @subscription_plan_badge.
  ///
  /// In pt, this message translates to:
  /// **'Selo de prestador no perfil'**
  String get subscription_plan_badge;

  /// No description provided for @subscription_plan_choose.
  ///
  /// In pt, this message translates to:
  /// **'Escolher este plano'**
  String get subscription_plan_choose;

  /// No description provided for @subscription_subscribe_title.
  ///
  /// In pt, this message translates to:
  /// **'Subscrever {plan}'**
  String subscription_subscribe_title(String plan);

  /// No description provided for @subscription_subscribe_hint.
  ///
  /// In pt, this message translates to:
  /// **'Enviamos um pedido de pagamento por push para este número. Tens 15 minutos para o confirmar no telemóvel.'**
  String get subscription_subscribe_hint;

  /// No description provided for @subscription_subscribe_cta.
  ///
  /// In pt, this message translates to:
  /// **'Enviar pedido de pagamento'**
  String get subscription_subscribe_cta;

  /// No description provided for @subscription_push_active.
  ///
  /// In pt, this message translates to:
  /// **'Já existe um pedido de pagamento em curso. Conclui-o no telemóvel ou aguarda que expire.'**
  String get subscription_push_active;

  /// No description provided for @subscription_change_payer_cta.
  ///
  /// In pt, this message translates to:
  /// **'Mudar de pagador'**
  String get subscription_change_payer_cta;

  /// No description provided for @subscription_non_renewal_cta.
  ///
  /// In pt, this message translates to:
  /// **'Não renovar'**
  String get subscription_non_renewal_cta;

  /// No description provided for @subscription_resume_renewal_cta.
  ///
  /// In pt, this message translates to:
  /// **'Retomar renovação'**
  String get subscription_resume_renewal_cta;

  /// No description provided for @subscription_non_renewal_confirm_title.
  ///
  /// In pt, this message translates to:
  /// **'Não renovar a subscrição?'**
  String get subscription_non_renewal_confirm_title;

  /// No description provided for @subscription_non_renewal_confirm_message.
  ///
  /// In pt, this message translates to:
  /// **'A subscrição mantém-se ativa até {date} e termina nessa data, sem nova cobrança. Podes retomar a renovação antes disso.'**
  String subscription_non_renewal_confirm_message(String date);

  /// No description provided for @subscription_non_renewal_confirm_message_no_date.
  ///
  /// In pt, this message translates to:
  /// **'A subscrição mantém-se ativa até ao fim do período atual e termina nessa data, sem nova cobrança. Podes retomar a renovação antes disso.'**
  String get subscription_non_renewal_confirm_message_no_date;

  /// No description provided for @subscription_non_renewal_active.
  ///
  /// In pt, this message translates to:
  /// **'Não vai renovar. O acesso mantém-se até {date}.'**
  String subscription_non_renewal_active(String date);

  /// No description provided for @subscription_non_renewal_active_no_date.
  ///
  /// In pt, this message translates to:
  /// **'Não vai renovar. O acesso mantém-se até ao fim do período atual.'**
  String get subscription_non_renewal_active_no_date;

  /// No description provided for @subscription_non_renewal_declared.
  ///
  /// In pt, this message translates to:
  /// **'Não renovação registada.'**
  String get subscription_non_renewal_declared;

  /// No description provided for @subscription_renewal_resumed.
  ///
  /// In pt, this message translates to:
  /// **'Renovação retomada.'**
  String get subscription_renewal_resumed;

  /// No description provided for @subscription_change_plan_on_web.
  ///
  /// In pt, this message translates to:
  /// **'A mudança de plano faz-se no site.'**
  String get subscription_change_plan_on_web;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
