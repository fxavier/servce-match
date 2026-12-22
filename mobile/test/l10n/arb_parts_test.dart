import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/merge_arb.dart';

String _arb(Map<String, Object?> entries) =>
    jsonEncode({'@@locale': 'pt', ...entries});

void main() {
  group('mergeArbParts', () {
    test('core primeiro, depois as partes por ordem alfabética', () {
      final merged =
          jsonDecode(
                mergeArbParts({
                  'search': _arb({'search_title': 'Pesquisar'}),
                  'chat': _arb({'chat_title': 'Conversas'}),
                  'core': _arb({'appTitle': 'ServiMatch'}),
                }),
              )
              as Map<String, dynamic>;
      expect(merged.keys.toList(), [
        '@@locale',
        'appTitle',
        'chat_title',
        'search_title',
      ]);
    });

    test('os metadados @chave ficam colados à chave', () {
      final merged = mergeArbParts({
        'core': _arb({
          'greeting': 'Olá {name}',
          '@greeting': {
            'placeholders': {
              'name': {'type': 'String'},
            },
          },
          'other': 'x',
        }),
      });
      final keys = (jsonDecode(merged) as Map<String, dynamic>).keys.toList();
      expect(keys.indexOf('@greeting'), keys.indexOf('greeting') + 1);
    });

    test('chave duplicada entre partes falha e nomeia as duas', () {
      expect(
        () => mergeArbParts({
          'core': _arb({'chat_title': 'a'}),
          'chat': _arb({'chat_title': 'b'}),
        }),
        throwsA(
          isA<ArbMergeException>().having(
            (e) => e.message,
            'message',
            allOf(contains('chat_title'), contains('core'), contains('chat')),
          ),
        ),
      );
    });

    test('chave duplicada no mesmo ficheiro falha', () {
      expect(
        () => mergeArbParts({'core': '{"@@locale":"pt","a":"1","a":"2"}'}),
        throwsA(
          isA<ArbMergeException>().having(
            (e) => e.message,
            'message',
            contains('duplicada'),
          ),
        ),
      );
    });

    test(
      'chaves aninhadas iguais (placeholders) não contam como duplicadas',
      () {
        expect(
          () => mergeArbParts({
            'core': _arb({
              'a': '{x}',
              '@a': {
                'placeholders': {
                  'x': {'type': 'String'},
                },
              },
              'b': '{x}',
              '@b': {
                'placeholders': {
                  'x': {'type': 'String'},
                },
              },
            }),
          }),
          returnsNormally,
        );
      },
    );

    test('chave de lane sem o prefixo da parte falha', () {
      expect(
        () => mergeArbParts({
          'core': _arb({}),
          'chat': _arb({'title': 'sem prefixo'}),
        }),
        throwsA(
          isA<ArbMergeException>().having(
            (e) => e.message,
            'message',
            contains('chat_'),
          ),
        ),
      );
    });

    test('o prefixo é o da própria parte (não de outra)', () {
      expect(
        () => mergeArbParts({
          'core': _arb({}),
          'chat': _arb({'search_title': 'x'}),
        }),
        throwsA(isA<ArbMergeException>()),
      );
    });

    test('metadados sem a chave correspondente falham', () {
      expect(
        () => mergeArbParts({
          'core': _arb({'@orfa': <String, Object?>{}}),
        }),
        throwsA(isA<ArbMergeException>()),
      );
    });

    test('falta o core / JSON inválido / locale errado falham', () {
      expect(
        () => mergeArbParts({'chat': _arb({})}),
        throwsA(isA<ArbMergeException>()),
      );
      expect(
        () => mergeArbParts({'core': '{'}),
        throwsA(isA<ArbMergeException>()),
      );
      expect(
        () => mergeArbParts({'core': '{"@@locale":"en"}'}),
        throwsA(isA<ArbMergeException>()),
      );
    });
  });

  group('ficheiros reais', () {
    test('as partes são válidas e app_pt.arb == merge(partes)', () {
      final merged = mergeArbParts(readArbParts(Directory('lib/l10n/parts')));
      final onDisk = File('lib/l10n/app_pt.arb').readAsStringSync();
      expect(
        onDisk,
        merged,
        reason:
            'app_pt.arb é gerado: corre `dart run tool/merge_arb.dart && '
            'flutter gen-l10n` e faz commit do resultado (nunca edites à mão).',
      );
    });

    test('existem as partes das lanes', () {
      final names = readArbParts(Directory('lib/l10n/parts')).keys.toSet();
      expect(
        names,
        containsAll([
          'core',
          'search',
          'chat',
          'provider_profile',
          'provider_work',
          'customer_flow',
          'subscription',
        ]),
      );
    });
  });
}
