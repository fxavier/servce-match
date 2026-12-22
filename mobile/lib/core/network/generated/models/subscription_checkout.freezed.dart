// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_checkout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

SubscriptionCheckout _$SubscriptionCheckoutFromJson(Map<String, dynamic> json) {
  return _SubscriptionCheckout.fromJson(json);
}

/// @nodoc
mixin _$SubscriptionCheckout {
  String get subscriptionId => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  SubscriptionStatus get status => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet => throw _privateConstructorUsedError;
  String get maskedMsisdn => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  ChargeAttemptStatus get chargeStatus => throw _privateConstructorUsedError;

  /// Serializes this SubscriptionCheckout to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SubscriptionCheckout
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SubscriptionCheckoutCopyWith<SubscriptionCheckout> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SubscriptionCheckoutCopyWith<$Res> {
  factory $SubscriptionCheckoutCopyWith(
    SubscriptionCheckout value,
    $Res Function(SubscriptionCheckout) then,
  ) = _$SubscriptionCheckoutCopyWithImpl<$Res, SubscriptionCheckout>;
  @useResult
  $Res call({
    String subscriptionId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    SubscriptionStatus status,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
    String maskedMsisdn,
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    ChargeAttemptStatus chargeStatus,
  });
}

/// @nodoc
class _$SubscriptionCheckoutCopyWithImpl<
  $Res,
  $Val extends SubscriptionCheckout
>
    implements $SubscriptionCheckoutCopyWith<$Res> {
  _$SubscriptionCheckoutCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SubscriptionCheckout
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subscriptionId = null,
    Object? status = null,
    Object? wallet = null,
    Object? maskedMsisdn = null,
    Object? chargeStatus = null,
  }) {
    return _then(
      _value.copyWith(
            subscriptionId:
                null == subscriptionId
                    ? _value.subscriptionId
                    : subscriptionId // ignore: cast_nullable_to_non_nullable
                        as String,
            status:
                null == status
                    ? _value.status
                    : status // ignore: cast_nullable_to_non_nullable
                        as SubscriptionStatus,
            wallet:
                null == wallet
                    ? _value.wallet
                    : wallet // ignore: cast_nullable_to_non_nullable
                        as PaymentWallet,
            maskedMsisdn:
                null == maskedMsisdn
                    ? _value.maskedMsisdn
                    : maskedMsisdn // ignore: cast_nullable_to_non_nullable
                        as String,
            chargeStatus:
                null == chargeStatus
                    ? _value.chargeStatus
                    : chargeStatus // ignore: cast_nullable_to_non_nullable
                        as ChargeAttemptStatus,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SubscriptionCheckoutImplCopyWith<$Res>
    implements $SubscriptionCheckoutCopyWith<$Res> {
  factory _$$SubscriptionCheckoutImplCopyWith(
    _$SubscriptionCheckoutImpl value,
    $Res Function(_$SubscriptionCheckoutImpl) then,
  ) = __$$SubscriptionCheckoutImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String subscriptionId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    SubscriptionStatus status,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
    String maskedMsisdn,
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    ChargeAttemptStatus chargeStatus,
  });
}

/// @nodoc
class __$$SubscriptionCheckoutImplCopyWithImpl<$Res>
    extends _$SubscriptionCheckoutCopyWithImpl<$Res, _$SubscriptionCheckoutImpl>
    implements _$$SubscriptionCheckoutImplCopyWith<$Res> {
  __$$SubscriptionCheckoutImplCopyWithImpl(
    _$SubscriptionCheckoutImpl _value,
    $Res Function(_$SubscriptionCheckoutImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SubscriptionCheckout
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? subscriptionId = null,
    Object? status = null,
    Object? wallet = null,
    Object? maskedMsisdn = null,
    Object? chargeStatus = null,
  }) {
    return _then(
      _$SubscriptionCheckoutImpl(
        subscriptionId:
            null == subscriptionId
                ? _value.subscriptionId
                : subscriptionId // ignore: cast_nullable_to_non_nullable
                    as String,
        status:
            null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                    as SubscriptionStatus,
        wallet:
            null == wallet
                ? _value.wallet
                : wallet // ignore: cast_nullable_to_non_nullable
                    as PaymentWallet,
        maskedMsisdn:
            null == maskedMsisdn
                ? _value.maskedMsisdn
                : maskedMsisdn // ignore: cast_nullable_to_non_nullable
                    as String,
        chargeStatus:
            null == chargeStatus
                ? _value.chargeStatus
                : chargeStatus // ignore: cast_nullable_to_non_nullable
                    as ChargeAttemptStatus,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SubscriptionCheckoutImpl implements _SubscriptionCheckout {
  const _$SubscriptionCheckoutImpl({
    required this.subscriptionId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown) required this.status,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) required this.wallet,
    required this.maskedMsisdn,
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required this.chargeStatus,
  });

  factory _$SubscriptionCheckoutImpl.fromJson(Map<String, dynamic> json) =>
      _$$SubscriptionCheckoutImplFromJson(json);

  @override
  final String subscriptionId;
  @override
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  final SubscriptionStatus status;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  final PaymentWallet wallet;
  @override
  final String maskedMsisdn;
  @override
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  final ChargeAttemptStatus chargeStatus;

  @override
  String toString() {
    return 'SubscriptionCheckout(subscriptionId: $subscriptionId, status: $status, wallet: $wallet, maskedMsisdn: $maskedMsisdn, chargeStatus: $chargeStatus)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SubscriptionCheckoutImpl &&
            (identical(other.subscriptionId, subscriptionId) ||
                other.subscriptionId == subscriptionId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.wallet, wallet) || other.wallet == wallet) &&
            (identical(other.maskedMsisdn, maskedMsisdn) ||
                other.maskedMsisdn == maskedMsisdn) &&
            (identical(other.chargeStatus, chargeStatus) ||
                other.chargeStatus == chargeStatus));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    subscriptionId,
    status,
    wallet,
    maskedMsisdn,
    chargeStatus,
  );

  /// Create a copy of SubscriptionCheckout
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SubscriptionCheckoutImplCopyWith<_$SubscriptionCheckoutImpl>
  get copyWith =>
      __$$SubscriptionCheckoutImplCopyWithImpl<_$SubscriptionCheckoutImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$SubscriptionCheckoutImplToJson(this);
  }
}

abstract class _SubscriptionCheckout implements SubscriptionCheckout {
  const factory _SubscriptionCheckout({
    required final String subscriptionId,
    @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
    required final SubscriptionStatus status,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required final PaymentWallet wallet,
    required final String maskedMsisdn,
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required final ChargeAttemptStatus chargeStatus,
  }) = _$SubscriptionCheckoutImpl;

  factory _SubscriptionCheckout.fromJson(Map<String, dynamic> json) =
      _$SubscriptionCheckoutImpl.fromJson;

  @override
  String get subscriptionId;
  @override
  @JsonKey(unknownEnumValue: SubscriptionStatus.unknown)
  SubscriptionStatus get status;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet;
  @override
  String get maskedMsisdn;
  @override
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  ChargeAttemptStatus get chargeStatus;

  /// Create a copy of SubscriptionCheckout
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SubscriptionCheckoutImplCopyWith<_$SubscriptionCheckoutImpl>
  get copyWith => throw _privateConstructorUsedError;
}
