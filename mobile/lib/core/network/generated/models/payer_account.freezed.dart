// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payer_account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

PayerAccount _$PayerAccountFromJson(Map<String, dynamic> json) {
  return _PayerAccount.fromJson(json);
}

/// @nodoc
mixin _$PayerAccount {
  String get payerMsisdn => throw _privateConstructorUsedError;
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  PaymentWallet get wallet => throw _privateConstructorUsedError;

  /// Serializes this PayerAccount to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of PayerAccount
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $PayerAccountCopyWith<PayerAccount> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $PayerAccountCopyWith<$Res> {
  factory $PayerAccountCopyWith(
    PayerAccount value,
    $Res Function(PayerAccount) then,
  ) = _$PayerAccountCopyWithImpl<$Res, PayerAccount>;
  @useResult
  $Res call({
    String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    PaymentWallet wallet,
  });
}

/// @nodoc
class _$PayerAccountCopyWithImpl<$Res, $Val extends PayerAccount>
    implements $PayerAccountCopyWith<$Res> {
  _$PayerAccountCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of PayerAccount
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? payerMsisdn = null, Object? wallet = null}) {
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
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$PayerAccountImplCopyWith<$Res>
    implements $PayerAccountCopyWith<$Res> {
  factory _$$PayerAccountImplCopyWith(
    _$PayerAccountImpl value,
    $Res Function(_$PayerAccountImpl) then,
  ) = __$$PayerAccountImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    PaymentWallet wallet,
  });
}

/// @nodoc
class __$$PayerAccountImplCopyWithImpl<$Res>
    extends _$PayerAccountCopyWithImpl<$Res, _$PayerAccountImpl>
    implements _$$PayerAccountImplCopyWith<$Res> {
  __$$PayerAccountImplCopyWithImpl(
    _$PayerAccountImpl _value,
    $Res Function(_$PayerAccountImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of PayerAccount
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? payerMsisdn = null, Object? wallet = null}) {
    return _then(
      _$PayerAccountImpl(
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
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$PayerAccountImpl implements _PayerAccount {
  const _$PayerAccountImpl({
    required this.payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    required this.wallet,
  });

  factory _$PayerAccountImpl.fromJson(Map<String, dynamic> json) =>
      _$$PayerAccountImplFromJson(json);

  @override
  final String payerMsisdn;
  @override
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  final PaymentWallet wallet;

  @override
  String toString() {
    return 'PayerAccount(payerMsisdn: $payerMsisdn, wallet: $wallet)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$PayerAccountImpl &&
            (identical(other.payerMsisdn, payerMsisdn) ||
                other.payerMsisdn == payerMsisdn) &&
            (identical(other.wallet, wallet) || other.wallet == wallet));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, payerMsisdn, wallet);

  /// Create a copy of PayerAccount
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$PayerAccountImplCopyWith<_$PayerAccountImpl> get copyWith =>
      __$$PayerAccountImplCopyWithImpl<_$PayerAccountImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$PayerAccountImplToJson(this);
  }
}

abstract class _PayerAccount implements PayerAccount {
  const factory _PayerAccount({
    required final String payerMsisdn,
    @JsonKey(
      unknownEnumValue: PaymentWallet.unknown,
      toJson: PaymentWallet.toWire,
    )
    required final PaymentWallet wallet,
  }) = _$PayerAccountImpl;

  factory _PayerAccount.fromJson(Map<String, dynamic> json) =
      _$PayerAccountImpl.fromJson;

  @override
  String get payerMsisdn;
  @override
  @JsonKey(
    unknownEnumValue: PaymentWallet.unknown,
    toJson: PaymentWallet.toWire,
  )
  PaymentWallet get wallet;

  /// Create a copy of PayerAccount
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$PayerAccountImplCopyWith<_$PayerAccountImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
