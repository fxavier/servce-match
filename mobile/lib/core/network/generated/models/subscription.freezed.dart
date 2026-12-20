// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Subscription _$SubscriptionFromJson(Map<String, dynamic> json) {
  return _Subscription.fromJson(json);
}

/// @nodoc
mixin _$Subscription {
  String get id => throw _privateConstructorUsedError;
  String get providerId => throw _privateConstructorUsedError;
  String get planId => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  SubscriptionStatus get status => throw _privateConstructorUsedError;
  DateTime? get currentPeriodStart => throw _privateConstructorUsedError;
  DateTime? get currentPeriodEnd => throw _privateConstructorUsedError;
  bool? get cancelAtPeriodEnd => throw _privateConstructorUsedError;
  Money? get agreedPrice => throw _privateConstructorUsedError;
  MaskedPayer? get payer => throw _privateConstructorUsedError;
  DateTime? get graceEndsAt => throw _privateConstructorUsedError;

  /// Serializes this Subscription to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SubscriptionCopyWith<Subscription> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SubscriptionCopyWith<$Res> {
  factory $SubscriptionCopyWith(
    Subscription value,
    $Res Function(Subscription) then,
  ) = _$SubscriptionCopyWithImpl<$Res, Subscription>;
  @useResult
  $Res call({
    String id,
    String providerId,
    String planId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    SubscriptionStatus status,
    DateTime? currentPeriodStart,
    DateTime? currentPeriodEnd,
    bool? cancelAtPeriodEnd,
    Money? agreedPrice,
    MaskedPayer? payer,
    DateTime? graceEndsAt,
  });

  $MoneyCopyWith<$Res>? get agreedPrice;
  $MaskedPayerCopyWith<$Res>? get payer;
}

/// @nodoc
class _$SubscriptionCopyWithImpl<$Res, $Val extends Subscription>
    implements $SubscriptionCopyWith<$Res> {
  _$SubscriptionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? providerId = null,
    Object? planId = null,
    Object? status = null,
    Object? currentPeriodStart = freezed,
    Object? currentPeriodEnd = freezed,
    Object? cancelAtPeriodEnd = freezed,
    Object? agreedPrice = freezed,
    Object? payer = freezed,
    Object? graceEndsAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            providerId:
                null == providerId
                    ? _value.providerId
                    : providerId // ignore: cast_nullable_to_non_nullable
                        as String,
            planId:
                null == planId
                    ? _value.planId
                    : planId // ignore: cast_nullable_to_non_nullable
                        as String,
            status:
                null == status
                    ? _value.status
                    : status // ignore: cast_nullable_to_non_nullable
                        as SubscriptionStatus,
            currentPeriodStart:
                freezed == currentPeriodStart
                    ? _value.currentPeriodStart
                    : currentPeriodStart // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            currentPeriodEnd:
                freezed == currentPeriodEnd
                    ? _value.currentPeriodEnd
                    : currentPeriodEnd // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            cancelAtPeriodEnd:
                freezed == cancelAtPeriodEnd
                    ? _value.cancelAtPeriodEnd
                    : cancelAtPeriodEnd // ignore: cast_nullable_to_non_nullable
                        as bool?,
            agreedPrice:
                freezed == agreedPrice
                    ? _value.agreedPrice
                    : agreedPrice // ignore: cast_nullable_to_non_nullable
                        as Money?,
            payer:
                freezed == payer
                    ? _value.payer
                    : payer // ignore: cast_nullable_to_non_nullable
                        as MaskedPayer?,
            graceEndsAt:
                freezed == graceEndsAt
                    ? _value.graceEndsAt
                    : graceEndsAt // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
          )
          as $Val,
    );
  }

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MoneyCopyWith<$Res>? get agreedPrice {
    if (_value.agreedPrice == null) {
      return null;
    }

    return $MoneyCopyWith<$Res>(_value.agreedPrice!, (value) {
      return _then(_value.copyWith(agreedPrice: value) as $Val);
    });
  }

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MaskedPayerCopyWith<$Res>? get payer {
    if (_value.payer == null) {
      return null;
    }

    return $MaskedPayerCopyWith<$Res>(_value.payer!, (value) {
      return _then(_value.copyWith(payer: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$SubscriptionImplCopyWith<$Res>
    implements $SubscriptionCopyWith<$Res> {
  factory _$$SubscriptionImplCopyWith(
    _$SubscriptionImpl value,
    $Res Function(_$SubscriptionImpl) then,
  ) = __$$SubscriptionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String providerId,
    String planId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    SubscriptionStatus status,
    DateTime? currentPeriodStart,
    DateTime? currentPeriodEnd,
    bool? cancelAtPeriodEnd,
    Money? agreedPrice,
    MaskedPayer? payer,
    DateTime? graceEndsAt,
  });

  @override
  $MoneyCopyWith<$Res>? get agreedPrice;
  @override
  $MaskedPayerCopyWith<$Res>? get payer;
}

/// @nodoc
class __$$SubscriptionImplCopyWithImpl<$Res>
    extends _$SubscriptionCopyWithImpl<$Res, _$SubscriptionImpl>
    implements _$$SubscriptionImplCopyWith<$Res> {
  __$$SubscriptionImplCopyWithImpl(
    _$SubscriptionImpl _value,
    $Res Function(_$SubscriptionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? providerId = null,
    Object? planId = null,
    Object? status = null,
    Object? currentPeriodStart = freezed,
    Object? currentPeriodEnd = freezed,
    Object? cancelAtPeriodEnd = freezed,
    Object? agreedPrice = freezed,
    Object? payer = freezed,
    Object? graceEndsAt = freezed,
  }) {
    return _then(
      _$SubscriptionImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        providerId:
            null == providerId
                ? _value.providerId
                : providerId // ignore: cast_nullable_to_non_nullable
                    as String,
        planId:
            null == planId
                ? _value.planId
                : planId // ignore: cast_nullable_to_non_nullable
                    as String,
        status:
            null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                    as SubscriptionStatus,
        currentPeriodStart:
            freezed == currentPeriodStart
                ? _value.currentPeriodStart
                : currentPeriodStart // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        currentPeriodEnd:
            freezed == currentPeriodEnd
                ? _value.currentPeriodEnd
                : currentPeriodEnd // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        cancelAtPeriodEnd:
            freezed == cancelAtPeriodEnd
                ? _value.cancelAtPeriodEnd
                : cancelAtPeriodEnd // ignore: cast_nullable_to_non_nullable
                    as bool?,
        agreedPrice:
            freezed == agreedPrice
                ? _value.agreedPrice
                : agreedPrice // ignore: cast_nullable_to_non_nullable
                    as Money?,
        payer:
            freezed == payer
                ? _value.payer
                : payer // ignore: cast_nullable_to_non_nullable
                    as MaskedPayer?,
        graceEndsAt:
            freezed == graceEndsAt
                ? _value.graceEndsAt
                : graceEndsAt // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SubscriptionImpl implements _Subscription {
  const _$SubscriptionImpl({
    required this.id,
    required this.providerId,
    required this.planId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown) required this.status,
    this.currentPeriodStart,
    this.currentPeriodEnd,
    this.cancelAtPeriodEnd,
    this.agreedPrice,
    this.payer,
    this.graceEndsAt,
  });

  factory _$SubscriptionImpl.fromJson(Map<String, dynamic> json) =>
      _$$SubscriptionImplFromJson(json);

  @override
  final String id;
  @override
  final String providerId;
  @override
  final String planId;
  @override
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  final SubscriptionStatus status;
  @override
  final DateTime? currentPeriodStart;
  @override
  final DateTime? currentPeriodEnd;
  @override
  final bool? cancelAtPeriodEnd;
  @override
  final Money? agreedPrice;
  @override
  final MaskedPayer? payer;
  @override
  final DateTime? graceEndsAt;

  @override
  String toString() {
    return 'Subscription(id: $id, providerId: $providerId, planId: $planId, status: $status, currentPeriodStart: $currentPeriodStart, currentPeriodEnd: $currentPeriodEnd, cancelAtPeriodEnd: $cancelAtPeriodEnd, agreedPrice: $agreedPrice, payer: $payer, graceEndsAt: $graceEndsAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SubscriptionImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.providerId, providerId) ||
                other.providerId == providerId) &&
            (identical(other.planId, planId) || other.planId == planId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.currentPeriodStart, currentPeriodStart) ||
                other.currentPeriodStart == currentPeriodStart) &&
            (identical(other.currentPeriodEnd, currentPeriodEnd) ||
                other.currentPeriodEnd == currentPeriodEnd) &&
            (identical(other.cancelAtPeriodEnd, cancelAtPeriodEnd) ||
                other.cancelAtPeriodEnd == cancelAtPeriodEnd) &&
            (identical(other.agreedPrice, agreedPrice) ||
                other.agreedPrice == agreedPrice) &&
            (identical(other.payer, payer) || other.payer == payer) &&
            (identical(other.graceEndsAt, graceEndsAt) ||
                other.graceEndsAt == graceEndsAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    providerId,
    planId,
    status,
    currentPeriodStart,
    currentPeriodEnd,
    cancelAtPeriodEnd,
    agreedPrice,
    payer,
    graceEndsAt,
  );

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SubscriptionImplCopyWith<_$SubscriptionImpl> get copyWith =>
      __$$SubscriptionImplCopyWithImpl<_$SubscriptionImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SubscriptionImplToJson(this);
  }
}

abstract class _Subscription implements Subscription {
  const factory _Subscription({
    required final String id,
    required final String providerId,
    required final String planId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    required final SubscriptionStatus status,
    final DateTime? currentPeriodStart,
    final DateTime? currentPeriodEnd,
    final bool? cancelAtPeriodEnd,
    final Money? agreedPrice,
    final MaskedPayer? payer,
    final DateTime? graceEndsAt,
  }) = _$SubscriptionImpl;

  factory _Subscription.fromJson(Map<String, dynamic> json) =
      _$SubscriptionImpl.fromJson;

  @override
  String get id;
  @override
  String get providerId;
  @override
  String get planId;
  @override
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  SubscriptionStatus get status;
  @override
  DateTime? get currentPeriodStart;
  @override
  DateTime? get currentPeriodEnd;
  @override
  bool? get cancelAtPeriodEnd;
  @override
  Money? get agreedPrice;
  @override
  MaskedPayer? get payer;
  @override
  DateTime? get graceEndsAt;

  /// Create a copy of Subscription
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SubscriptionImplCopyWith<_$SubscriptionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
