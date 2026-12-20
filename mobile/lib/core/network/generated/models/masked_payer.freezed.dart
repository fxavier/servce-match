// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'masked_payer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MaskedPayer _$MaskedPayerFromJson(Map<String, dynamic> json) {
  return _MaskedPayer.fromJson(json);
}

/// @nodoc
mixin _$MaskedPayer {
  String get maskedMsisdn => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet => throw _privateConstructorUsedError;

  /// Serializes this MaskedPayer to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MaskedPayer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MaskedPayerCopyWith<MaskedPayer> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MaskedPayerCopyWith<$Res> {
  factory $MaskedPayerCopyWith(
    MaskedPayer value,
    $Res Function(MaskedPayer) then,
  ) = _$MaskedPayerCopyWithImpl<$Res, MaskedPayer>;
  @useResult
  $Res call({
    String maskedMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
  });
}

/// @nodoc
class _$MaskedPayerCopyWithImpl<$Res, $Val extends MaskedPayer>
    implements $MaskedPayerCopyWith<$Res> {
  _$MaskedPayerCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MaskedPayer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? maskedMsisdn = null, Object? wallet = null}) {
    return _then(
      _value.copyWith(
            maskedMsisdn:
                null == maskedMsisdn
                    ? _value.maskedMsisdn
                    : maskedMsisdn // ignore: cast_nullable_to_non_nullable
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
abstract class _$$MaskedPayerImplCopyWith<$Res>
    implements $MaskedPayerCopyWith<$Res> {
  factory _$$MaskedPayerImplCopyWith(
    _$MaskedPayerImpl value,
    $Res Function(_$MaskedPayerImpl) then,
  ) = __$$MaskedPayerImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String maskedMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) PaymentWallet wallet,
  });
}

/// @nodoc
class __$$MaskedPayerImplCopyWithImpl<$Res>
    extends _$MaskedPayerCopyWithImpl<$Res, _$MaskedPayerImpl>
    implements _$$MaskedPayerImplCopyWith<$Res> {
  __$$MaskedPayerImplCopyWithImpl(
    _$MaskedPayerImpl _value,
    $Res Function(_$MaskedPayerImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MaskedPayer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? maskedMsisdn = null, Object? wallet = null}) {
    return _then(
      _$MaskedPayerImpl(
        maskedMsisdn:
            null == maskedMsisdn
                ? _value.maskedMsisdn
                : maskedMsisdn // ignore: cast_nullable_to_non_nullable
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
@JsonSerializable()
class _$MaskedPayerImpl implements _MaskedPayer {
  const _$MaskedPayerImpl({
    required this.maskedMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown) required this.wallet,
  });

  factory _$MaskedPayerImpl.fromJson(Map<String, dynamic> json) =>
      _$$MaskedPayerImplFromJson(json);

  @override
  final String maskedMsisdn;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  final PaymentWallet wallet;

  @override
  String toString() {
    return 'MaskedPayer(maskedMsisdn: $maskedMsisdn, wallet: $wallet)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MaskedPayerImpl &&
            (identical(other.maskedMsisdn, maskedMsisdn) ||
                other.maskedMsisdn == maskedMsisdn) &&
            (identical(other.wallet, wallet) || other.wallet == wallet));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, maskedMsisdn, wallet);

  /// Create a copy of MaskedPayer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MaskedPayerImplCopyWith<_$MaskedPayerImpl> get copyWith =>
      __$$MaskedPayerImplCopyWithImpl<_$MaskedPayerImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MaskedPayerImplToJson(this);
  }
}

abstract class _MaskedPayer implements MaskedPayer {
  const factory _MaskedPayer({
    required final String maskedMsisdn,
    @JsonKey(unknownEnumValue: PaymentWallet.unknown)
    required final PaymentWallet wallet,
  }) = _$MaskedPayerImpl;

  factory _MaskedPayer.fromJson(Map<String, dynamic> json) =
      _$MaskedPayerImpl.fromJson;

  @override
  String get maskedMsisdn;
  @override
  @JsonKey(unknownEnumValue: PaymentWallet.unknown)
  PaymentWallet get wallet;

  /// Create a copy of MaskedPayer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MaskedPayerImplCopyWith<_$MaskedPayerImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
