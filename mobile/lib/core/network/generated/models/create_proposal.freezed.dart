// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_proposal.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CreateProposal _$CreateProposalFromJson(Map<String, dynamic> json) {
  return _CreateProposal.fromJson(json);
}

/// @nodoc
mixin _$CreateProposal {
  Money get price => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  int? get leadTimeDays => throw _privateConstructorUsedError;
  @UtcIso8601Converter()
  DateTime? get validUntil => throw _privateConstructorUsedError;

  /// Serializes this CreateProposal to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CreateProposalCopyWith<CreateProposal> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CreateProposalCopyWith<$Res> {
  factory $CreateProposalCopyWith(
    CreateProposal value,
    $Res Function(CreateProposal) then,
  ) = _$CreateProposalCopyWithImpl<$Res, CreateProposal>;
  @useResult
  $Res call({
    Money price,
    String description,
    int? leadTimeDays,
    @UtcIso8601Converter() DateTime? validUntil,
  });

  $MoneyCopyWith<$Res> get price;
}

/// @nodoc
class _$CreateProposalCopyWithImpl<$Res, $Val extends CreateProposal>
    implements $CreateProposalCopyWith<$Res> {
  _$CreateProposalCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? price = null,
    Object? description = null,
    Object? leadTimeDays = freezed,
    Object? validUntil = freezed,
  }) {
    return _then(
      _value.copyWith(
            price:
                null == price
                    ? _value.price
                    : price // ignore: cast_nullable_to_non_nullable
                        as Money,
            description:
                null == description
                    ? _value.description
                    : description // ignore: cast_nullable_to_non_nullable
                        as String,
            leadTimeDays:
                freezed == leadTimeDays
                    ? _value.leadTimeDays
                    : leadTimeDays // ignore: cast_nullable_to_non_nullable
                        as int?,
            validUntil:
                freezed == validUntil
                    ? _value.validUntil
                    : validUntil // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
          )
          as $Val,
    );
  }

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $MoneyCopyWith<$Res> get price {
    return $MoneyCopyWith<$Res>(_value.price, (value) {
      return _then(_value.copyWith(price: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$CreateProposalImplCopyWith<$Res>
    implements $CreateProposalCopyWith<$Res> {
  factory _$$CreateProposalImplCopyWith(
    _$CreateProposalImpl value,
    $Res Function(_$CreateProposalImpl) then,
  ) = __$$CreateProposalImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    Money price,
    String description,
    int? leadTimeDays,
    @UtcIso8601Converter() DateTime? validUntil,
  });

  @override
  $MoneyCopyWith<$Res> get price;
}

/// @nodoc
class __$$CreateProposalImplCopyWithImpl<$Res>
    extends _$CreateProposalCopyWithImpl<$Res, _$CreateProposalImpl>
    implements _$$CreateProposalImplCopyWith<$Res> {
  __$$CreateProposalImplCopyWithImpl(
    _$CreateProposalImpl _value,
    $Res Function(_$CreateProposalImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? price = null,
    Object? description = null,
    Object? leadTimeDays = freezed,
    Object? validUntil = freezed,
  }) {
    return _then(
      _$CreateProposalImpl(
        price:
            null == price
                ? _value.price
                : price // ignore: cast_nullable_to_non_nullable
                    as Money,
        description:
            null == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                    as String,
        leadTimeDays:
            freezed == leadTimeDays
                ? _value.leadTimeDays
                : leadTimeDays // ignore: cast_nullable_to_non_nullable
                    as int?,
        validUntil:
            freezed == validUntil
                ? _value.validUntil
                : validUntil // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$CreateProposalImpl implements _CreateProposal {
  const _$CreateProposalImpl({
    required this.price,
    required this.description,
    this.leadTimeDays,
    @UtcIso8601Converter() this.validUntil,
  });

  factory _$CreateProposalImpl.fromJson(Map<String, dynamic> json) =>
      _$$CreateProposalImplFromJson(json);

  @override
  final Money price;
  @override
  final String description;
  @override
  final int? leadTimeDays;
  @override
  @UtcIso8601Converter()
  final DateTime? validUntil;

  @override
  String toString() {
    return 'CreateProposal(price: $price, description: $description, leadTimeDays: $leadTimeDays, validUntil: $validUntil)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CreateProposalImpl &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.leadTimeDays, leadTimeDays) ||
                other.leadTimeDays == leadTimeDays) &&
            (identical(other.validUntil, validUntil) ||
                other.validUntil == validUntil));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, price, description, leadTimeDays, validUntil);

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CreateProposalImplCopyWith<_$CreateProposalImpl> get copyWith =>
      __$$CreateProposalImplCopyWithImpl<_$CreateProposalImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$CreateProposalImplToJson(this);
  }
}

abstract class _CreateProposal implements CreateProposal {
  const factory _CreateProposal({
    required final Money price,
    required final String description,
    final int? leadTimeDays,
    @UtcIso8601Converter() final DateTime? validUntil,
  }) = _$CreateProposalImpl;

  factory _CreateProposal.fromJson(Map<String, dynamic> json) =
      _$CreateProposalImpl.fromJson;

  @override
  Money get price;
  @override
  String get description;
  @override
  int? get leadTimeDays;
  @override
  @UtcIso8601Converter()
  DateTime? get validUntil;

  /// Create a copy of CreateProposal
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CreateProposalImplCopyWith<_$CreateProposalImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
