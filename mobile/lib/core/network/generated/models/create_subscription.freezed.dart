// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_subscription.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CreateSubscription _$CreateSubscriptionFromJson(Map<String, dynamic> json) {
  return _CreateSubscription.fromJson(json);
}

/// @nodoc
mixin _$CreateSubscription {
  String get payerMsisdn => throw _privateConstructorUsedError;
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  PaymentWallet get wallet => throw _privateConstructorUsedError;
  String get planId => throw _privateConstructorUsedError;

  /// Serializes this CreateSubscription to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CreateSubscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CreateSubscriptionCopyWith<CreateSubscription> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CreateSubscriptionCopyWith<$Res> {
  factory $CreateSubscriptionCopyWith(
    CreateSubscription value,
    $Res Function(CreateSubscription) then,
  ) = _$CreateSubscriptionCopyWithImpl<$Res, CreateSubscription>;
  @useResult
  $Res call({
    String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    PaymentWallet wallet,
    String planId,
  });
}

/// @nodoc
class _$CreateSubscriptionCopyWithImpl<$Res, $Val extends CreateSubscription>
    implements $CreateSubscriptionCopyWith<$Res> {
  _$CreateSubscriptionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CreateSubscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? payerMsisdn = null,
    Object? wallet = null,
    Object? planId = null,
  }) {
    return _then(
      _value.copyWith(
            payerMsisdn:
                null == payerMsisdn
                    ? _value.payerMsisdn
                    : payerMsisdn // ignore: cast_nullable_to_non_nullable
                        as String,
            wallet:
                null == wallet
                    ? _value.wallet
                    : wallet // ignore: cast_nullable_to_non_nullable
                        as PaymentWallet,
            planId:
                null == planId
                    ? _value.planId
                    : planId // ignore: cast_nullable_to_non_nullable
                        as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CreateSubscriptionImplCopyWith<$Res>
    implements $CreateSubscriptionCopyWith<$Res> {
  factory _$$CreateSubscriptionImplCopyWith(
    _$CreateSubscriptionImpl value,
    $Res Function(_$CreateSubscriptionImpl) then,
  ) = __$$CreateSubscriptionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    PaymentWallet wallet,
    String planId,
  });
}

/// @nodoc
class __$$CreateSubscriptionImplCopyWithImpl<$Res>
    extends _$CreateSubscriptionCopyWithImpl<$Res, _$CreateSubscriptionImpl>
    implements _$$CreateSubscriptionImplCopyWith<$Res> {
  __$$CreateSubscriptionImplCopyWithImpl(
    _$CreateSubscriptionImpl _value,
    $Res Function(_$CreateSubscriptionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CreateSubscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? payerMsisdn = null,
    Object? wallet = null,
    Object? planId = null,
  }) {
    return _then(
      _$CreateSubscriptionImpl(
        payerMsisdn:
            null == payerMsisdn
                ? _value.payerMsisdn
                : payerMsisdn // ignore: cast_nullable_to_non_nullable
                    as String,
        wallet:
            null == wallet
                ? _value.wallet
                : wallet // ignore: cast_nullable_to_non_nullable
                    as PaymentWallet,
        planId:
            null == planId
                ? _value.planId
                : planId // ignore: cast_nullable_to_non_nullable
                    as String,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$CreateSubscriptionImpl implements _CreateSubscription {
  const _$CreateSubscriptionImpl({
    required this.payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    required this.wallet,
    required this.planId,
  });

  factory _$CreateSubscriptionImpl.fromJson(Map<String, dynamic> json) =>
      _$$CreateSubscriptionImplFromJson(json);

  @override
  final String payerMsisdn;
  @override
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  final PaymentWallet wallet;
  @override
  final String planId;

  @override
  String toString() {
    return 'CreateSubscription(payerMsisdn: $payerMsisdn, wallet: $wallet, planId: $planId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CreateSubscriptionImpl &&
            (identical(other.payerMsisdn, payerMsisdn) ||
                other.payerMsisdn == payerMsisdn) &&
            (identical(other.wallet, wallet) || other.wallet == wallet) &&
            (identical(other.planId, planId) || other.planId == planId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, payerMsisdn, wallet, planId);

  /// Create a copy of CreateSubscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CreateSubscriptionImplCopyWith<_$CreateSubscriptionImpl> get copyWith =>
      __$$CreateSubscriptionImplCopyWithImpl<_$CreateSubscriptionImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$CreateSubscriptionImplToJson(this);
  }
}

abstract class _CreateSubscription implements CreateSubscription {
  const factory _CreateSubscription({
    required final String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    required final PaymentWallet wallet,
    required final String planId,
  }) = _$CreateSubscriptionImpl;

  factory _CreateSubscription.fromJson(Map<String, dynamic> json) =
      _$CreateSubscriptionImpl.fromJson;

  @override
  String get payerMsisdn;
  @override
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  PaymentWallet get wallet;
  @override
  String get planId;

  /// Create a copy of CreateSubscription
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CreateSubscriptionImplCopyWith<_$CreateSubscriptionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
