// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_plan.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

SubscriptionPlan _$SubscriptionPlanFromJson(Map<String, dynamic> json) {
  return _SubscriptionPlan.fromJson(json);
}

/// @nodoc
mixin _$SubscriptionPlan {
  String get id => throw _privateConstructorUsedError;
  String get code => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  Money get price => throw _privateConstructorUsedError;
  @JsonKey(unknownEnumValue: PlanInterval.unknown)
  PlanInterval get interval => throw _privateConstructorUsedError;
  int? get maxCategories => throw _privateConstructorUsedError;
  int? get maxAreas => throw _privateConstructorUsedError;
  int get rankingBoost => throw _privateConstructorUsedError;
  bool? get hasBadge => throw _privateConstructorUsedError;
  bool get active => throw _privateConstructorUsedError;

  /// Serializes this SubscriptionPlan to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SubscriptionPlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SubscriptionPlanCopyWith<SubscriptionPlan> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SubscriptionPlanCopyWith<$Res> {
  factory $SubscriptionPlanCopyWith(
    SubscriptionPlan value,
    $Res Function(SubscriptionPlan) then,
  ) = _$SubscriptionPlanCopyWithImpl<$Res, SubscriptionPlan>;
  @useResult
  $Res call({
    String id,
    String code,
    String name,
    Money price,
    @JsonKey(unknownEnumValue: PlanInterval.unknown) PlanInterval interval,
    int? maxCategories,
    int? maxAreas,
    int rankingBoost,
    bool? hasBadge,
    bool active,
  });

  $MoneyCopyWith<$Res> get price;
}

/// @nodoc
class _$SubscriptionPlanCopyWithImpl<$Res, $Val extends SubscriptionPlan>
    implements $SubscriptionPlanCopyWith<$Res> {
  _$SubscriptionPlanCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SubscriptionPlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? code = null,
    Object? name = null,
    Object? price = null,
    Object? interval = null,
    Object? maxCategories = freezed,
    Object? maxAreas = freezed,
    Object? rankingBoost = null,
    Object? hasBadge = freezed,
    Object? active = null,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            code:
                null == code
                    ? _value.code
                    : code // ignore: cast_nullable_to_non_nullable
                        as String,
            name:
                null == name
                    ? _value.name
                    : name // ignore: cast_nullable_to_non_nullable
                        as String,
            price:
                null == price
                    ? _value.price
                    : price // ignore: cast_nullable_to_non_nullable
                        as Money,
            interval:
                null == interval
                    ? _value.interval
                    : interval // ignore: cast_nullable_to_non_nullable
                        as PlanInterval,
            maxCategories:
                freezed == maxCategories
                    ? _value.maxCategories
                    : maxCategories // ignore: cast_nullable_to_non_nullable
                        as int?,
            maxAreas:
                freezed == maxAreas
                    ? _value.maxAreas
                    : maxAreas // ignore: cast_nullable_to_non_nullable
                        as int?,
            rankingBoost:
                null == rankingBoost
                    ? _value.rankingBoost
                    : rankingBoost // ignore: cast_nullable_to_non_nullable
                        as int,
            hasBadge:
                freezed == hasBadge
                    ? _value.hasBadge
                    : hasBadge // ignore: cast_nullable_to_non_nullable
                        as bool?,
            active:
                null == active
                    ? _value.active
                    : active // ignore: cast_nullable_to_non_nullable
                        as bool,
          )
          as $Val,
    );
  }

  /// Create a copy of SubscriptionPlan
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
abstract class _$$SubscriptionPlanImplCopyWith<$Res>
    implements $SubscriptionPlanCopyWith<$Res> {
  factory _$$SubscriptionPlanImplCopyWith(
    _$SubscriptionPlanImpl value,
    $Res Function(_$SubscriptionPlanImpl) then,
  ) = __$$SubscriptionPlanImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String code,
    String name,
    Money price,
    @JsonKey(unknownEnumValue: PlanInterval.unknown) PlanInterval interval,
    int? maxCategories,
    int? maxAreas,
    int rankingBoost,
    bool? hasBadge,
    bool active,
  });

  @override
  $MoneyCopyWith<$Res> get price;
}

/// @nodoc
class __$$SubscriptionPlanImplCopyWithImpl<$Res>
    extends _$SubscriptionPlanCopyWithImpl<$Res, _$SubscriptionPlanImpl>
    implements _$$SubscriptionPlanImplCopyWith<$Res> {
  __$$SubscriptionPlanImplCopyWithImpl(
    _$SubscriptionPlanImpl _value,
    $Res Function(_$SubscriptionPlanImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SubscriptionPlan
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? code = null,
    Object? name = null,
    Object? price = null,
    Object? interval = null,
    Object? maxCategories = freezed,
    Object? maxAreas = freezed,
    Object? rankingBoost = null,
    Object? hasBadge = freezed,
    Object? active = null,
  }) {
    return _then(
      _$SubscriptionPlanImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        code:
            null == code
                ? _value.code
                : code // ignore: cast_nullable_to_non_nullable
                    as String,
        name:
            null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                    as String,
        price:
            null == price
                ? _value.price
                : price // ignore: cast_nullable_to_non_nullable
                    as Money,
        interval:
            null == interval
                ? _value.interval
                : interval // ignore: cast_nullable_to_non_nullable
                    as PlanInterval,
        maxCategories:
            freezed == maxCategories
                ? _value.maxCategories
                : maxCategories // ignore: cast_nullable_to_non_nullable
                    as int?,
        maxAreas:
            freezed == maxAreas
                ? _value.maxAreas
                : maxAreas // ignore: cast_nullable_to_non_nullable
                    as int?,
        rankingBoost:
            null == rankingBoost
                ? _value.rankingBoost
                : rankingBoost // ignore: cast_nullable_to_non_nullable
                    as int,
        hasBadge:
            freezed == hasBadge
                ? _value.hasBadge
                : hasBadge // ignore: cast_nullable_to_non_nullable
                    as bool?,
        active:
            null == active
                ? _value.active
                : active // ignore: cast_nullable_to_non_nullable
                    as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SubscriptionPlanImpl implements _SubscriptionPlan {
  const _$SubscriptionPlanImpl({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    @JsonKey(unknownEnumValue: PlanInterval.unknown) required this.interval,
    this.maxCategories,
    this.maxAreas,
    this.rankingBoost = 0,
    this.hasBadge,
    required this.active,
  });

  factory _$SubscriptionPlanImpl.fromJson(Map<String, dynamic> json) =>
      _$$SubscriptionPlanImplFromJson(json);

  @override
  final String id;
  @override
  final String code;
  @override
  final String name;
  @override
  final Money price;
  @override
  @JsonKey(unknownEnumValue: PlanInterval.unknown)
  final PlanInterval interval;
  @override
  final int? maxCategories;
  @override
  final int? maxAreas;
  @override
  @JsonKey()
  final int rankingBoost;
  @override
  final bool? hasBadge;
  @override
  final bool active;

  @override
  String toString() {
    return 'SubscriptionPlan(id: $id, code: $code, name: $name, price: $price, interval: $interval, maxCategories: $maxCategories, maxAreas: $maxAreas, rankingBoost: $rankingBoost, hasBadge: $hasBadge, active: $active)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SubscriptionPlanImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.code, code) || other.code == code) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.interval, interval) ||
                other.interval == interval) &&
            (identical(other.maxCategories, maxCategories) ||
                other.maxCategories == maxCategories) &&
            (identical(other.maxAreas, maxAreas) ||
                other.maxAreas == maxAreas) &&
            (identical(other.rankingBoost, rankingBoost) ||
                other.rankingBoost == rankingBoost) &&
            (identical(other.hasBadge, hasBadge) ||
                other.hasBadge == hasBadge) &&
            (identical(other.active, active) || other.active == active));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    code,
    name,
    price,
    interval,
    maxCategories,
    maxAreas,
    rankingBoost,
    hasBadge,
    active,
  );

  /// Create a copy of SubscriptionPlan
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SubscriptionPlanImplCopyWith<_$SubscriptionPlanImpl> get copyWith =>
      __$$SubscriptionPlanImplCopyWithImpl<_$SubscriptionPlanImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$SubscriptionPlanImplToJson(this);
  }
}

abstract class _SubscriptionPlan implements SubscriptionPlan {
  const factory _SubscriptionPlan({
    required final String id,
    required final String code,
    required final String name,
    required final Money price,
    @JsonKey(unknownEnumValue: PlanInterval.unknown)
    required final PlanInterval interval,
    final int? maxCategories,
    final int? maxAreas,
    final int rankingBoost,
    final bool? hasBadge,
    required final bool active,
  }) = _$SubscriptionPlanImpl;

  factory _SubscriptionPlan.fromJson(Map<String, dynamic> json) =
      _$SubscriptionPlanImpl.fromJson;

  @override
  String get id;
  @override
  String get code;
  @override
  String get name;
  @override
  Money get price;
  @override
  @JsonKey(unknownEnumValue: PlanInterval.unknown)
  PlanInterval get interval;
  @override
  int? get maxCategories;
  @override
  int? get maxAreas;
  @override
  int get rankingBoost;
  @override
  bool? get hasBadge;
  @override
  bool get active;

  /// Create a copy of SubscriptionPlan
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SubscriptionPlanImplCopyWith<_$SubscriptionPlanImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
