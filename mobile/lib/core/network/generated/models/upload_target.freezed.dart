// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'upload_target.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UploadTarget _$UploadTargetFromJson(Map<String, dynamic> json) {
  return _UploadTarget.fromJson(json);
}

/// @nodoc
mixin _$UploadTarget {
  String get imageId => throw _privateConstructorUsedError;
  String get uploadUrl => throw _privateConstructorUsedError;
  String get method => throw _privateConstructorUsedError;
  Map<String, String> get headers => throw _privateConstructorUsedError;
  DateTime get expiresAt => throw _privateConstructorUsedError;
  int? get maxSizeBytes => throw _privateConstructorUsedError;

  /// Serializes this UploadTarget to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UploadTarget
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UploadTargetCopyWith<UploadTarget> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UploadTargetCopyWith<$Res> {
  factory $UploadTargetCopyWith(
    UploadTarget value,
    $Res Function(UploadTarget) then,
  ) = _$UploadTargetCopyWithImpl<$Res, UploadTarget>;
  @useResult
  $Res call({
    String imageId,
    String uploadUrl,
    String method,
    Map<String, String> headers,
    DateTime expiresAt,
    int? maxSizeBytes,
  });
}

/// @nodoc
class _$UploadTargetCopyWithImpl<$Res, $Val extends UploadTarget>
    implements $UploadTargetCopyWith<$Res> {
  _$UploadTargetCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UploadTarget
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? imageId = null,
    Object? uploadUrl = null,
    Object? method = null,
    Object? headers = null,
    Object? expiresAt = null,
    Object? maxSizeBytes = freezed,
  }) {
    return _then(
      _value.copyWith(
            imageId:
                null == imageId
                    ? _value.imageId
                    : imageId // ignore: cast_nullable_to_non_nullable
                        as String,
            uploadUrl:
                null == uploadUrl
                    ? _value.uploadUrl
                    : uploadUrl // ignore: cast_nullable_to_non_nullable
                        as String,
            method:
                null == method
                    ? _value.method
                    : method // ignore: cast_nullable_to_non_nullable
                        as String,
            headers:
                null == headers
                    ? _value.headers
                    : headers // ignore: cast_nullable_to_non_nullable
                        as Map<String, String>,
            expiresAt:
                null == expiresAt
                    ? _value.expiresAt
                    : expiresAt // ignore: cast_nullable_to_non_nullable
                        as DateTime,
            maxSizeBytes:
                freezed == maxSizeBytes
                    ? _value.maxSizeBytes
                    : maxSizeBytes // ignore: cast_nullable_to_non_nullable
                        as int?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$UploadTargetImplCopyWith<$Res>
    implements $UploadTargetCopyWith<$Res> {
  factory _$$UploadTargetImplCopyWith(
    _$UploadTargetImpl value,
    $Res Function(_$UploadTargetImpl) then,
  ) = __$$UploadTargetImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String imageId,
    String uploadUrl,
    String method,
    Map<String, String> headers,
    DateTime expiresAt,
    int? maxSizeBytes,
  });
}

/// @nodoc
class __$$UploadTargetImplCopyWithImpl<$Res>
    extends _$UploadTargetCopyWithImpl<$Res, _$UploadTargetImpl>
    implements _$$UploadTargetImplCopyWith<$Res> {
  __$$UploadTargetImplCopyWithImpl(
    _$UploadTargetImpl _value,
    $Res Function(_$UploadTargetImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UploadTarget
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? imageId = null,
    Object? uploadUrl = null,
    Object? method = null,
    Object? headers = null,
    Object? expiresAt = null,
    Object? maxSizeBytes = freezed,
  }) {
    return _then(
      _$UploadTargetImpl(
        imageId:
            null == imageId
                ? _value.imageId
                : imageId // ignore: cast_nullable_to_non_nullable
                    as String,
        uploadUrl:
            null == uploadUrl
                ? _value.uploadUrl
                : uploadUrl // ignore: cast_nullable_to_non_nullable
                    as String,
        method:
            null == method
                ? _value.method
                : method // ignore: cast_nullable_to_non_nullable
                    as String,
        headers:
            null == headers
                ? _value._headers
                : headers // ignore: cast_nullable_to_non_nullable
                    as Map<String, String>,
        expiresAt:
            null == expiresAt
                ? _value.expiresAt
                : expiresAt // ignore: cast_nullable_to_non_nullable
                    as DateTime,
        maxSizeBytes:
            freezed == maxSizeBytes
                ? _value.maxSizeBytes
                : maxSizeBytes // ignore: cast_nullable_to_non_nullable
                    as int?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$UploadTargetImpl implements _UploadTarget {
  const _$UploadTargetImpl({
    required this.imageId,
    required this.uploadUrl,
    this.method = 'PUT',
    required final Map<String, String> headers,
    required this.expiresAt,
    this.maxSizeBytes,
  }) : _headers = headers;

  factory _$UploadTargetImpl.fromJson(Map<String, dynamic> json) =>
      _$$UploadTargetImplFromJson(json);

  @override
  final String imageId;
  @override
  final String uploadUrl;
  @override
  @JsonKey()
  final String method;
  final Map<String, String> _headers;
  @override
  Map<String, String> get headers {
    if (_headers is EqualUnmodifiableMapView) return _headers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_headers);
  }

  @override
  final DateTime expiresAt;
  @override
  final int? maxSizeBytes;

  @override
  String toString() {
    return 'UploadTarget(imageId: $imageId, uploadUrl: $uploadUrl, method: $method, headers: $headers, expiresAt: $expiresAt, maxSizeBytes: $maxSizeBytes)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UploadTargetImpl &&
            (identical(other.imageId, imageId) || other.imageId == imageId) &&
            (identical(other.uploadUrl, uploadUrl) ||
                other.uploadUrl == uploadUrl) &&
            (identical(other.method, method) || other.method == method) &&
            const DeepCollectionEquality().equals(other._headers, _headers) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.maxSizeBytes, maxSizeBytes) ||
                other.maxSizeBytes == maxSizeBytes));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    imageId,
    uploadUrl,
    method,
    const DeepCollectionEquality().hash(_headers),
    expiresAt,
    maxSizeBytes,
  );

  /// Create a copy of UploadTarget
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UploadTargetImplCopyWith<_$UploadTargetImpl> get copyWith =>
      __$$UploadTargetImplCopyWithImpl<_$UploadTargetImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UploadTargetImplToJson(this);
  }
}

abstract class _UploadTarget implements UploadTarget {
  const factory _UploadTarget({
    required final String imageId,
    required final String uploadUrl,
    final String method,
    required final Map<String, String> headers,
    required final DateTime expiresAt,
    final int? maxSizeBytes,
  }) = _$UploadTargetImpl;

  factory _UploadTarget.fromJson(Map<String, dynamic> json) =
      _$UploadTargetImpl.fromJson;

  @override
  String get imageId;
  @override
  String get uploadUrl;
  @override
  String get method;
  @override
  Map<String, String> get headers;
  @override
  DateTime get expiresAt;
  @override
  int? get maxSizeBytes;

  /// Create a copy of UploadTarget
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UploadTargetImplCopyWith<_$UploadTargetImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
