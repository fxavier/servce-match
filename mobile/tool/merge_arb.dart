// Junta as partes de `lib/l10n/parts/*.arb` em `lib/l10n/app_pt.arb`.
//
// `lib/l10n/app_pt.arb` é SAÍDA GERADA: nunca se edita à mão. Cada feature
// edita só a sua parte (`parts/<feature>.arb`, chaves com o prefixo
// `<feature>_`); só `parts/core.arb` (da base) tem chaves sem prefixo. Assim
// várias lanes mexem em ficheiros diferentes e não há conflitos de merge no
// ARB. Fluxo completo em `lib/l10n/parts/README.md`.
//
// Uso (a partir de `mobile/`):
//
//   dart run tool/merge_arb.dart            # escreve lib/l10n/app_pt.arb
//   dart run tool/merge_arb.dart --check    # só verifica (exit 1 se difere)
//   flutter gen-l10n                        # regenera lib/l10n/generated/**
//
// Regras (falha com código != 0 e mensagem clara):
//  * a mesma chave em duas partes (ou duas vezes na mesma parte);
//  * chave fora de `core` sem o prefixo `<parte>_`;
//  * `@chave` (metadados) sem a chave correspondente na mesma parte;
//  * `@@locale` diferente de `pt`, ou parte que não é um objeto JSON.
// Ordem determinística: `core` primeiro, depois as restantes por nome. Os
// metadados `@chave` ficam logo a seguir à chave.
import 'dart:convert';
import 'dart:io';

/// Erro de validação das partes ARB (mensagem pronta para o terminal).
class ArbMergeException implements Exception {
  const ArbMergeException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Nome da parte que pode ter chaves sem prefixo (propriedade da base).
const coreArbPart = 'core';

/// Junta [parts] (nome da parte sem `.arb` → conteúdo do ficheiro) e devolve
/// o texto final de `app_pt.arb`. Lança [ArbMergeException] se inválido.
String mergeArbParts(Map<String, String> parts) {
  final names =
      parts.keys.toList()..sort((a, b) {
        if (a == coreArbPart) return -1;
        if (b == coreArbPart) return 1;
        return a.compareTo(b);
      });
  if (!names.contains(coreArbPart)) {
    throw const ArbMergeException('Falta a parte obrigatória "core.arb".');
  }

  final merged = <String, Object?>{'@@locale': 'pt'};
  final owner = <String, String>{}; // chave -> parte
  for (final name in names) {
    final source = parts[name]!;
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (e) {
      throw ArbMergeException('$name.arb: JSON inválido (${e.message}).');
    }
    if (decoded is! Map<String, dynamic>) {
      throw ArbMergeException('$name.arb: a raiz tem de ser um objeto JSON.');
    }

    // `jsonDecode` aceita chaves repetidas (fica a última): detetar à parte.
    final seenInFile = <String>{};
    for (final key in topLevelKeys(source)) {
      if (!seenInFile.add(key)) {
        throw ArbMergeException(
          '$name.arb: chave duplicada "$key" no mesmo ficheiro.',
        );
      }
    }

    final prefix = '${name}_';
    for (final entry in decoded.entries) {
      final key = entry.key;
      if (key == '@@locale') {
        if (entry.value != 'pt') {
          throw ArbMergeException(
            '$name.arb: "@@locale" tem de ser "pt" (é "${entry.value}").',
          );
        }
        continue;
      }
      if (key.startsWith('@@')) {
        throw ArbMergeException(
          '$name.arb: chave global "$key" não suportada.',
        );
      }
      final isMeta = key.startsWith('@');
      final base = isMeta ? key.substring(1) : key;
      if (isMeta && !decoded.containsKey(base)) {
        throw ArbMergeException(
          '$name.arb: metadados "$key" sem a chave "$base" na mesma parte.',
        );
      }
      if (name != coreArbPart && !base.startsWith(prefix)) {
        throw ArbMergeException(
          '$name.arb: a chave "$base" tem de começar por "$prefix" '
          '(só core.arb aceita chaves sem prefixo).',
        );
      }
      if (merged.containsKey(key)) {
        throw ArbMergeException(
          'Chave duplicada "$key": em ${owner[key]}.arb e em $name.arb.',
        );
      }
      owner[key] = name;
      merged[key] = entry.value;
    }
  }

  return '${const JsonEncoder.withIndent('  ').convert(merged)}\n';
}

/// Chaves do nível raiz de um objeto JSON, na ordem do ficheiro, incluindo
/// repetições (que `jsonDecode` esconde).
List<String> topLevelKeys(String source) {
  final keys = <String>[];
  var depth = 0;
  var i = 0;
  while (i < source.length) {
    final c = source[i];
    if (c == '"') {
      final buffer = StringBuffer();
      i++;
      while (i < source.length && source[i] != '"') {
        if (source[i] == r'\' && i + 1 < source.length) {
          buffer.write(source[i]);
          i++;
        }
        buffer.write(source[i]);
        i++;
      }
      i++; // fecha as aspas
      if (depth == 1) {
        var j = i;
        while (j < source.length && ' \n\r\t'.contains(source[j])) {
          j++;
        }
        if (j < source.length && source[j] == ':') keys.add(buffer.toString());
      }
      continue;
    }
    if (c == '{' || c == '[') depth++;
    if (c == '}' || c == ']') depth--;
    i++;
  }
  return keys;
}

/// Lê `parts/*.arb` em [partsDir].
Map<String, String> readArbParts(Directory partsDir) => {
  for (final file in partsDir.listSync().whereType<File>())
    if (file.path.endsWith('.arb'))
      file.uri.pathSegments.last.replaceFirst(RegExp(r'\.arb$'), ''):
          file.readAsStringSync(),
};

void main(List<String> args) => exit(run(args));

/// Executa a ferramenta e devolve o código de saída.
int run(List<String> args) {
  final root = File.fromUri(Platform.script).parent.parent;
  final partsDir = Directory('${root.path}/lib/l10n/parts');
  final output = File('${root.path}/lib/l10n/app_pt.arb');
  try {
    final merged = mergeArbParts(readArbParts(partsDir));
    if (args.contains('--check')) {
      if (!output.existsSync() || output.readAsStringSync() != merged) {
        stderr.writeln(
          'lib/l10n/app_pt.arb está desatualizado em relação a '
          'lib/l10n/parts/*.arb (edição à mão ou parte por juntar). '
          'Corre: dart run tool/merge_arb.dart && flutter gen-l10n',
        );
        return 1;
      }
      return 0;
    }
    output.writeAsStringSync(merged);
    stdout.writeln('app_pt.arb gerado a partir de lib/l10n/parts/*.arb');
    return 0;
  } on ArbMergeException catch (e) {
    stderr.writeln('merge_arb: $e');
    return 1;
  }
}
