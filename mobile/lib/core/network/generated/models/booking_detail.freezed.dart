// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

BookingDetail _$BookingDetailFromJson(Map<String, dynamic> json) {
  return _BookingDetail.fromJson(json);
}

/// @nodoc
mixin _$BookingDetail {
  String get id => throw _privateConstructorUsedError;
  String get proposalId => throw _privateConstructorUsedError;
  DateTime? get scheduledStart => throw _privateConstructorUsedError;
  DateTime? get scheduledEnd => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: BookingStatus.unknown)
  BookingStatus get status => throw _privateConstructorUsedError;
  DateTime? get completedAt => throw _privateConstructorUsedError;
  String get requestTitle => throw _privateConstructorUsedError;
  String get counterpartUserId => throw _privateConstructorUsedError;
  String get counterpartName => throw _privateConstructorUsedError;
  bool get canReview => throw _privateConstructorUsedError;

  /// Serializes this BookingDetail to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of BookingDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $BookingDetailCopyWith<BookingDetail> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $BookingDetailCopyWith<$Res> {
  factory $BookingDetailCopyWith(
    BookingDetail value,
    $Res Function(BookingDetail) then,
  ) = _$BookingDetailCopyWithImpl<$Res, BookingDetail>;
  @useResult
  $Res call({
    String id,
    String proposalId,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown) BookingStatus status,
    DateTime? completedAt,
    String requestTitle,
    String counterpartUserId,
    String counterpartName,
    bool canReview,
  });
}

/// @nodoc
class _$BookingDetailCopyWithImpl<$Res, $Val extends BookingDetail>
    implements $BookingDetailCopyWith<$Res> {
  _$BookingDetailCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of BookingDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? proposalId = null,
    Object? scheduledStart = freezed,
    Object? scheduledEnd = freezed,
    Object? status = null,
    Object? completedAt = freezed,
    Object? requestTitle = null,
    Object? counterpartUserId = null,
    Object? counterpartName = null,
    Object? canReview = null,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            proposalId:
                null == proposalId
                    ? _value.proposalId
                    : proposalId // ignore: cast_nullable_to_non_nullable
                        as String,
            scheduledStart:
                freezed == scheduledStart
                    ? _value.scheduledStart
                    : scheduledStart // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            scheduledEnd:
                freezed == scheduledEnd
                    ? _value.scheduledEnd
                    : scheduledEnd // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            status:
                null == status
                    ? _value.status
                    : status // ignore: cast_nullable_to_non_nullable
                        as BookingStatus,
            completedAt:
                freezed == completedAt
                    ? _value.completedAt
                    : completedAt // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            requestTitle:
                null == requestTitle
                    ? _value.requestTitle
                    : requestTitle // ignore: cast_nullable_to_non_nullable
                        as String,
            counterpartUserId:
                null == counterpartUserId
                    ? _value.counterpartUserId
                    : counterpartUserId // ignore: cast_nullable_to_non_nullable
                        as String,
            counterpartName:
                null == counterpartName
                    ? _value.counterpartName
                    : counterpartName // ignore: cast_nullable_to_non_nullable
                        as String,
            canReview:
                null == canReview
                    ? _value.canReview
                    : canReview // ignore: cast_nullable_to_non_nullable
                        as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$BookingDetailImplCopyWith<$Res>
    implements $BookingDetailCopyWith<$Res> {
  factory _$$BookingDetailImplCopyWith(
    _$BookingDetailImpl value,
    $Res Function(_$BookingDetailImpl) then,
  ) = __$$BookingDetailImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String proposalId,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown) BookingStatus status,
    DateTime? completedAt,
    String requestTitle,
    String counterpartUserId,
    String counterpartName,
    bool canReview,
  });
}

/// @nodoc
class __$$BookingDetailImplCopyWithImpl<$Res>
    extends _$BookingDetailCopyWithImpl<$Res, _$BookingDetailImpl>
    implements _$$BookingDetailImplCopyWith<$Res> {
  __$$BookingDetailImplCopyWithImpl(
    _$BookingDetailImpl _value,
    $Res Function(_$BookingDetailImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of BookingDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? proposalId = null,
    Object? scheduledStart = freezed,
    Object? scheduledEnd = freezed,
    Object? status = null,
    Object? completedAt = freezed,
    Object? requestTitle = null,
    Object? counterpartUserId = null,
    Object? counterpartName = null,
    Object? canReview = null,
  }) {
    return _then(
      _$BookingDetailImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        proposalId:
            null == proposalId
                ? _value.proposalId
                : proposalId // ignore: cast_nullable_to_non_nullable
                    as String,
        scheduledStart:
            freezed == scheduledStart
                ? _value.scheduledStart
                : scheduledStart // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        scheduledEnd:
            freezed == scheduledEnd
                ? _value.scheduledEnd
                : scheduledEnd // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        status:
            null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                    as BookingStatus,
        completedAt:
            freezed == completedAt
                ? _value.completedAt
                : completedAt // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        requestTitle:
            null == requestTitle
                ? _value.requestTitle
                : requestTitle // ignore: cast_nullable_to_non_nullable
                    as String,
        counterpartUserId:
            null == counterpartUserId
                ? _value.counterpartUserId
                : counterpartUserId // ignore: cast_nullable_to_non_nullable
                    as String,
        counterpartName:
            null == counterpartName
                ? _value.counterpartName
                : counterpartName // ignore: cast_nullable_to_non_nullable
                    as String,
        canReview:
            null == canReview
                ? _value.canReview
                : canReview // ignore: cast_nullable_to_non_nullable
                    as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$BookingDetailImpl implements _BookingDetail {
  const _$BookingDetailImpl({
    required this.id,
    required this.proposalId,
    this.scheduledStart,
    this.scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown) required this.status,
    this.completedAt,
    required this.requestTitle,
    required this.counterpartUserId,
    required this.counterpartName,
    required this.canReview,
  });

  factory _$BookingDetailImpl.fromJson(Map<String, dynamic> json) =>
      _$$BookingDetailImplFromJson(json);

  @override
  final String id;
  @override
  final String proposalId;
  @override
  final DateTime? scheduledStart;
  @override
  final DateTime? scheduledEnd;
  @override
  @JsonKey(unknownEnumValue: BookingStatus.unknown)
  final BookingStatus status;
  @override
  final DateTime? completedAt;
  @override
  final String requestTitle;
  @override
  final String counterpartUserId;
  @override
  final String counterpartName;
  @override
  final bool canReview;

  @override
  String toString() {
    return 'BookingDetail(id: $id, proposalId: $proposalId, scheduledStart: $scheduledStart, scheduledEnd: $scheduledEnd, status: $status, completedAt: $completedAt, requestTitle: $requestTitle, counterpartUserId: $counterpartUserId, counterpartName: $counterpartName, canReview: $canReview)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$BookingDetailImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.proposalId, proposalId) ||
                other.proposalId == proposalId) &&
            (identical(other.scheduledStart, scheduledStart) ||
                other.scheduledStart == scheduledStart) &&
            (identical(other.scheduledEnd, scheduledEnd) ||
                other.scheduledEnd == scheduledEnd) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.completedAt, completedAt) ||
                other.completedAt == completedAt) &&
            (identical(other.requestTitle, requestTitle) ||
                other.requestTitle == requestTitle) &&
            (identical(other.counterpartUserId, counterpartUserId) ||
                other.counterpartUserId == counterpartUserId) &&
            (identical(other.counterpartName, counterpartName) ||
                other.counterpartName == counterpartName) &&
            (identical(other.canReview, canReview) ||
                other.canReview == canReview));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    proposalId,
    scheduledStart,
    scheduledEnd,
    status,
    completedAt,
    requestTitle,
    counterpartUserId,
    counterpartName,
    canReview,
  );

  /// Create a copy of BookingDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$BookingDetailImplCopyWith<_$BookingDetailImpl> get copyWith =>
      __$$BookingDetailImplCopyWithImpl<_$BookingDetailImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$BookingDetailImplToJson(this);
  }
}

abstract class _BookingDetail implements BookingDetail {
  const factory _BookingDetail({
    required final String id,
    required final String proposalId,
    final DateTime? scheduledStart,
    final DateTime? scheduledEnd,
    @JsonKey(unknownEnumValue: BookingStatus.unknown)
    required final BookingStatus status,
    final DateTime? completedAt,
    required final String requestTitle,
    required final String counterpartUserId,
    required final String counterpartName,
    required final bool canReview,
  }) = _$BookingDetailImpl;

  factory _BookingDetail.fromJson(Map<String, dynamic> json) =
      _$BookingDetailImpl.fromJson;

  @override
  String get id;
  @override
  String get proposalId;
  @override
  DateTime? get scheduledStart;
  @override
  DateTime? get scheduledEnd;
  @override
  @JsonKey(unknownEnumValue: BookingStatus.unknown)
  BookingStatus get status;
  @override
  DateTime? get completedAt;
  @override
  String get requestTitle;
  @override
  String get counterpartUserId;
  @override
  String get counterpartName;
  @override
  bool get canReview;

  /// Create a copy of BookingDetail
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$BookingDetailImplCopyWith<_$BookingDetailImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
