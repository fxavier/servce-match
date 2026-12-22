import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Foto escolhida na galeria, já em memória.
class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.contentType,
    this.fileName,
  });

  final Uint8List bytes;
  final String contentType;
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
    return PickedPhoto(
      bytes: bytes,
      contentType: sniffContentType(bytes, file.name),
      fileName: file.name,
    );
  }

  /// O tipo declarado tem de bater com o conteúdo (o servidor valida os
  /// *magic bytes*): o *picker* pode recodificar a imagem, por isso olha-se
  /// aos bytes antes da extensão.
  static String sniffContentType(Uint8List bytes, String name) {
    bool starts(List<int> magic) =>
        bytes.length >= magic.length &&
        [
          for (var i = 0; i < magic.length; i++) bytes[i] == magic[i],
        ].every((b) => b);
    if (starts(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
    if (starts(const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
    if (starts(const [0x52, 0x49, 0x46, 0x46]) &&
        bytes.length >= 12 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

final portfolioPhotoPickerProvider = Provider<PortfolioPhotoPicker>(
  (ref) => GalleryPhotoPicker(),
);
