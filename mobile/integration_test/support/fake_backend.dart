import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/auth/auth_controller.dart';
import 'package:mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:mobile/core/network/interceptors/correlation_interceptor.dart';
import 'package:mobile/core/network/interceptors/error_interceptor.dart';

/// Servidor falso, com estado, que fala o contrato `docs/api/openapi.yaml`.
///
/// É um [HttpClientAdapter]: nenhum pedido sai da app para a rede, e cada um
/// fica registado em [requests] para o teste afirmar método, caminho, corpo
/// e `Idempotency-Key`. Responde por método + caminho com JSON na forma
/// exata dos schemas do contrato (nomes de campo e valores de enum).
///
/// O estado é consistente entre ecrãs: publicar move o pedido para
/// `PUBLISHED`, aceitar cria a marcação, concluir liberta a avaliação, etc.
class FakeBackend implements HttpClientAdapter {
  FakeBackend() {
    _seed();
    _routes.addAll([
      _Route('GET', r'/v1/app/version-status', (_) => _ok({'status': 'OK'})),
      _Route('GET', r'/v1/categories', (_) => _ok(_categories)),
      _Route('GET', r'/v1/regions', (_) => _ok(_regions)),
      _Route('GET', r'/v1/search/providers', _searchProviders),
      _Route('GET', r'/v1/providers/me', _getMyProfile),
      _Route('PUT', r'/v1/providers/me', _putMyProfile),
      _Route('GET', r'/v1/providers/me/requests', _providerInbox),
      _Route('GET', r'/v1/providers/([^/]+)/reviews', (_) => _page(const [])),
      _Route('GET', r'/v1/providers/([^/]+)', _getProvider),
      _Route('POST', r'/v1/requests', _createRequest),
      _Route('GET', r'/v1/requests', _listMyRequests),
      _Route('GET', r'/v1/requests/([^/]+)/proposals', _listRequestProposals),
      _Route('POST', r'/v1/requests/([^/]+)/proposals', _createProposal),
      _Route('POST', r'/v1/requests/([^/]+)/publish', _publishRequest),
      _Route('GET', r'/v1/requests/([^/]+)', _getRequest),
      _Route('GET', r'/v1/proposals/me', _listMyProposals),
      _Route('POST', r'/v1/proposals/([^/]+)/accept', _acceptProposal),
      _Route('GET', r'/v1/conversations', _listConversations),
      _Route('GET', r'/v1/conversations/([^/]+)/messages', _listMessages),
      _Route('POST', r'/v1/conversations/([^/]+)/messages', _sendMessage),
      _Route('GET', r'/v1/bookings/([^/]+)', _getBooking),
      _Route('POST', r'/v1/bookings/([^/]+)/complete', _completeBooking),
      _Route('POST', r'/v1/reviews', _createReview),
      _Route('GET', r'/v1/subscription-plans', (_) => _ok([_plan])),
      _Route('POST', r'/v1/subscriptions', _createSubscription),
      _Route('GET', r'/v1/subscriptions/me', _getMySubscription),
    ]);
  }

  /// Único anfitrião que a app pode contactar.
  static const host = 'api.servimatch.mock';
  static final baseUrl = 'https://$host';

  // Ids fixos do cenário (sintéticos).
  static const customerUserId = 'usr-customer-1';
  static const providerUserId = 'usr-provider-1';
  static const providerId = 'prv-1';
  static const categoryId = 'cat-canalizacao';
  static const districtCode = 'MOZ.011.001';
  static const provinceCode = 'MZ-MPM';
  static const planId = 'plan-pro';
  static const openRequestId = 'req-open-1';
  static const conversationId = 'conv-1';
  static const bookingId = 'bk-1';

  /// Número pagador claramente falso (não é um MSISDN real).
  static const fakeMsisdnInput = '84 000 0000';
  static const fakeMsisdn = '+258840000000';
  static const maskedMsisdn = '+258 84 ••• 0000';

  /// Instante "agora" do servidor (UTC), fixo para respostas estáveis.
  static final clock = DateTime.utc(2026, 12, 22, 10);

  // --- Registo de pedidos --------------------------------------------------

  /// Todos os pedidos recebidos, por ordem.
  final requests = <RecordedRequest>[];

  /// Pedidos para os quais não há rota (devem ficar vazios).
  final unhandled = <RecordedRequest>[];

  Iterable<RecordedRequest> where(String method, Pattern path) =>
      requests.where((r) => r.method == method && r.path.contains(path));

  RecordedRequest only(String method, Pattern path) {
    final matches = where(method, path).toList();
    if (matches.length != 1) {
      throw StateError(
        'esperava 1 pedido $method $path, houve ${matches.length}: '
        '${requests.map((r) => '${r.method} ${r.path}').join(', ')}',
      );
    }
    return matches.single;
  }

  // --- Estado --------------------------------------------------------------

  late List<Map<String, dynamic>> _categories;
  late List<Map<String, dynamic>> _regions;
  late Map<String, dynamic> _plan;
  late Map<String, dynamic> _providerSummary;

  final _serviceRequests = <String, Map<String, dynamic>>{};
  final _proposals = <String, Map<String, dynamic>>{};
  final _messages = <Map<String, dynamic>>[];
  final _bookings = <String, Map<String, dynamic>>{};
  final _reviews = <Map<String, dynamic>>[];
  final _replays = <String, _Reply>{};
  Map<String, dynamic>? _conversation;
  Map<String, dynamic> _myProfile = const {};
  Map<String, dynamic>? _subscription;
  int _seq = 0;

  /// O prestador "já tem o perfil aprovado" neste cenário.
  bool providerApproved = true;

  String _id(String prefix) => '$prefix-${++_seq}';

  void _seed() {
    _categories = [
      {
        'id': categoryId,
        'slug': 'canalizacao',
        'name': 'Canalização',
        'active': true,
      },
    ];
    _regions = [
      {
        'code': provinceCode,
        'name': 'Cidade de Maputo',
        'districts': [
          {'code': districtCode, 'name': 'KaMpfumo'},
        ],
      },
      {
        'code': 'MZ-G',
        'name': 'Gaza',
        'districts': [
          {'code': 'MOZ.007.001', 'name': 'Bilene'},
        ],
      },
    ];
    _providerSummary = {
      'id': providerId,
      'displayName': 'Carlos Mondlane',
      'headline': 'Canalizador com 10 anos de experiência',
      'ratingAvg': 4.8,
      'ratingCount': 12,
      'verified': true,
      'premiumBadge': false,
    };
    _plan = {
      'id': planId,
      'code': 'PRO',
      'name': 'Profissional',
      'price': {'amountCents': 150000, 'currency': 'MZN'},
      'interval': 'MONTHLY',
      'maxCategories': 3,
      'maxAreas': 5,
      'rankingBoost': 0,
      'hasBadge': false,
      'active': true,
    };
    _myProfile = {
      ..._providerSummary,
      'id': 'prv-me',
      'displayName': 'Ana Machava',
      'headline': 'Eletricista certificada',
      'bio': 'Instalações e reparações elétricas.',
      'categoryNames': ['Canalização'],
      'zones': [
        {'regionCode': districtCode, 'label': 'KaMpfumo, Cidade de Maputo'},
      ],
      'location': {'lat': -25.9692, 'lon': 32.5732},
      'ratingDistribution': {'1': 0, '2': 0, '3': 0, '4': 1, '5': 3},
      'portfolioImageUrls': <String>[],
      'memberSince': clock.toIso8601String(),
    };
    // Um pedido de outro cliente, elegível para o prestador do fluxo B.
    _serviceRequests[openRequestId] = _requestJson(
      id: openRequestId,
      customerId: 'usr-other-customer',
      title: 'Reparar torneira da cozinha',
      description: 'A torneira pinga de noite.',
      status: 'PUBLISHED',
      urgency: 'NORMAL',
      address: {
        'city': 'Maputo',
        'regionCode': districtCode,
        'provinceCode': provinceCode,
        'country': 'MZ',
      },
    );
  }

  /// O prestador do cenário B só passa a ter visibilidade com a subscrição
  /// `ACTIVE`; o servidor decide (a app só espelha).
  bool get subscriptionActive => _subscription?['status'] == 'ACTIVE';

  /// Simula o *webhook* do gateway a confirmar o pagamento do push USSD:
  /// a subscrição passa a `ACTIVE`. A app só o vê no próximo *poll*.
  void confirmPayment() {
    final sub = _subscription;
    if (sub == null) throw StateError('sem subscrição pendente');
    sub
      ..['status'] = 'ACTIVE'
      ..['currentPeriodStart'] = clock.toIso8601String()
      ..['currentPeriodEnd'] =
          clock.add(const Duration(days: 30)).toIso8601String();
  }

  // --- HttpClientAdapter ---------------------------------------------------

  final _routes = <_Route>[];

  /// Cliente [Dio] com a mesma composição de interceptores de produção
  /// (`dioProvider`) mas com este adaptador no lugar da rede.
  Dio createDio(Ref ref) {
    final dio = Dio(
      BaseOptions(baseUrl: baseUrl, contentType: Headers.jsonContentType),
    )..httpClientAdapter = this;
    final auth = AuthInterceptor(
      getAccessToken:
          () =>
              ref
                  .read(authControllerProvider.notifier)
                  .ensureFreshAccessToken(),
      forceRefresh:
          () => ref.read(authControllerProvider.notifier).forceRefresh(),
    )..attachDio(dio);
    dio.interceptors.addAll([
      CorrelationInterceptor(),
      auth,
      ErrorInterceptor(),
    ]);
    return dio;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Object? body;
    if (requestStream != null) {
      final bytes = <int>[];
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
      if (bytes.isNotEmpty) body = jsonDecode(utf8.decode(bytes));
    }
    final uri = options.uri;
    final recorded = RecordedRequest(
      method: options.method.toUpperCase(),
      uri: uri,
      headers: {
        for (final e in options.headers.entries)
          e.key.toLowerCase(): '${e.value}',
      },
      body: body,
    );
    requests.add(recorded);

    final reply = _dispatch(recorded);
    return ResponseBody.fromString(
      reply.body == null ? '' : jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [reply.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}

  _Reply _dispatch(RecordedRequest r) {
    if (r.uri.host != host) {
      unhandled.add(r);
      return _problem(502, 'bad-gateway');
    }
    for (final route in _routes) {
      if (route.method != r.method) continue;
      final match = RegExp('^${route.pattern}\$').firstMatch(r.path);
      if (match == null) continue;
      final key = r.headers['idempotency-key'];
      final replayId = key == null ? null : '${r.method} ${r.path} $key';
      if (replayId != null && _replays.containsKey(replayId)) {
        return _replays[replayId]!;
      }
      final reply = route.handler(
        _Call(r, [for (var i = 1; i <= match.groupCount; i++) match.group(i)!]),
      );
      if (replayId != null && reply.status < 300) _replays[replayId] = reply;
      return reply;
    }
    unhandled.add(r);
    return _problem(404, 'not-found');
  }

  // --- Handlers: cliente ----------------------------------------------------

  _Reply _searchProviders(_Call c) => _page([_providerSummary]);

  _Reply _getProvider(_Call c) {
    if (c.args.single != providerId) return _problem(404, 'not-found');
    return _ok({
      ..._providerSummary,
      'bio': 'Canalizador há mais de 10 anos em Maputo.',
      'categoryNames': ['Canalização'],
      'zones': [
        {'regionCode': districtCode, 'label': 'KaMpfumo, Cidade de Maputo'},
      ],
      'location': {'lat': -25.9692, 'lon': 32.5732},
      'ratingDistribution': {'1': 0, '2': 0, '3': 1, '4': 2, '5': 9},
      'portfolioImageUrls': <String>[],
      'memberSince': clock.toIso8601String(),
    });
  }

  Map<String, dynamic> _requestJson({
    required String id,
    required String customerId,
    required String title,
    required String status,
    String? description,
    String? urgency,
    Map<String, dynamic>? address,
    String? categoryIdValue,
  }) {
    final category = _categories.where(
      (c) => c['id'] == (categoryIdValue ?? categoryId),
    );
    return {
      'id': id,
      'customerId': customerId,
      'category': category.isEmpty ? null : category.first,
      'title': title,
      'description': description,
      'address': address,
      'urgency': urgency,
      'status': status,
      'images': <Object>[],
      'proposalCount':
          _proposals.values.where((p) => p['requestId'] == id).length,
      'createdAt': clock.toIso8601String(),
      'publishedAt': status == 'DRAFT' ? null : clock.toIso8601String(),
    };
  }

  Map<String, dynamic> _withCount(Map<String, dynamic> request) => {
    ...request,
    'proposalCount':
        _proposals.values.where((p) => p['requestId'] == request['id']).length,
  };

  _Reply _createRequest(_Call c) {
    final body = c.body as Map<String, dynamic>;
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    final id = _id('req');
    _serviceRequests[id] = _requestJson(
      id: id,
      customerId: customerUserId,
      title: body['title'] as String,
      description: body['description'] as String?,
      urgency: body['urgency'] as String?,
      status: 'DRAFT',
      address: body['address'] as Map<String, dynamic>?,
      categoryIdValue: body['categoryId'] as String?,
    );
    return _created(_serviceRequests[id]!);
  }

  /// Publicar dispara o *matching*: o prestador do cenário responde com uma
  /// proposta e abre-se a conversa com o cliente (efeito do servidor).
  _Reply _publishRequest(_Call c) {
    final request = _serviceRequests[c.args.single];
    if (request == null) return _problem(404, 'not-found');
    if (request['status'] != 'DRAFT') return _problem(409, 'conflict');
    request
      ..['status'] = 'PUBLISHED'
      ..['publishedAt'] = clock.toIso8601String();
    final proposalId = _id('prop');
    _proposals[proposalId] = {
      'id': proposalId,
      'requestId': request['id'],
      'providerId': providerId,
      'providerSummary': _providerSummary,
      'price': {'amountCents': 150000, 'currency': 'MZN'},
      'description': 'Troca do sifão e vedação da torneira.',
      'leadTimeDays': 2,
      'status': 'SENT',
      'createdAt': clock.toIso8601String(),
    };
    _messages.add({
      'id': _id('msg'),
      'conversationId': conversationId,
      'senderId': providerUserId,
      'body': 'Bom dia, posso passar amanhã de manhã.',
      'attachments': <Object>[],
      'sentAt': clock.toIso8601String(),
      'readAt': null,
    });
    _conversation = {
      'id': conversationId,
      'counterpartName': 'Carlos Mondlane',
      'counterpartAvatarSeed': providerId,
      'lastMessagePreview': 'Bom dia, posso passar amanhã de manhã.',
      'lastMessageAt': clock.toIso8601String(),
      'unreadCount': 1,
      'requestTitle': request['title'],
    };
    return _ok(_withCount(request));
  }

  _Reply _getRequest(_Call c) {
    final request = _serviceRequests[c.args.single];
    return request == null
        ? _problem(404, 'not-found')
        : _ok(_withCount(request));
  }

  _Reply _listMyRequests(_Call c) {
    final status = c.query['status'];
    return _page([
      for (final r in _serviceRequests.values)
        if (r['customerId'] == customerUserId &&
            (status == null || r['status'] == status))
          _withCount(r),
    ]);
  }

  _Reply _listRequestProposals(_Call c) => _page([
    for (final p in _proposals.values)
      if (p['requestId'] == c.args.single) p,
  ]);

  _Reply _acceptProposal(_Call c) {
    final proposal = _proposals[c.args.single];
    if (proposal == null) return _problem(404, 'not-found');
    if (proposal['status'] != 'SENT') return _problem(409, 'conflict');
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    proposal['status'] = 'ACCEPTED';
    for (final other in _proposals.values) {
      if (other['requestId'] == proposal['requestId'] &&
          other['id'] != proposal['id'] &&
          other['status'] == 'SENT') {
        other['status'] = 'SUPERSEDED';
      }
    }
    _serviceRequests[proposal['requestId']]!['status'] = 'CONFIRMED';
    _bookings[bookingId] = {
      'id': bookingId,
      'proposalId': proposal['id'],
      'status': 'CONFIRMED',
      'requestTitle': _serviceRequests[proposal['requestId']]!['title'],
      'counterpartUserId': providerUserId,
      'counterpartName': 'Carlos Mondlane',
    };
    return _ok(proposal);
  }

  _Reply _listConversations(_Call c) =>
      _page([if (_conversation != null) _conversation!]);

  _Reply _listMessages(_Call c) {
    if (c.args.single != conversationId) return _problem(404, 'not-found');
    // Mais recentes primeiro (contrato).
    return _page(_messages.reversed.toList());
  }

  _Reply _sendMessage(_Call c) {
    if (c.args.single != conversationId) return _problem(404, 'not-found');
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    final text = (c.body as Map<String, dynamic>)['body'] as String;
    final message = {
      'id': _id('msg'),
      'conversationId': conversationId,
      'senderId': customerUserId,
      'body': text,
      'attachments': <Object>[],
      'sentAt': clock.add(const Duration(minutes: 5)).toIso8601String(),
      'readAt': null,
    };
    _messages.add(message);
    _conversation = {
      ..._conversation!,
      'lastMessagePreview': text,
      'unreadCount': 0,
    };
    return _created(message);
  }

  Map<String, dynamic> _bookingDetail(Map<String, dynamic> b) => {
    ...b,
    'canReview':
        b['status'] == 'COMPLETED' &&
        !_reviews.any((r) => r['bookingId'] == b['id']),
  };

  _Reply _getBooking(_Call c) {
    final booking = _bookings[c.args.single];
    return booking == null
        ? _problem(404, 'not-found')
        : _ok(_bookingDetail(booking));
  }

  _Reply _completeBooking(_Call c) {
    final booking = _bookings[c.args.single];
    if (booking == null) return _problem(404, 'not-found');
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    booking
      ..['status'] = 'COMPLETED'
      ..['completedAt'] = clock.add(const Duration(days: 2)).toIso8601String();
    return _ok({
      'id': booking['id'],
      'proposalId': booking['proposalId'],
      'status': 'COMPLETED',
      'completedAt': booking['completedAt'],
    });
  }

  _Reply _createReview(_Call c) {
    final body = c.body as Map<String, dynamic>;
    final booking = _bookings[body['bookingId']];
    if (booking == null) return _problem(404, 'not-found');
    // Só se avalia depois de concluída, e a contraparte é o `users.id`
    // devolvido pela marcação (`counterpartUserId`).
    if (booking['status'] != 'COMPLETED' ||
        body['targetId'] != booking['counterpartUserId']) {
      return _problem(422, 'validation');
    }
    if (_reviews.any((r) => r['bookingId'] == body['bookingId'])) {
      return _problem(409, 'conflict');
    }
    final review = {
      'id': _id('rev'),
      'bookingId': body['bookingId'],
      'authorId': customerUserId,
      'targetId': body['targetId'],
      'rating': body['rating'],
      'comment': body['comment'],
      'createdAt': clock.add(const Duration(days: 2)).toIso8601String(),
    };
    _reviews.add(review);
    return _created(review);
  }

  // --- Handlers: prestador --------------------------------------------------

  _Reply _getMyProfile(_Call c) => _ok(_myProfile);

  _Reply _putMyProfile(_Call c) {
    final body = c.body as Map<String, dynamic>;
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    if ((body['headline'] as String?)?.trim().isEmpty ?? true) {
      return _problem(422, 'validation');
    }
    final names = [
      for (final c in _categories)
        if ((body['categoryIds'] as List).contains(c['id'])) c['name'],
    ];
    final zones = [
      for (final p in _regions)
        for (final d in p['districts'] as List)
          if ((body['regionCodes'] as List).contains(d['code']))
            {'regionCode': d['code'], 'label': '${d['name']}, ${p['name']}'},
    ];
    _myProfile = {
      ..._myProfile,
      'headline': body['headline'],
      'bio': body['bio'] ?? '',
      'categoryNames': names,
      'zones': zones,
    };
    return _ok(_myProfile);
  }

  /// Gating no servidor: sem subscrição que conceda visibilidade, `403`
  /// `subscription-required`; com subscrição mas perfil por aprovar, `403`.
  _Reply? _gate() {
    if (!subscriptionActive) return _problem(403, 'subscription-required');
    if (!providerApproved) return _problem(403, 'provider-not-approved');
    return null;
  }

  _Reply _providerInbox(_Call c) =>
      _gate() ??
      _page([
        for (final r in _serviceRequests.values)
          if (r['status'] == 'PUBLISHED' && r['customerId'] != customerUserId)
            _withCount(r),
      ]);

  _Reply _createProposal(_Call c) {
    final gate = _gate();
    if (gate != null) return gate;
    final requestId = c.args.single;
    final request = _serviceRequests[requestId];
    if (request == null) return _problem(404, 'not-found');
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    final body = c.body as Map<String, dynamic>;
    final price = body['price'] as Map<String, dynamic>;
    if (price['amountCents'] is! int || price['currency'] != 'MZN') {
      return _problem(422, 'validation');
    }
    final id = _id('prop');
    _proposals[id] = {
      'id': id,
      'requestId': requestId,
      'providerId': 'prv-me',
      'providerSummary': {
        ..._providerSummary,
        'id': 'prv-me',
        'displayName': _myProfile['displayName'],
      },
      'price': price,
      'description': body['description'],
      'leadTimeDays': body['leadTimeDays'],
      'validUntil': body['validUntil'],
      'status': 'SENT',
      'createdAt': clock.toIso8601String(),
    };
    return _created(_proposals[id]!);
  }

  _Reply _listMyProposals(_Call c) => _page([
    for (final p in _proposals.values)
      if (p['providerId'] == 'prv-me') p,
  ]);

  _Reply _getMySubscription(_Call c) =>
      _subscription == null ? _problem(404, 'not-found') : _ok(_subscription);

  _Reply _createSubscription(_Call c) {
    final body = c.body as Map<String, dynamic>;
    if (c.header('idempotency-key') == null) return _problem(400, 'validation');
    if (body['planId'] != planId) return _problem(422, 'validation');
    _subscription = {
      'id': 'sub-1',
      'providerId': 'prv-me',
      'planId': planId,
      'status': 'PENDING',
      'cancelAtPeriodEnd': false,
      'agreedPrice': _plan['price'],
      'payer': {'maskedMsisdn': maskedMsisdn, 'wallet': body['wallet']},
    };
    return _created({
      'subscriptionId': 'sub-1',
      'status': 'PENDING',
      'wallet': body['wallet'],
      'maskedMsisdn': maskedMsisdn,
      'chargeStatus': 'PUSH_SENT',
    });
  }

  // --- Respostas ------------------------------------------------------------

  _Reply _ok(Object? body) => _Reply(200, body);
  _Reply _created(Object? body) => _Reply(201, body);
  _Reply _page(List<Object?> items) => _Reply(200, {
    'items': items,
    'page': {'nextCursor': null},
  });

  _Reply _problem(int status, String type) => _Reply(status, {
    'type': 'https://errors.servimatch.pt/$type',
    'title': type,
    'status': status,
  }, contentType: 'application/problem+json');
}

/// Um pedido tal como chegou ao servidor falso.
class RecordedRequest {
  RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    required this.body,
  });

  final String method;
  final Uri uri;

  /// Cabeçalhos com o nome em minúsculas.
  final Map<String, String> headers;
  final Object? body;

  String get path => uri.path;
  String? get idempotencyKey => headers['idempotency-key'];

  Map<String, dynamic> get json => body! as Map<String, dynamic>;

  @override
  String toString() => '$method $path';
}

class _Call {
  _Call(this.request, this.args);

  final RecordedRequest request;
  final List<String> args;

  Object? get body => request.body;
  Map<String, String> get query => request.uri.queryParameters;
  String? header(String name) => request.headers[name];
}

class _Route {
  _Route(this.method, this.pattern, this.handler);

  final String method;
  final String pattern;
  final _Reply Function(_Call) handler;
}

class _Reply {
  _Reply(this.status, this.body, {this.contentType = 'application/json'});

  final int status;
  final Object? body;
  final String contentType;
}
