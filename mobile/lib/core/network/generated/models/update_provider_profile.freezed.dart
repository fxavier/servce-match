// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'update_provider_profile.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UpdateProviderProfile _$UpdateProviderProfileFromJson(
  Map<String, dynamic> json,
) {
  return _UpdateProviderProfile.fromJson(json);
}

/// @nodoc
mixin _$UpdateProviderProfile {
  String get headline => throw _privateConstructorUsedError;
  String? get bio => throw _privateConstructorUsedError;
  List<String> get categoryIds => throw _privateConstructorUsedError;
  List<String> get regionCodes => throw _privateConstructorUsedError;
  List<String> get portfolioImageIds => throw _privateConstructorUsedError;

  /// Serializes this UpdateProviderProfile to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UpdateProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UpdateProviderProfileCopyWith<UpdateProviderProfile> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UpdateProviderProfileCopyWith<$Res> {
  factory $UpdateProviderProfileCopyWith(
    UpdateProviderProfile value,
    $Res Function(UpdateProviderProfile) then,
  ) = _$UpdateProviderProfileCopyWithImpl<$Res, UpdateProviderProfile>;
  @useResult
  $Res call({
    String headline,
    String? bio,
    List<String> categoryIds,
    List<String> regionCodes,
    List<String> portfolioImageIds,
  });
}

/// @nodoc
class _$UpdateProviderProfileCopyWithImpl<
  $Res,
  $Val extends UpdateProviderProfile
>
    implements $UpdateProviderProfileCopyWith<$Res> {
  _$UpdateProviderProfileCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UpdateProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? headline = null,
    Object? bio = freezed,
    Object? categoryIds = null,
    Object? regionCodes = null,
    Object? portfolioImageIds = null,
  }) {
    return _then(
      _value.copyWith(
            headline:
                null == headline
                    ? _value.headline
                    : headline // ignore: cast_nullable_to_non_nullable
                        as String,
            bio:
                freezed == bio
                    ? _value.bio
                    : bio // ignore: cast_nullable_to_non_nullable
                        as String?,
            categoryIds:
                null == categoryIds
                    ? _value.categoryIds
                    : categoryIds // ignore: cast_nullable_to_non_nullable
                        as List<String>,
            regionCodes:
                null == regionCodes
                    ? _value.regionCodes
                    : regionCodes // ignore: cast_nullable_to_non_nullable
                        as List<String>,
            portfolioImageIds:
                null == portfolioImageIds
                    ? _value.portfolioImageIds
                    : portfolioImageIds // ignore: cast_nullable_to_non_nullable
                        as List<String>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$UpdateProviderProfileImplCopyWith<$Res>
    implements $UpdateProviderProfileCopyWith<$Res> {
  factory _$$UpdateProviderProfileImplCopyWith(
    _$UpdateProviderProfileImpl value,
    $Res Function(_$UpdateProviderProfileImpl) then,
  ) = __$$UpdateProviderProfileImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String headline,
    String? bio,
    List<String> categoryIds,
    List<String> regionCodes,
    List<String> portfolioImageIds,
  });
}

/// @nodoc
class __$$UpdateProviderProfileImplCopyWithImpl<$Res>
    extends
        _$UpdateProviderProfileCopyWithImpl<$Res, _$UpdateProviderProfileImpl>
    implements _$$UpdateProviderProfileImplCopyWith<$Res> {
  __$$UpdateProviderProfileImplCopyWithImpl(
    _$UpdateProviderProfileImpl _value,
    $Res Function(_$UpdateProviderProfileImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UpdateProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? headline = null,
    Object? bio = freezed,
    Object? categoryIds = null,
    Object? regionCodes = null,
    Object? portfolioImageIds = null,
  }) {
    return _then(
      _$UpdateProviderProfileImpl(
        headline:
            null == headline
                ? _value.headline
                : headline // ignore: cast_nullable_to_non_nullable
                    as String,
        bio:
            freezed == bio
                ? _value.bio
                : bio // ignore: cast_nullable_to_non_nullable
                    as String?,
        categoryIds:
            null == categoryIds
                ? _value._categoryIds
                : categoryIds // ignore: cast_nullable_to_non_nullable
                    as List<String>,
        regionCodes:
            null == regionCodes
                ? _value._regionCodes
                : regionCodes // ignore: cast_nullable_to_non_nullable
                    as List<String>,
        portfolioImageIds:
            null == portfolioImageIds
                ? _value._portfolioImageIds
                : portfolioImageIds // ignore: cast_nullable_to_non_nullable
                    as List<String>,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$UpdateProviderProfileImpl implements _UpdateProviderProfile {
  const _$UpdateProviderProfileImpl({
    required this.headline,
    this.bio,
    required final List<String> categoryIds,
    required final List<String> regionCodes,
    required final List<String> portfolioImageIds,
  }) : _categoryIds = categoryIds,
       _regionCodes = regionCodes,
       _portfolioImageIds = portfolioImageIds;

  factory _$UpdateProviderProfileImpl.fromJson(Map<String, dynamic> json) =>
      _$$UpdateProviderProfileImplFromJson(json);

  @override
  final String headline;
  @override
  final String? bio;
  final List<String> _categoryIds;
  @override
  List<String> get categoryIds {
    if (_categoryIds is EqualUnmodifiableListView) return _categoryIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_categoryIds);
  }

  final List<String> _regionCodes;
  @override
  List<String> get regionCodes {
    if (_regionCodes is EqualUnmodifiableListView) return _regionCodes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_regionCodes);
  }

  final List<String> _portfolioImageIds;
  @override
  List<String> get portfolioImageIds {
    if (_portfolioImageIds is EqualUnmodifiableListView)
      return _portfolioImageIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_portfolioImageIds);
  }

  @override
  String toString() {
    return 'UpdateProviderProfile(headline: $headline, bio: $bio, categoryIds: $categoryIds, regionCodes: $regionCodes, portfolioImageIds: $portfolioImageIds)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UpdateProviderProfileImpl &&
            (identical(other.headline, headline) ||
                other.headline == headline) &&
            (identical(other.bio, bio) || other.bio == bio) &&
            const DeepCollectionEquality().equals(
              other._categoryIds,
              _categoryIds,
            ) &&
            const DeepCollectionEquality().equals(
              other._regionCodes,
              _regionCodes,
            ) &&
            const DeepCollectionEquality().equals(
              other._portfolioImageIds,
              _portfolioImageIds,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    headline,
    bio,
    const DeepCollectionEquality().hash(_categoryIds),
    const DeepCollectionEquality().hash(_regionCodes),
    const DeepCollectionEquality().hash(_portfolioImageIds),
  );

  /// Create a copy of UpdateProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UpdateProviderProfileImplCopyWith<_$UpdateProviderProfileImpl>
  get copyWith =>
      __$$UpdateProviderProfileImplCopyWithImpl<_$UpdateProviderProfileImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$UpdateProviderProfileImplToJson(this);
  }
}

abstract class _UpdateProviderProfile implements UpdateProviderProfile {
  const factory _UpdateProviderProfile({
    required final String headline,
    final String? bio,
    required final List<String> categoryIds,
    required final List<String> regionCodes,
    required final List<String> portfolioImageIds,
  }) = _$UpdateProviderProfileImpl;

  factory _UpdateProviderProfile.fromJson(Map<String, dynamic> json) =
      _$UpdateProviderProfileImpl.fromJson;

  @override
  String get headline;
  @override
  String? get bio;
  @override
  List<String> get categoryIds;
  @override
  List<String> get regionCodes;
  @override
  List<String> get portfolioImageIds;

  /// Create a copy of UpdateProviderProfile
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UpdateProviderProfileImplCopyWith<_$UpdateProviderProfileImpl>
  get copyWith => throw _privateConstructorUsedError;
}
