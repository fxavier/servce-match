import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/app_exception.dart';
import 'package:mobile/core/network/generated/models/models.dart';
import 'package:mobile/shared/idempotency/intent_key.dart';

ServerProblemException _problem(int status) => ServerProblemException(
  ProblemDetails(title: 'x', status: status),
  statusCode: status,
);

void main() {
  test('reuses the key only for an equal intent', () {
    final key = IntentKey();
    final a = key.take('a');
    expect(key.take('a'), a);
    expect(key.take('b'), isNot(a));
  });

  test('keeps the key on offline and 5xx, drops it on 4xx and clear', () {
    final key = IntentKey();
    final first = key.take('a');
    key.settle(const OfflineException());
    expect(key.take('a'), first);
    key.settle(_problem(503));
    expect(key.take('a'), first);
    key.settle(_problem(422));
    final second = key.take('a');
    expect(second, isNot(first));
    key.clear();
    expect(key.take('a'), isNot(second));
  });

  test('the TTL expires an equal intent', () {
    var now = DateTime.utc(2026, 1, 1);
    final key = IntentKey(now: () => now, ttl: const Duration(minutes: 15));
    final first = key.take('a');
    now = now.add(const Duration(minutes: 14));
    expect(key.take('a'), first);
    now = now.add(const Duration(minutes: 2));
    expect(key.take('a'), isNot(first));
  });
}
