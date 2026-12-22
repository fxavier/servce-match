// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review_with_author.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ReviewWithAuthor _$ReviewWithAuthorFromJson(Map<String, dynamic> json) {
  return _ReviewWithAuthor.fromJson(json);
}

/// @nodoc
mixin _$ReviewWithAuthor {
  String get id => throw _privateConstructorUsedError;
  String get authorName => throw _privateConstructorUsedError;
  String get authorAvatarSeed => throw _privateConstructorUsedError;
  String get targetId => throw _privateConstructorUsedError;
  int get rating => throw _privateConstructorUsedError;
  String? get comment => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  String? get providerResponse => throw _privateConstructorUsedError;

  /// Serializes this ReviewWithAuthor to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ReviewWithAuthor
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ReviewWithAuthorCopyWith<ReviewWithAuthor> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ReviewWithAuthorCopyWith<$Res> {
  factory $ReviewWithAuthorCopyWith(
    ReviewWithAuthor value,
    $Res Function(ReviewWithAuthor) then,
  ) = _$ReviewWithAuthorCopyWithImpl<$Res, ReviewWithAuthor>;
  @useResult
  $Res call({
    String id,
    String authorName,
    String authorAvatarSeed,
    String targetId,
    int rating,
    String? comment,
    DateTime createdAt,
    String? providerResponse,
  });
}

/// @nodoc
class _$ReviewWithAuthorCopyWithImpl<$Res, $Val extends ReviewWithAuthor>
    implements $ReviewWithAuthorCopyWith<$Res> {
  _$ReviewWithAuthorCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ReviewWithAuthor
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? authorName = null,
    Object? authorAvatarSeed = null,
    Object? targetId = null,
    Object? rating = null,
    Object? comment = freezed,
    Object? createdAt = null,
    Object? providerResponse = freezed,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            authorName:
                null == authorName
                    ? _value.authorName
                    : authorName // ignore: cast_nullable_to_non_nullable
                        as String,
            authorAvatarSeed:
                null == authorAvatarSeed
                    ? _value.authorAvatarSeed
                    : authorAvatarSeed // ignore: cast_nullable_to_non_nullable
                        as String,
            targetId:
                null == targetId
                    ? _value.targetId
                    : targetId // ignore: cast_nullable_to_non_nullable
                        as String,
            rating:
                null == rating
                    ? _value.rating
                    : rating // ignore: cast_nullable_to_non_nullable
                        as int,
            comment:
                freezed == comment
                    ? _value.comment
                    : comment // ignore: cast_nullable_to_non_nullable
                        as String?,
            createdAt:
                null == createdAt
                    ? _value.createdAt
                    : createdAt // ignore: cast_nullable_to_non_nullable
                        as DateTime,
            providerResponse:
                freezed == providerResponse
                    ? _value.providerResponse
                    : providerResponse // ignore: cast_nullable_to_non_nullable
                        as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ReviewWithAuthorImplCopyWith<$Res>
    implements $ReviewWithAuthorCopyWith<$Res> {
  factory _$$ReviewWithAuthorImplCopyWith(
    _$ReviewWithAuthorImpl value,
    $Res Function(_$ReviewWithAuthorImpl) then,
  ) = __$$ReviewWithAuthorImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String authorName,
    String authorAvatarSeed,
    String targetId,
    int rating,
    String? comment,
    DateTime createdAt,
    String? providerResponse,
  });
}

/// @nodoc
class __$$ReviewWithAuthorImplCopyWithImpl<$Res>
    extends _$ReviewWithAuthorCopyWithImpl<$Res, _$ReviewWithAuthorImpl>
    implements _$$ReviewWithAuthorImplCopyWith<$Res> {
  __$$ReviewWithAuthorImplCopyWithImpl(
    _$ReviewWithAuthorImpl _value,
    $Res Function(_$ReviewWithAuthorImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ReviewWithAuthor
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? authorName = null,
    Object? authorAvatarSeed = null,
    Object? targetId = null,
    Object? rating = null,
    Object? comment = freezed,
    Object? createdAt = null,
    Object? providerResponse = freezed,
  }) {
    return _then(
      _$ReviewWithAuthorImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        authorName:
            null == authorName
                ? _value.authorName
                : authorName // ignore: cast_nullable_to_non_nullable
                    as String,
        authorAvatarSeed:
            null == authorAvatarSeed
                ? _value.authorAvatarSeed
                : authorAvatarSeed // ignore: cast_nullable_to_non_nullable
                    as String,
        targetId:
            null == targetId
                ? _value.targetId
                : targetId // ignore: cast_nullable_to_non_nullable
                    as String,
        rating:
            null == rating
                ? _value.rating
                : rating // ignore: cast_nullable_to_non_nullable
                    as int,
        comment:
            freezed == comment
                ? _value.comment
                : comment // ignore: cast_nullable_to_non_nullable
                    as String?,
        createdAt:
            null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                    as DateTime,
        providerResponse:
            freezed == providerResponse
                ? _value.providerResponse
                : providerResponse // ignore: cast_nullable_to_non_nullable
                    as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ReviewWithAuthorImpl implements _ReviewWithAuthor {
  const _$ReviewWithAuthorImpl({
    required this.id,
    required this.authorName,
    required this.authorAvatarSeed,
    required this.targetId,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.providerResponse,
  });

  factory _$ReviewWithAuthorImpl.fromJson(Map<String, dynamic> json) =>
      _$$ReviewWithAuthorImplFromJson(json);

  @override
  final String id;
  @override
  final String authorName;
  @override
  final String authorAvatarSeed;
  @override
  final String targetId;
  @override
  final int rating;
  @override
  final String? comment;
  @override
  final DateTime createdAt;
  @override
  final String? providerResponse;

  @override
  String toString() {
    return 'ReviewWithAuthor(id: $id, authorName: $authorName, authorAvatarSeed: $authorAvatarSeed, targetId: $targetId, rating: $rating, comment: $comment, createdAt: $createdAt, providerResponse: $providerResponse)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ReviewWithAuthorImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.authorName, authorName) ||
                other.authorName == authorName) &&
            (identical(other.authorAvatarSeed, authorAvatarSeed) ||
                other.authorAvatarSeed == authorAvatarSeed) &&
            (identical(other.targetId, targetId) ||
                other.targetId == targetId) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.comment, comment) || other.comment == comment) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.providerResponse, providerResponse) ||
                other.providerResponse == providerResponse));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    authorName,
    authorAvatarSeed,
    targetId,
    rating,
    comment,
    createdAt,
    providerResponse,
  );

  /// Create a copy of ReviewWithAuthor
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ReviewWithAuthorImplCopyWith<_$ReviewWithAuthorImpl> get copyWith =>
      __$$ReviewWithAuthorImplCopyWithImpl<_$ReviewWithAuthorImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ReviewWithAuthorImplToJson(this);
  }
}

abstract class _ReviewWithAuthor implements ReviewWithAuthor {
  const factory _ReviewWithAuthor({
    required final String id,
    required final String authorName,
    required final String authorAvatarSeed,
    required final String targetId,
    required final int rating,
    final String? comment,
    required final DateTime createdAt,
    final String? providerResponse,
  }) = _$ReviewWithAuthorImpl;

  factory _ReviewWithAuthor.fromJson(Map<String, dynamic> json) =
      _$ReviewWithAuthorImpl.fromJson;

  @override
  String get id;
  @override
  String get authorName;
  @override
  String get authorAvatarSeed;
  @override
  String get targetId;
  @override
  int get rating;
  @override
  String? get comment;
  @override
  DateTime get createdAt;
  @override
  String? get providerResponse;

  /// Create a copy of ReviewWithAuthor
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ReviewWithAuthorImplCopyWith<_$ReviewWithAuthorImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
