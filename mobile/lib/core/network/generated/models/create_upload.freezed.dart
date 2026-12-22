// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_upload.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CreateUpload _$CreateUploadFromJson(Map<String, dynamic> json) {
  return _CreateUpload.fromJson(json);
}

/// @nodoc
mixin _$CreateUpload {
  @JsonKey(
    unknownEnumValue: UploadPurpose.unknown,
    toJson: UploadPurpose.toWire,
  )
  UploadPurpose get purpose => throw _privateConstructorUsedError;
  String? get fileName => throw _privateConstructorUsedError;
  String get contentType => throw _privateConstructorUsedError;
  int get contentLength => throw _privateConstructorUsedError;

  /// Serializes this CreateUpload to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CreateUpload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CreateUploadCopyWith<CreateUpload> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CreateUploadCopyWith<$Res> {
  factory $CreateUploadCopyWith(
    CreateUpload value,
    $Res Function(CreateUpload) then,
  ) = _$CreateUploadCopyWithImpl<$Res, CreateUpload>;
  @useResult
  $Res call({
    @JsonKey(
      unknownEnumValue: UploadPurpose.unknown,
      toJson: UploadPurpose.toWire,
    )
    UploadPurpose purpose,
    String? fileName,
    String contentType,
    int contentLength,
  });
}

/// @nodoc
class _$CreateUploadCopyWithImpl<$Res, $Val extends CreateUpload>
    implements $CreateUploadCopyWith<$Res> {
  _$CreateUploadCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CreateUpload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? purpose = null,
    Object? fileName = freezed,
    Object? contentType = null,
    Object? contentLength = null,
  }) {
    return _then(
      _value.copyWith(
            purpose:
                null == purpose
                    ? _value.purpose
                    : purpose // ignore: cast_nullable_to_non_nullable
                        as UploadPurpose,
            fileName:
                freezed == fileName
                    ? _value.fileName
                    : fileName // ignore: cast_nullable_to_non_nullable
                        as String?,
            contentType:
                null == contentType
                    ? _value.contentType
                    : contentType // ignore: cast_nullable_to_non_nullable
                        as String,
            contentLength:
                null == contentLength
                    ? _value.contentLength
                    : contentLength // ignore: cast_nullable_to_non_nullable
                        as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CreateUploadImplCopyWith<$Res>
    implements $CreateUploadCopyWith<$Res> {
  factory _$$CreateUploadImplCopyWith(
    _$CreateUploadImpl value,
    $Res Function(_$CreateUploadImpl) then,
  ) = __$$CreateUploadImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    @JsonKey(
      unknownEnumValue: UploadPurpose.unknown,
      toJson: UploadPurpose.toWire,
    )
    UploadPurpose purpose,
    String? fileName,
    String contentType,
    int contentLength,
  });
}

/// @nodoc
class __$$CreateUploadImplCopyWithImpl<$Res>
    extends _$CreateUploadCopyWithImpl<$Res, _$CreateUploadImpl>
    implements _$$CreateUploadImplCopyWith<$Res> {
  __$$CreateUploadImplCopyWithImpl(
    _$CreateUploadImpl _value,
    $Res Function(_$CreateUploadImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CreateUpload
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? purpose = null,
    Object? fileName = freezed,
    Object? contentType = null,
    Object? contentLength = null,
  }) {
    return _then(
      _$CreateUploadImpl(
        purpose:
            null == purpose
                ? _value.purpose
                : purpose // ignore: cast_nullable_to_non_nullable
                    as UploadPurpose,
        fileName:
            freezed == fileName
                ? _value.fileName
                : fileName // ignore: cast_nullable_to_non_nullable
                    as String?,
        contentType:
            null == contentType
                ? _value.contentType
                : contentType // ignore: cast_nullable_to_non_nullable
                    as String,
        contentLength:
            null == contentLength
                ? _value.contentLength
                : contentLength // ignore: cast_nullable_to_non_nullable
                    as int,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$CreateUploadImpl implements _CreateUpload {
  const _$CreateUploadImpl({
    @JsonKey(
      unknownEnumValue: UploadPurpose.unknown,
      toJson: UploadPurpose.toWire,
    )
    required this.purpose,
    this.fileName,
    required this.contentType,
    required this.contentLength,
  });

  factory _$CreateUploadImpl.fromJson(Map<String, dynamic> json) =>
      _$$CreateUploadImplFromJson(json);

  @override
  @JsonKey(
    unknownEnumValue: UploadPurpose.unknown,
    toJson: UploadPurpose.toWire,
  )
  final UploadPurpose purpose;
  @override
  final String? fileName;
  @override
  final String contentType;
  @override
  final int contentLength;

  @override
  String toString() {
    return 'CreateUpload(purpose: $purpose, fileName: $fileName, contentType: $contentType, contentLength: $contentLength)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CreateUploadImpl &&
            (identical(other.purpose, purpose) || other.purpose == purpose) &&
            (identical(other.fileName, fileName) ||
                other.fileName == fileName) &&
            (identical(other.contentType, contentType) ||
                other.contentType == contentType) &&
            (identical(other.contentLength, contentLength) ||
                other.contentLength == contentLength));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, purpose, fileName, contentType, contentLength);

  /// Create a copy of CreateUpload
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CreateUploadImplCopyWith<_$CreateUploadImpl> get copyWith =>
      __$$CreateUploadImplCopyWithImpl<_$CreateUploadImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CreateUploadImplToJson(this);
  }
}

abstract class _CreateUpload implements CreateUpload {
  const factory _CreateUpload({
    @JsonKey(
      unknownEnumValue: UploadPurpose.unknown,
      toJson: UploadPurpose.toWire,
    )
    required final UploadPurpose purpose,
    final String? fileName,
    required final String contentType,
    required final int contentLength,
  }) = _$CreateUploadImpl;

  factory _CreateUpload.fromJson(Map<String, dynamic> json) =
      _$CreateUploadImpl.fromJson;

  @override
  @JsonKey(
    unknownEnumValue: UploadPurpose.unknown,
    toJson: UploadPurpose.toWire,
  )
  UploadPurpose get purpose;
  @override
  String? get fileName;
  @override
  String get contentType;
  @override
  int get contentLength;

  /// Create a copy of CreateUpload
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CreateUploadImplCopyWith<_$CreateUploadImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
