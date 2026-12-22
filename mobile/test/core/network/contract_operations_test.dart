import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import 'operations_table.dart';

/// Prende a tabela de operações (e, por ela, o cliente) ao contrato
/// `docs/api/openapi.yaml`: método, caminho, parâmetros de query e
/// `Idempotency-Key` têm de coincidir, e nenhuma operação do contrato fica
/// de fora (exceto administração e webhook).
class _ContractOp {
  _ContractOp(this.id, this.method, this.path, this.query, this.idempotent);
  final String id;
  final String method;
  final String path;
  final Set<String> query;
  final bool idempotent;
}

const _methods = ['get', 'post', 'put', 'delete', 'patch'];

/// Operações do contrato que o cliente móvel deliberadamente não cobre.
bool _excluded(String id, String path, YamlMap op) =>
    path.startsWith('/v1/admin/') ||
    (op['tags'] as YamlList?)?.contains('Admin') == true ||
    id == 'paymentWebhook';

Map<String, _ContractOp> _load() {
  final doc =
      loadYaml(File('../docs/api/openapi.yaml').readAsStringSync()) as YamlMap;
  final components = (doc['components'] as YamlMap)['parameters'] as YamlMap;

  YamlMap resolve(Object? param) {
    final map = param as YamlMap;
    final ref = map[r'$ref'] as String?;
    if (ref == null) return map;
    return components[ref.split('/').last] as YamlMap;
  }

  final result = <String, _ContractOp>{};
  (doc['paths'] as YamlMap).forEach((path, item) {
    for (final method in _methods) {
      final op = (item as YamlMap)[method] as YamlMap?;
      if (op == null) continue;
      final id = op['operationId'] as String;
      if (_excluded(id, path as String, op)) continue;
      final params = [...?(op['parameters'] as YamlList?)?.map(resolve)];
      result[id] = _ContractOp(
        id,
        method.toUpperCase(),
        path,
        {
          for (final p in params)
            if (p['in'] == 'query') p['name'] as String,
        },
        params.any(
          (p) => p['in'] == 'header' && p['name'] == 'Idempotency-Key',
        ),
      );
    }
  });
  return result;
}

void main() {
  final contract = _load();

  test('o contrato foi lido (há operações)', () {
    expect(contract.length, greaterThan(25));
  });

  test(
    'toda a operação não-admin e não-webhook do contrato está na tabela',
    () {
      final inTable = operationsTable.map((o) => o.id).toSet();
      expect(contract.keys.toSet().difference(inTable), isEmpty);
    },
  );

  test('a tabela não tem operações inexistentes no contrato', () {
    final ids = operationsTable.map((o) => o.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'ids repetidos');
    expect(ids.toSet().difference(contract.keys.toSet()), isEmpty);
  });

  for (final entry in operationsTable) {
    test(
      '${entry.id}: método, caminho, query e Idempotency-Key = contrato',
      () {
        final op = contract[entry.id]!;
        expect(entry.method, op.method);
        expect(entry.path, op.path);
        expect(entry.query, op.query);
        expect(entry.idempotent, op.idempotent);
      },
    );
  }
}
