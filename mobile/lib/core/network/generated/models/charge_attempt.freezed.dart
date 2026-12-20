// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'charge_attempt.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ChargeAttempt _$ChargeAttemptFromJson(Map<String, dynamic> json) {
  return _ChargeAttempt.fromJson(json);
}

/// @nodoc
mixin _$ChargeAttempt {
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  ChargeAttemptStatus get chargeStatus => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet => throw _privateConstructorUsedError;
  String get maskedMsisdn => throw _privateConstructorUsedError;

  /// Serializes this ChargeAttempt to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ChargeAttempt
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ChargeAttemptCopyWith<ChargeAttempt> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ChargeAttemptCopyWith<$Res> {
  factory $ChargeAttemptCopyWith(
    ChargeAttempt value,
    $Res Function(ChargeAttempt) then,
  ) = _$ChargeAttemptCopyWithImpl<$Res, ChargeAttempt>;
  @useResult
  $Res call({
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    ChargeAttemptStatus chargeStatus,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
    String maskedMsisdn,
  });
}

/// @nodoc
class _$ChargeAttemptCopyWithImpl<$Res, $Val extends ChargeAttempt>
    implements $ChargeAttemptCopyWith<$Res> {
  _$ChargeAttemptCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ChargeAttempt
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? chargeStatus = null,
    Object? wallet = null,
    Object? maskedMsisdn = null,
  }) {
    return _then(
      _value.copyWith(
            chargeStatus:
                null == chargeStatus
                    ? _value.chargeStatus
                    : chargeStatus // ignore: cast_nullable_to_non_nullable
                        as ChargeAttemptStatus,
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
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ChargeAttemptImplCopyWith<$Res>
    implements $ChargeAttemptCopyWith<$Res> {
  factory _$$ChargeAttemptImplCopyWith(
    _$ChargeAttemptImpl value,
    $Res Function(_$ChargeAttemptImpl) then,
  ) = __$$ChargeAttemptImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    ChargeAttemptStatus chargeStatus,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
    String maskedMsisdn,
  });
}

/// @nodoc
class __$$ChargeAttemptImplCopyWithImpl<$Res>
    extends _$ChargeAttemptCopyWithImpl<$Res, _$ChargeAttemptImpl>
    implements _$$ChargeAttemptImplCopyWith<$Res> {
  __$$ChargeAttemptImplCopyWithImpl(
    _$ChargeAttemptImpl _value,
    $Res Function(_$ChargeAttemptImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ChargeAttempt
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? chargeStatus = null,
    Object? wallet = null,
    Object? maskedMsisdn = null,
  }) {
    return _then(
      _$ChargeAttemptImpl(
        chargeStatus:
            null == chargeStatus
                ? _value.chargeStatus
                : chargeStatus // ignore: cast_nullable_to_non_nullable
                    as ChargeAttemptStatus,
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
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ChargeAttemptImpl implements _ChargeAttempt {
  const _$ChargeAttemptImpl({
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required this.chargeStatus,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) required this.wallet,
    required this.maskedMsisdn,
  });

  factory _$ChargeAttemptImpl.fromJson(Map<String, dynamic> json) =>
      _$$ChargeAttemptImplFromJson(json);

  @override
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  final ChargeAttemptStatus chargeStatus;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  final PaymentWallet wallet;
  @override
  final String maskedMsisdn;

  @override
  String toString() {
    return 'ChargeAttempt(chargeStatus: $chargeStatus, wallet: $wallet, maskedMsisdn: $maskedMsisdn)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ChargeAttemptImpl &&
            (identical(other.chargeStatus, chargeStatus) ||
                other.chargeStatus == chargeStatus) &&
            (identical(other.wallet, wallet) || other.wallet == wallet) &&
            (identical(other.maskedMsisdn, maskedMsisdn) ||
                other.maskedMsisdn == maskedMsisdn));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, chargeStatus, wallet, maskedMsisdn);

  /// Create a copy of ChargeAttempt
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ChargeAttemptImplCopyWith<_$ChargeAttemptImpl> get copyWith =>
      __$$ChargeAttemptImplCopyWithImpl<_$ChargeAttemptImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ChargeAttemptImplToJson(this);
  }
}

abstract class _ChargeAttempt implements ChargeAttempt {
  const factory _ChargeAttempt({
    @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
    required final ChargeAttemptStatus chargeStatus,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required final PaymentWallet wallet,
    required final String maskedMsisdn,
  }) = _$ChargeAttemptImpl;

  factory _ChargeAttempt.fromJson(Map<String, dynamic> json) =
      _$ChargeAttemptImpl.fromJson;

  @override
  @JsonKey(unknownEnumValue: ChargeAttemptStatus.unknown)
  ChargeAttemptStatus get chargeStatus;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet;
  @override
  String get maskedMsisdn;

  /// Create a copy of ChargeAttempt
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ChargeAttemptImplCopyWith<_$ChargeAttemptImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
