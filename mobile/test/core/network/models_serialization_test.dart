import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/generated/models/models.dart';

/// Payloads construídos a partir dos schemas de docs/api/openapi.yaml
/// (versão 2.4.0). Para cada modelo: parse → campos, round-trip
/// `jsonEncode`/`jsonDecode` e, onde há enum, valor desconhecido tolerado.
Map<String, dynamic> roundTrip(Object model) =>
    jsonDecode(jsonEncode(model)) as Map<String, dynamic>;

const _uuid = '3f1c2d4e-0000-4000-8000-000000000001';
const _uuid2 = '3f1c2d4e-0000-4000-8000-000000000002';
const _at = '2026-03-01T10:15:00Z';
const _money = {'amountCents': 150000, 'currency': 'MZN'};

const _providerSummary = {
  'id': _uuid,
  'displayName': 'Canalizações Silva',
  'headline': 'Canalizador há 10 anos',
  'companyName': null,
  'ratingAvg': 4.5,
  'ratingCount': 12,
  'verified': true,
  'premiumBadge': false,
  'avatarUrl': null,
};

void main() {
  group('uploads', () {
    test('CreateUpload serializa purpose em maiúsculas e mantém o tamanho', () {
      final model = CreateUpload(
        purpose: UploadPurpose.providerPortfolio,
        fileName: 'a.jpg',
        contentType: 'image/jpeg',
        contentLength: 1843200,
      );
      final json = roundTrip(model);
      expect(json['purpose'], 'PROVIDER_PORTFOLIO');
      expect(json['contentLength'], 1843200);
      expect(CreateUpload.fromJson(json), model);
    });

    test('UploadTarget lê os cabeçalhos exatos e tolera campos novos', () {
      final target = UploadTarget.fromJson({
        'imageId': _uuid,
        'uploadUrl': 'https://storage.example/obj?sig=x',
        'method': 'PUT',
        'headers': {'Content-Type': 'image/jpeg', 'Content-Length': '10'},
        'expiresAt': _at,
        'maxSizeBytes': 5242880,
        'campoNovo': true,
      });
      expect(target.imageId, _uuid);
      expect(target.headers['Content-Type'], 'image/jpeg');
      expect(target.maxSizeBytes, 5242880);
      expect(UploadTarget.fromJson(roundTrip(target)), target);
    });

    test('UploadPurpose desconhecido não rebenta o parse', () {
      expect(
        CreateUpload.fromJson({
          'purpose': 'NOVO',
          'contentType': 'image/png',
          'contentLength': 1,
        }).purpose,
        UploadPurpose.unknown,
      );
    });
  });

  group('proposals', () {
    test('CreateProposal mantém Money em centavos', () {
      final model = CreateProposal.fromJson({
        'price': _money,
        'description': 'Reparação completa',
        'leadTimeDays': 2,
        'validUntil': _at,
      });
      expect(model.price.amountCents, 150000);
      expect(roundTrip(model)['price'], _money);
      expect(roundTrip(model)['leadTimeDays'], 2);
    });
  });

  group('datas de pedido', () {
    test('CreateProposal.validUntil sai em UTC com offset (Z)', () {
      final local = DateTime(2026, 3, 1, 10, 30); // hora local, não UTC
      expect(local.isUtc, isFalse);
      final wire = roundTrip(
        CreateProposal(
          price: const Money(amountCents: 1, currency: 'MZN'),
          description: 'd',
          validUntil: local,
        ),
      )['validUntil'] as String;
      expect(wire, local.toUtc().toIso8601String());
      expect(wire, endsWith('Z'));
      expect(DateTime.parse(wire).isAtSameMomentAs(local), isTrue);
    });

    test('um instante com offset +02:00 sai normalizado para UTC', () {
      final instant = DateTime.parse('2026-03-01T10:00:00+02:00');
      final wire = roundTrip(
        CreateProposal(
          price: const Money(amountCents: 1, currency: 'MZN'),
          description: 'd',
          validUntil: instant,
        ),
      )['validUntil'];
      expect(wire, '2026-03-01T08:00:00.000Z');
    });

    test('sem validUntil o campo é omitido', () {
      final json = roundTrip(
        const CreateProposal(
          price: Money(amountCents: 1, currency: 'MZN'),
          description: 'd',
        ),
      );
      expect(json.containsKey('validUntil'), isFalse);
    });
  });

  group('perfil do prestador', () {
    final profileJson = {
      ..._providerSummary,
      'bio': 'Bio',
      'categoryNames': ['Canalização'],
      'zones': [
        {'regionCode': 'MOZ.011.001', 'label': 'KaMpfumo'},
      ],
      'location': {'lat': -25.96, 'lon': 32.57},
      'ratingDistribution': {'5': 8, '4': 3, '3': 1, '2': 0, '1': 0},
      'portfolioImageUrls': ['https://img.example/1.jpg'],
      'memberSince': _at,
    };

    test('ProviderProfile achata ProviderSummary e lê a distribuição', () {
      final profile = ProviderProfile.fromJson(profileJson);
      expect(profile.displayName, 'Canalizações Silva');
      expect(profile.ratingDistribution.fiveStars, 8);
      expect(profile.zones.single.regionCode, 'MOZ.011.001');
      final json = roundTrip(profile);
      expect(json['ratingDistribution'], {'5': 8, '4': 3, '3': 1, '2': 0, '1': 0});
      expect(ProviderProfile.fromJson(json), profile);
    });

    test('UpdateProviderProfile envia as listas do estado final', () {
      final model = UpdateProviderProfile(
        headline: 'Olá',
        bio: 'Bio',
        categoryIds: [_uuid],
        regionCodes: ['MOZ.011.001'],
        portfolioImageIds: [_uuid2],
      );
      final json = roundTrip(model);
      expect(json['categoryIds'], [_uuid]);
      expect(json['portfolioImageIds'], [_uuid2]);
      expect(UpdateProviderProfile.fromJson(json), model);
    });

    test('ProviderSummaryPage e ReviewWithAuthorPage', () {
      final summaries = ProviderSummaryPage.fromJson({
        'items': [_providerSummary],
        'page': {'nextCursor': 'abc'},
      });
      expect(summaries.items.single.ratingCount, 12);
      expect(summaries.page.nextCursor, 'abc');

      final reviews = ReviewWithAuthorPage.fromJson({
        'items': [
          {
            'id': _uuid,
            'authorName': 'Mariana C.',
            'authorAvatarSeed': 'seed',
            'targetId': _uuid2,
            'rating': 5,
            'createdAt': _at,
            'providerResponse': null,
          },
        ],
        'page': {'nextCursor': null},
      });
      expect(reviews.items.single.authorName, 'Mariana C.');
      expect(reviews.items.single.providerResponse, isNull);
      expect(reviews.page.nextCursor, isNull);
      expect(ReviewWithAuthorPage.fromJson(roundTrip(reviews)), reviews);
    });
  });

  group('chat', () {
    test('ConversationSummary aceita preview e data a null', () {
      final page = ConversationPage.fromJson({
        'items': [
          {
            'id': _uuid,
            'counterpartName': 'Ana',
            'counterpartAvatarSeed': 's',
            'lastMessagePreview': null,
            'lastMessageAt': null,
            'unreadCount': 0,
            'requestTitle': 'Torneira',
          },
        ],
        'page': {'nextCursor': null},
      });
      final c = page.items.single;
      expect(c.lastMessagePreview, isNull);
      expect(c.lastMessageAt, isNull);
      expect(ConversationPage.fromJson(roundTrip(page)), page);
    });

    test('Message e MessagePage; CreateMessage sem anexos envia lista vazia', () {
      final page = MessagePage.fromJson({
        'items': [
          {
            'id': _uuid,
            'conversationId': _uuid2,
            'senderId': _uuid2,
            'body': 'Olá',
            'attachments': [
              {'id': _uuid, 'url': 'https://img.example/a.png'},
            ],
            'sentAt': _at,
            'readAt': null,
          },
        ],
        'page': {'nextCursor': 'c1'},
      });
      expect(page.items.single.attachments.single.url, contains('a.png'));
      expect(MessagePage.fromJson(roundTrip(page)), page);
      expect(roundTrip(const CreateMessage(body: 'x'))['attachmentIds'], isEmpty);
    });
  });

  group('marcações e avaliações', () {
    final bookingJson = {
      'id': _uuid,
      'proposalId': _uuid2,
      'scheduledStart': null,
      'scheduledEnd': null,
      'status': 'COMPLETED',
      'completedAt': _at,
    };

    test('Booking e BookingDetail', () {
      final booking = Booking.fromJson(bookingJson);
      expect(booking.status, BookingStatus.completed);
      expect(Booking.fromJson(roundTrip(booking)), booking);

      final detail = BookingDetail.fromJson({
        ...bookingJson,
        'requestTitle': 'Torneira',
        'counterpartUserId': _uuid2,
        'counterpartName': 'Ana',
        'canReview': true,
      });
      expect(detail.counterpartUserId, _uuid2);
      expect(detail.canReview, isTrue);
      expect(BookingDetail.fromJson(roundTrip(detail)), detail);
    });

    test('urgência desconhecida lê-se como unknown e não se envia', () {
      final json = {
        'id': 'r1',
        'customerId': 'c1',
        'title': 'T',
        'status': 'DRAFT',
        'createdAt': '2026-01-01T00:00:00Z',
        'urgency': 'IMMEDIATE',
      };
      expect(ServiceRequest.fromJson(json).urgency, UrgencyLevel.unknown);
      expect(
        ServiceRequest.fromJson({...json, 'urgency': 'HIGH'}).urgency,
        UrgencyLevel.high,
      );
      expect(
        () => UrgencyLevel.toWire(UrgencyLevel.unknown),
        throwsArgumentError,
      );
      expect(UrgencyLevel.toWire(null), isNull);
      expect(
        () => const CreateServiceRequest(
          categoryId: 'c',
          title: 'T',
          address: Address(
            city: 'Maputo',
            regionCode: 'MOZ.011.001',
            provinceCode: 'MZ-MPM',
            country: 'MZ',
          ),
          urgency: UrgencyLevel.unknown,
        ).toJson(),
        throwsArgumentError,
      );
    });

    test('BookingStatus desconhecido -> unknown; NO_SHOW é conhecido', () {
      expect(
        Booking.fromJson({...bookingJson, 'status': 'ARQUIVADA'}).status,
        BookingStatus.unknown,
      );
      expect(
        Booking.fromJson({...bookingJson, 'status': 'NO_SHOW'}).status,
        BookingStatus.noShow,
      );
    });

    test('CreateReview e Review', () {
      final body = CreateReview(
        bookingId: _uuid,
        targetId: _uuid2,
        rating: 5,
        comment: 'Excelente',
      );
      expect(CreateReview.fromJson(roundTrip(body)), body);
      final review = Review.fromJson({
        'id': _uuid,
        'bookingId': _uuid,
        'authorId': _uuid2,
        'targetId': _uuid2,
        'rating': 5,
        'createdAt': _at,
      });
      expect(review.comment, isNull);
      expect(Review.fromJson(roundTrip(review)), review);
    });
  });

  group('subscrições', () {
    test('SubscriptionPlan: null = ilimitado e interval desconhecido', () {
      final plan = SubscriptionPlan.fromJson({
        'id': _uuid,
        'code': 'professional',
        'name': 'Professional',
        'price': _money,
        'interval': 'MONTHLY',
        'maxCategories': null,
        'maxAreas': 3,
        'hasBadge': true,
        'active': true,
      });
      expect(plan.maxCategories, isNull);
      expect(plan.maxAreas, 3);
      expect(plan.rankingBoost, 0);
      expect(plan.interval, PlanInterval.monthly);
      expect(SubscriptionPlan.fromJson(roundTrip(plan)), plan);
      expect(
        SubscriptionPlan.fromJson({
          'id': _uuid,
          'code': 'x',
          'name': 'X',
          'price': _money,
          'interval': 'YEARLY',
          'active': true,
        }).interval,
        PlanInterval.unknown,
      );
    });

    test('CreateSubscription achata PayerAccount + planId', () {
      final body = CreateSubscription(
        payerMsisdn: '+258840000012',
        wallet: PaymentWallet.mpesa,
        planId: _uuid,
      );
      expect(roundTrip(body), {
        'payerMsisdn': '+258840000012',
        'wallet': 'MPESA',
        'planId': _uuid,
      });
    });

    test('SubscriptionCheckout tolera enums novos', () {
      final checkout = SubscriptionCheckout.fromJson({
        'subscriptionId': _uuid,
        'status': 'PENDING',
        'wallet': 'EMOLA',
        'maskedMsisdn': '+258 84 ••• ••12',
        'chargeStatus': 'PUSH_SENT',
      });
      expect(checkout.chargeStatus, ChargeAttemptStatus.pushSent);
      expect(SubscriptionCheckout.fromJson(roundTrip(checkout)), checkout);

      final future = SubscriptionCheckout.fromJson({
        'subscriptionId': _uuid,
        'status': 'SUSPENDED',
        'wallet': 'OUTRA',
        'maskedMsisdn': 'x',
        'chargeStatus': 'NOVO',
      });
      expect(future.status, SubscriptionStatus.unknown);
      expect(future.wallet, PaymentWallet.unknown);
      expect(future.chargeStatus, ChargeAttemptStatus.unknown);
    });
  });

  group('páginas de pedidos', () {
    test('ServiceRequestPage mantém o envelope { items, page }', () {
      final page = ServiceRequestPage.fromJson({
        'items': [
          {
            'id': _uuid,
            'customerId': _uuid2,
            'title': 'Fuga',
            'status': 'IN_NEGOTIATION',
            'createdAt': _at,
          },
        ],
        'page': {'nextCursor': 'next'},
      });
      expect(page.items.single.status, RequestStatus.inNegotiation);
      expect(page.page.nextCursor, 'next');
      expect(ServiceRequestPage.fromJson(roundTrip(page)), page);
    });
  });

  test('RequestStatus.wireValue devolve o valor de fio do contrato', () {
    expect(RequestStatus.inNegotiation.wireValue, 'IN_NEGOTIATION');
    expect(RequestStatus.published.wireValue, 'PUBLISHED');
  });
}
