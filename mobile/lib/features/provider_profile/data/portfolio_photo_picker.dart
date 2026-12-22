import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Foto escolhida na galeria, já em memória.
class PickedPhoto {
  const PickedPhoto({required this.bytes, this.fileName});

  final Uint8List bytes;
  final String? fileName;
}

/// Costura para a escolha de fotos: os testes substituem-na (o plugin não
/// corre em `flutter test`).
abstract interface class PortfolioPhotoPicker {
  /// `null` se o utilizador cancelar.
  Future<PickedPhoto?> pick();
}

const _maxDimension = 2048.0;
const _jpegQuality = 85;

/// Galeria do sistema (Photo Picker no Android, PHPicker no iOS: não pede
/// permissões alargadas).
class GalleryPhotoPicker implements PortfolioPhotoPicker {
  GalleryPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: _maxDimension,
      maxHeight: _maxDimension,
      imageQuality: _jpegQuality,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedPhoto(bytes: bytes, fileName: file.name);
  }
}

/// Tipos que o contrato aceita para fotos (`CreateUpload.contentType`).
/// O tipo vem **só** dos *magic bytes*: nem a extensão nem o que o *picker*
/// declara contam (o servidor valida os bytes e o tipo faz parte do URL
/// assinado). `null` = formato não suportado: a foto nem sai do dispositivo.
String? sniffImageContentType(Uint8List bytes) {
  bool starts(List<int> magic, [int offset = 0]) =>
      bytes.length >= offset + magic.length &&
      [
        for (var i = 0; i < magic.length; i++) bytes[offset + i] == magic[i],
      ].every((b) => b);
  if (starts(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (starts(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
    return 'image/png';
  }
  if (starts(const [0x52, 0x49, 0x46, 0x46]) &&
      starts(const [0x57, 0x45, 0x42, 0x50], 8)) {
    return 'image/webp';
  }
  return null;
}

final portfolioPhotoPickerProvider = Provider<PortfolioPhotoPicker>(
  (ref) => GalleryPhotoPicker(),
);
