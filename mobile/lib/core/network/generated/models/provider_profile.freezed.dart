// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ProviderProfile _$ProviderProfileFromJson(Map<String, dynamic> json) {
  return _ProviderProfile.fromJson(json);
}

/// @nodoc
mixin _$ProviderProfile {
  String get id => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String? get headline => throw _privateConstructorUsedError;
  String? get companyName => throw _privateConstructorUsedError;
  double get ratingAvg => throw _privateConstructorUsedError;
  int get ratingCount => throw _privateConstructorUsedError;
  bool? get verified => throw _privateConstructorUsedError;
  bool? get premiumBadge => throw _privateConstructorUsedError;
  String? get avatarUrl => throw _privateConstructorUsedError;
  String get bio => throw _privateConstructorUsedError;
  List<String> get categoryNames => throw _privateConstructorUsedError;
  List<ProviderZone> get zones => throw _privateConstructorUsedError;
  GeoPoint get location => throw _privateConstructorUsedError;
  RatingDistribution get ratingDistribution =>
      throw _privateConstructorUsedError;
  List<String> get portfolioImageUrls => throw _privateConstructorUsedError;
  DateTime get memberSince => throw _privateConstructorUsedError;

  /// Serializes this ProviderProfile to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ProviderProfileCopyWith<ProviderProfile> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ProviderProfileCopyWith<$Res> {
  factory $ProviderProfileCopyWith(
    ProviderProfile value,
    $Res Function(ProviderProfile) then,
  ) = _$ProviderProfileCopyWithImpl<$Res, ProviderProfile>;
  @useResult
  $Res call({
    String id,
    String displayName,
    String? headline,
    String? companyName,
    double ratingAvg,
    int ratingCount,
    bool? verified,
    bool? premiumBadge,
    String? avatarUrl,
    String bio,
    List<String> categoryNames,
    List<ProviderZone> zones,
    GeoPoint location,
    RatingDistribution ratingDistribution,
    List<String> portfolioImageUrls,
    DateTime memberSince,
  });

  $GeoPointCopyWith<$Res> get location;
  $RatingDistributionCopyWith<$Res> get ratingDistribution;
}

/// @nodoc
class _$ProviderProfileCopyWithImpl<$Res, $Val extends ProviderProfile>
    implements $ProviderProfileCopyWith<$Res> {
  _$ProviderProfileCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? headline = freezed,
    Object? companyName = freezed,
    Object? ratingAvg = null,
    Object? ratingCount = null,
    Object? verified = freezed,
    Object? premiumBadge = freezed,
    Object? avatarUrl = freezed,
    Object? bio = null,
    Object? categoryNames = null,
    Object? zones = null,
    Object? location = null,
    Object? ratingDistribution = null,
    Object? portfolioImageUrls = null,
    Object? memberSince = null,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            displayName:
                null == displayName
                    ? _value.displayName
                    : displayName // ignore: cast_nullable_to_non_nullable
                        as String,
            headline:
                freezed == headline
                    ? _value.headline
                    : headline // ignore: cast_nullable_to_non_nullable
                        as String?,
            companyName:
                freezed == companyName
                    ? _value.companyName
                    : companyName // ignore: cast_nullable_to_non_nullable
                        as String?,
            ratingAvg:
                null == ratingAvg
                    ? _value.ratingAvg
                    : ratingAvg // ignore: cast_nullable_to_non_nullable
                        as double,
            ratingCount:
                null == ratingCount
                    ? _value.ratingCount
                    : ratingCount // ignore: cast_nullable_to_non_nullable
                        as int,
            verified:
                freezed == verified
                    ? _value.verified
                    : verified // ignore: cast_nullable_to_non_nullable
                        as bool?,
            premiumBadge:
                freezed == premiumBadge
                    ? _value.premiumBadge
                    : premiumBadge // ignore: cast_nullable_to_non_nullable
                        as bool?,
            avatarUrl:
                freezed == avatarUrl
                    ? _value.avatarUrl
                    : avatarUrl // ignore: cast_nullable_to_non_nullable
                        as String?,
            bio:
                null == bio
                    ? _value.bio
                    : bio // ignore: cast_nullable_to_non_nullable
                        as String,
            categoryNames:
                null == categoryNames
                    ? _value.categoryNames
                    : categoryNames // ignore: cast_nullable_to_non_nullable
                        as List<String>,
            zones:
                null == zones
                    ? _value.zones
                    : zones // ignore: cast_nullable_to_non_nullable
                        as List<ProviderZone>,
            location:
                null == location
                    ? _value.location
                    : location // ignore: cast_nullable_to_non_nullable
                        as GeoPoint,
            ratingDistribution:
                null == ratingDistribution
                    ? _value.ratingDistribution
                    : ratingDistribution // ignore: cast_nullable_to_non_nullable
                        as RatingDistribution,
            portfolioImageUrls:
                null == portfolioImageUrls
                    ? _value.portfolioImageUrls
                    : portfolioImageUrls // ignore: cast_nullable_to_non_nullable
                        as List<String>,
            memberSince:
                null == memberSince
                    ? _value.memberSince
                    : memberSince // ignore: cast_nullable_to_non_nullable
                        as DateTime,
          )
          as $Val,
    );
  }

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $GeoPointCopyWith<$Res> get location {
    return $GeoPointCopyWith<$Res>(_value.location, (value) {
      return _then(_value.copyWith(location: value) as $Val);
    });
  }

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RatingDistributionCopyWith<$Res> get ratingDistribution {
    return $RatingDistributionCopyWith<$Res>(_value.ratingDistribution, (
      value,
    ) {
      return _then(_value.copyWith(ratingDistribution: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ProviderProfileImplCopyWith<$Res>
    implements $ProviderProfileCopyWith<$Res> {
  factory _$$ProviderProfileImplCopyWith(
    _$ProviderProfileImpl value,
    $Res Function(_$ProviderProfileImpl) then,
  ) = __$$ProviderProfileImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String displayName,
    String? headline,
    String? companyName,
    double ratingAvg,
    int ratingCount,
    bool? verified,
    bool? premiumBadge,
    String? avatarUrl,
    String bio,
    List<String> categoryNames,
    List<ProviderZone> zones,
    GeoPoint location,
    RatingDistribution ratingDistribution,
    List<String> portfolioImageUrls,
    DateTime memberSince,
  });

  @override
  $GeoPointCopyWith<$Res> get location;
  @override
  $RatingDistributionCopyWith<$Res> get ratingDistribution;
}

/// @nodoc
class __$$ProviderProfileImplCopyWithImpl<$Res>
    extends _$ProviderProfileCopyWithImpl<$Res, _$ProviderProfileImpl>
    implements _$$ProviderProfileImplCopyWith<$Res> {
  __$$ProviderProfileImplCopyWithImpl(
    _$ProviderProfileImpl _value,
    $Res Function(_$ProviderProfileImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? headline = freezed,
    Object? companyName = freezed,
    Object? ratingAvg = null,
    Object? ratingCount = null,
    Object? verified = freezed,
    Object? premiumBadge = freezed,
    Object? avatarUrl = freezed,
    Object? bio = null,
    Object? categoryNames = null,
    Object? zones = null,
    Object? location = null,
    Object? ratingDistribution = null,
    Object? portfolioImageUrls = null,
    Object? memberSince = null,
  }) {
    return _then(
      _$ProviderProfileImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        displayName:
            null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                    as String,
        headline:
            freezed == headline
                ? _value.headline
                : headline // ignore: cast_nullable_to_non_nullable
                    as String?,
        companyName:
            freezed == companyName
                ? _value.companyName
                : companyName // ignore: cast_nullable_to_non_nullable
                    as String?,
        ratingAvg:
            null == ratingAvg
                ? _value.ratingAvg
                : ratingAvg // ignore: cast_nullable_to_non_nullable
                    as double,
        ratingCount:
            null == ratingCount
                ? _value.ratingCount
                : ratingCount // ignore: cast_nullable_to_non_nullable
                    as int,
        verified:
            freezed == verified
                ? _value.verified
                : verified // ignore: cast_nullable_to_non_nullable
                    as bool?,
        premiumBadge:
            freezed == premiumBadge
                ? _value.premiumBadge
                : premiumBadge // ignore: cast_nullable_to_non_nullable
                    as bool?,
        avatarUrl:
            freezed == avatarUrl
                ? _value.avatarUrl
                : avatarUrl // ignore: cast_nullable_to_non_nullable
                    as String?,
        bio:
            null == bio
                ? _value.bio
                : bio // ignore: cast_nullable_to_non_nullable
                    as String,
        categoryNames:
            null == categoryNames
                ? _value._categoryNames
                : categoryNames // ignore: cast_nullable_to_non_nullable
                    as List<String>,
        zones:
            null == zones
                ? _value._zones
                : zones // ignore: cast_nullable_to_non_nullable
                    as List<ProviderZone>,
        location:
            null == location
                ? _value.location
                : location // ignore: cast_nullable_to_non_nullable
                    as GeoPoint,
        ratingDistribution:
            null == ratingDistribution
                ? _value.ratingDistribution
                : ratingDistribution // ignore: cast_nullable_to_non_nullable
                    as RatingDistribution,
        portfolioImageUrls:
            null == portfolioImageUrls
                ? _value._portfolioImageUrls
                : portfolioImageUrls // ignore: cast_nullable_to_non_nullable
                    as List<String>,
        memberSince:
            null == memberSince
                ? _value.memberSince
                : memberSince // ignore: cast_nullable_to_non_nullable
                    as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ProviderProfileImpl implements _ProviderProfile {
  const _$ProviderProfileImpl({
    required this.id,
    required this.displayName,
    this.headline,
    this.companyName,
    required this.ratingAvg,
    required this.ratingCount,
    this.verified,
    this.premiumBadge,
    this.avatarUrl,
    required this.bio,
    required final List<String> categoryNames,
    required final List<ProviderZone> zones,
    required this.location,
    required this.ratingDistribution,
    required final List<String> portfolioImageUrls,
    required this.memberSince,
  }) : _categoryNames = categoryNames,
       _zones = zones,
       _portfolioImageUrls = portfolioImageUrls;

  factory _$ProviderProfileImpl.fromJson(Map<String, dynamic> json) =>
      _$$ProviderProfileImplFromJson(json);

  @override
  final String id;
  @override
  final String displayName;
  @override
  final String? headline;
  @override
  final String? companyName;
  @override
  final double ratingAvg;
  @override
  final int ratingCount;
  @override
  final bool? verified;
  @override
  final bool? premiumBadge;
  @override
  final String? avatarUrl;
  @override
  final String bio;
  final List<String> _categoryNames;
  @override
  List<String> get categoryNames {
    if (_categoryNames is EqualUnmodifiableListView) return _categoryNames;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_categoryNames);
  }

  final List<ProviderZone> _zones;
  @override
  List<ProviderZone> get zones {
    if (_zones is EqualUnmodifiableListView) return _zones;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_zones);
  }

  @override
  final GeoPoint location;
  @override
  final RatingDistribution ratingDistribution;
  final List<String> _portfolioImageUrls;
  @override
  List<String> get portfolioImageUrls {
    if (_portfolioImageUrls is EqualUnmodifiableListView)
      return _portfolioImageUrls;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_portfolioImageUrls);
  }

  @override
  final DateTime memberSince;

  @override
  String toString() {
    return 'ProviderProfile(id: $id, displayName: $displayName, headline: $headline, companyName: $companyName, ratingAvg: $ratingAvg, ratingCount: $ratingCount, verified: $verified, premiumBadge: $premiumBadge, avatarUrl: $avatarUrl, bio: $bio, categoryNames: $categoryNames, zones: $zones, location: $location, ratingDistribution: $ratingDistribution, portfolioImageUrls: $portfolioImageUrls, memberSince: $memberSince)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ProviderProfileImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.headline, headline) ||
                other.headline == headline) &&
            (identical(other.companyName, companyName) ||
                other.companyName == companyName) &&
            (identical(other.ratingAvg, ratingAvg) ||
                other.ratingAvg == ratingAvg) &&
            (identical(other.ratingCount, ratingCount) ||
                other.ratingCount == ratingCount) &&
            (identical(other.verified, verified) ||
                other.verified == verified) &&
            (identical(other.premiumBadge, premiumBadge) ||
                other.premiumBadge == premiumBadge) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            const DeepCollectionEquality().equals(
              other._categoryNames,
              _categoryNames,
            ) &&
            const DeepCollectionEquality().equals(other._zones, _zones) &&
            (identical(other.location, location) ||
                other.location == location) &&
            (identical(other.ratingDistribution, ratingDistribution) ||
                other.ratingDistribution == ratingDistribution) &&
            const DeepCollectionEquality().equals(
              other._portfolioImageUrls,
              _portfolioImageUrls,
            ) &&
            (identical(other.memberSince, memberSince) ||
                other.memberSince == memberSince));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    displayName,
    headline,
    companyName,
    ratingAvg,
    ratingCount,
    verified,
    premiumBadge,
    avatarUrl,
    bio,
    const DeepCollectionEquality().hash(_categoryNames),
    const DeepCollectionEquality().hash(_zones),
    location,
    ratingDistribution,
    const DeepCollectionEquality().hash(_portfolioImageUrls),
    memberSince,
  );

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ProviderProfileImplCopyWith<_$ProviderProfileImpl> get copyWith =>
      __$$ProviderProfileImplCopyWithImpl<_$ProviderProfileImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ProviderProfileImplToJson(this);
  }
}

abstract class _ProviderProfile implements ProviderProfile {
  const factory _ProviderProfile({
    required final String id,
    required final String displayName,
    final String? headline,
    final String? companyName,
    required final double ratingAvg,
    required final int ratingCount,
    final bool? verified,
    final bool? premiumBadge,
    final String? avatarUrl,
    required final String bio,
    required final List<String> categoryNames,
    required final List<ProviderZone> zones,
    required final GeoPoint location,
    required final RatingDistribution ratingDistribution,
    required final List<String> portfolioImageUrls,
    required final DateTime memberSince,
  }) = _$ProviderProfileImpl;

  factory _ProviderProfile.fromJson(Map<String, dynamic> json) =
      _$ProviderProfileImpl.fromJson;

  @override
  String get id;
  @override
  String get displayName;
  @override
  String? get headline;
  @override
  String? get companyName;
  @override
  double get ratingAvg;
  @override
  int get ratingCount;
  @override
  bool? get verified;
  @override
  bool? get premiumBadge;
  @override
  String? get avatarUrl;
  @override
  String get bio;
  @override
  List<String> get categoryNames;
  @override
  List<ProviderZone> get zones;
  @override
  GeoPoint get location;
  @override
  RatingDistribution get ratingDistribution;
  @override
  List<String> get portfolioImageUrls;
  @override
  DateTime get memberSince;

  /// Create a copy of ProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ProviderProfileImplCopyWith<_$ProviderProfileImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
