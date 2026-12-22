// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CreateReview _$CreateReviewFromJson(Map<String, dynamic> json) {
  return _CreateReview.fromJson(json);
}

/// @nodoc
mixin _$CreateReview {
  String get bookingId => throw _privateConstructorUsedError;
  String get targetId => throw _privateConstructorUsedError;
  int get rating => throw _privateConstructorUsedError;
  String? get comment => throw _privateConstructorUsedError;

  /// Serializes this CreateReview to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CreateReview
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CreateReviewCopyWith<CreateReview> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CreateReviewCopyWith<$Res> {
  factory $CreateReviewCopyWith(
    CreateReview value,
    $Res Function(CreateReview) then,
  ) = _$CreateReviewCopyWithImpl<$Res, CreateReview>;
  @useResult
  $Res call({String bookingId, String targetId, int rating, String? comment});
}

/// @nodoc
class _$CreateReviewCopyWithImpl<$Res, $Val extends CreateReview>
    implements $CreateReviewCopyWith<$Res> {
  _$CreateReviewCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CreateReview
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? bookingId = null,
    Object? targetId = null,
    Object? rating = null,
    Object? comment = freezed,
  }) {
    return _then(
      _value.copyWith(
            bookingId:
                null == bookingId
                    ? _value.bookingId
                    : bookingId // ignore: cast_nullable_to_non_nullable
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
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CreateReviewImplCopyWith<$Res>
    implements $CreateReviewCopyWith<$Res> {
  factory _$$CreateReviewImplCopyWith(
    _$CreateReviewImpl value,
    $Res Function(_$CreateReviewImpl) then,
  ) = __$$CreateReviewImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String bookingId, String targetId, int rating, String? comment});
}

/// @nodoc
class __$$CreateReviewImplCopyWithImpl<$Res>
    extends _$CreateReviewCopyWithImpl<$Res, _$CreateReviewImpl>
    implements _$$CreateReviewImplCopyWith<$Res> {
  __$$CreateReviewImplCopyWithImpl(
    _$CreateReviewImpl _value,
    $Res Function(_$CreateReviewImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CreateReview
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? bookingId = null,
    Object? targetId = null,
    Object? rating = null,
    Object? comment = freezed,
  }) {
    return _then(
      _$CreateReviewImpl(
        bookingId:
            null == bookingId
                ? _value.bookingId
                : bookingId // ignore: cast_nullable_to_non_nullable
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
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$CreateReviewImpl implements _CreateReview {
  const _$CreateReviewImpl({
    required this.bookingId,
    required this.targetId,
    required this.rating,
    this.comment,
  });

  factory _$CreateReviewImpl.fromJson(Map<String, dynamic> json) =>
      _$$CreateReviewImplFromJson(json);

  @override
  final String bookingId;
  @override
  final String targetId;
  @override
  final int rating;
  @override
  final String? comment;

  @override
  String toString() {
    return 'CreateReview(bookingId: $bookingId, targetId: $targetId, rating: $rating, comment: $comment)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CreateReviewImpl &&
            (identical(other.bookingId, bookingId) ||
                other.bookingId == bookingId) &&
            (identical(other.targetId, targetId) ||
                other.targetId == targetId) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.comment, comment) || other.comment == comment));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, bookingId, targetId, rating, comment);

  /// Create a copy of CreateReview
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CreateReviewImplCopyWith<_$CreateReviewImpl> get copyWith =>
      __$$CreateReviewImplCopyWithImpl<_$CreateReviewImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CreateReviewImplToJson(this);
  }
}

abstract class _CreateReview implements CreateReview {
  const factory _CreateReview({
    required final String bookingId,
    required final String targetId,
    required final int rating,
    final String? comment,
  }) = _$CreateReviewImpl;

  factory _CreateReview.fromJson(Map<String, dynamic> json) =
      _$CreateReviewImpl.fromJson;

  @override
  String get bookingId;
  @override
  String get targetId;
  @override
  int get rating;
  @override
  String? get comment;

  /// Create a copy of CreateReview
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CreateReviewImplCopyWith<_$CreateReviewImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
