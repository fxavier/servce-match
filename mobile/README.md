# ServiMatch — app móvel (Flutter)

App única para cliente e prestador (iOS + Android). Ver ADR-0008 e ADR-0009.

## Versão do Flutter

A versão está fixada num só sítio: **`mobile/.fvmrc`** (Flutter 3.32.0).
A CI (`.github/workflows/ci.yml`, job mobile) lê esse ficheiro através de
`flutter-version-file`, por isso a máquina local e a CI não derivam.
Para subir a versão, altera apenas o `.fvmrc`.

Com uma versão diferente `flutter pub get` pode falhar (p. ex. `intl` é fixado
pelo SDK; o 3.29.x não resolve `intl ^0.20.2`).

### Instalar com FVM (recomendado)

```bash
dart pub global activate fvm      # ou: brew install fvm
cd mobile
fvm install                       # lê .fvmrc
fvm flutter pub get
fvm flutter --version             # deve indicar 3.32.0
```

Usa `fvm flutter ...` em vez de `flutter ...` (ou configura o SDK do IDE para
`.fvm/flutter_sdk`).

### Sem FVM

Instala manualmente o Flutter 3.32.0 (`git clone -b 3.32.0 https://github.com/flutter/flutter.git`)
e põe o seu `bin` no `PATH`.

## Comandos

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
dart run build_runner build --delete-conflicting-outputs
```
