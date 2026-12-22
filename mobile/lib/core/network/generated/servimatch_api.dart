import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';

import 'models/models.dart';

part 'servimatch_api.g.dart';

/// Cliente HTTP para o contrato `docs/api/openapi.yaml`.
///
/// A implementação (`servimatch_api.g.dart`) é gerada por `build_runner` —
/// ver mobile/lib/core/network/generated/README.md para o comando exato e
/// para a lista de cobertura.
@RestApi()
abstract class ServiMatchApi {
  factory ServiMatchApi(Dio dio, {String baseUrl}) = _ServiMatchApi;

  /// `getAppVersionStatus` — público, sem token.
  @GET('/v1/app/version-status')
  Future<VersionStatus> getAppVersionStatus(
    @Query('platform') String platform,
    @Query('appVersion') String appVersion,
  );

  /// `registerDeviceToken`.
  @POST('/v1/device-tokens')
  Future<void> registerDeviceToken(
    @Body() RegisterDeviceToken body, {
    @Header('Idempotency-Key') String? idempotencyKey,
  });

  /// `deleteDeviceToken`.
  @DELETE('/v1/device-tokens/{token}')
  Future<void> deleteDeviceToken(@Path('token') String token);

  /// `listCategories` — público, sem token.
  @GET('/v1/categories')
  Future<List<Category>> listCategories({
    @Query('parentId') String? parentId,
  });

  /// `listRegions` — público, sem token.
  @GET('/v1/regions')
  Future<List<Province>> listRegions();

  /// `createRequest` — role `CUSTOMER`.
  @POST('/v1/requests')
  Future<ServiceRequest> createRequest(
    @Body() CreateServiceRequest body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `getRequest`.
  @GET('/v1/requests/{requestId}')
  Future<ServiceRequest> getRequest(@Path('requestId') String requestId);

  /// `publishRequest` — role `CUSTOMER` (dono).
  @POST('/v1/requests/{requestId}/publish')
  Future<ServiceRequest> publishRequest(@Path('requestId') String requestId);

  /// `listRequestProposals`.
  @GET('/v1/requests/{requestId}/proposals')
  Future<ProposalPage> listRequestProposals(
    @Path('requestId') String requestId, {
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `listMyRequests` — role `CUSTOMER`. `status` é o valor de fio de
  /// [RequestStatus] (usar `RequestStatus.outboundValue`, que recusa `unknown`).
  @GET('/v1/requests')
  Future<ServiceRequestPage> listMyRequests({
    @Query('status') String? status,
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `createUpload` — emite um URL pré-assinado (envio em
  /// `core/network/signed_upload.dart`, sem o token).
  @POST('/v1/uploads')
  Future<UploadTarget> createUpload(
    @Body() CreateUpload body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `createProposal` — role `PROVIDER` com subscrição que concede visibilidade.
  @POST('/v1/requests/{requestId}/proposals')
  Future<Proposal> createProposal(
    @Path('requestId') String requestId,
    @Body() CreateProposal body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `acceptProposal` — role `CUSTOMER` (dono do pedido).
  @POST('/v1/proposals/{proposalId}/accept')
  Future<Proposal> acceptProposal(
    @Path('proposalId') String proposalId, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `listMyProposals` — role `PROVIDER`.
  @GET('/v1/proposals/me')
  Future<ProposalPage> listMyProposals({
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `getMyProviderProfile` — role `PROVIDER`.
  @GET('/v1/providers/me')
  Future<ProviderProfile> getMyProviderProfile();

  /// `updateMyProviderProfile` — role `PROVIDER`; substituição total.
  @PUT('/v1/providers/me')
  Future<ProviderProfile> updateMyProviderProfile(
    @Body() UpdateProviderProfile body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `getProvider` — público, sem token.
  @GET('/v1/providers/{providerId}')
  Future<ProviderProfile> getProvider(@Path('providerId') String providerId);

  /// `listProviderReviews` — público, sem token.
  @GET('/v1/providers/{providerId}/reviews')
  Future<ReviewWithAuthorPage> listProviderReviews(
    @Path('providerId') String providerId, {
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `listProviderInbox` — role `PROVIDER` com subscrição que concede
  /// visibilidade. `status` é o valor de fio de [RequestStatus].
  @GET('/v1/providers/me/requests')
  Future<ServiceRequestPage> listProviderInbox({
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
    @Query('status') String? status,
  });

  /// `searchProviders` — público, sem token.
  @GET('/v1/search/providers')
  Future<ProviderSummaryPage> searchProviders({
    @Query('categoryId') String? categoryId,
    @Query('lat') double? lat,
    @Query('lon') double? lon,
    @Query('regionCode') String? regionCode,
    @Query('q') String? q,
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `listConversations`.
  @GET('/v1/conversations')
  Future<ConversationPage> listConversations({
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `listMessages` — mais recentes primeiro.
  @GET('/v1/conversations/{conversationId}/messages')
  Future<MessagePage> listMessages(
    @Path('conversationId') String conversationId, {
    @Query('limit') int? limit,
    @Query('cursor') String? cursor,
  });

  /// `sendMessage`.
  @POST('/v1/conversations/{conversationId}/messages')
  Future<Message> sendMessage(
    @Path('conversationId') String conversationId,
    @Body() CreateMessage body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `getBooking` — participante da marcação.
  @GET('/v1/bookings/{bookingId}')
  Future<BookingDetail> getBooking(@Path('bookingId') String bookingId);

  /// `completeBooking` — participante da marcação.
  @POST('/v1/bookings/{bookingId}/complete')
  Future<Booking> completeBooking(
    @Path('bookingId') String bookingId, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `createReview` — avaliação verificada.
  @POST('/v1/reviews')
  Future<Review> createReview(
    @Body() CreateReview body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `listSubscriptionPlans` — público, sem token.
  @GET('/v1/subscription-plans')
  Future<List<SubscriptionPlan>> listSubscriptionPlans();

  /// `createSubscription` — role `PROVIDER`. Resposta `201`: pagamento
  /// pendente de confirmação no telemóvel do pagador.
  @POST('/v1/subscriptions')
  Future<SubscriptionCheckout> createSubscription(
    @Body() CreateSubscription body, {
    @Header('Idempotency-Key') required String idempotencyKey,
  });

  /// `declareNonRenewal` — role `PROVIDER`.
  @POST('/v1/subscriptions/me/non-renewal')
  Future<Subscription> declareNonRenewal();

  /// `withdrawNonRenewal` — role `PROVIDER`.
  @DELETE('/v1/subscriptions/me/non-renewal')
  Future<Subscription> withdrawNonRenewal();

  /// `getMySubscription` — role `PROVIDER`. `404` = nunca subscreveu.
  @GET('/v1/subscriptions/me')
  Future<Subscription> getMySubscription();

  /// `changeMyPayer` — role `PROVIDER`. Não reenvia nenhum push.
  @PUT('/v1/subscriptions/me/payer')
  Future<Subscription> changeMyPayer(@Body() PayerAccount body);

  /// `payMySubscriptionNow` — role `PROVIDER`. Resposta `202`.
  @POST('/v1/subscriptions/me/payments')
  Future<ChargeAttempt> payMySubscriptionNow({
    @Header('Idempotency-Key') String? idempotencyKey,
  });
}
