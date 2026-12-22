// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'review_with_author_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ReviewWithAuthorPage _$ReviewWithAuthorPageFromJson(Map<String, dynamic> json) {
  return _ReviewWithAuthorPage.fromJson(json);
}

/// @nodoc
mixin _$ReviewWithAuthorPage {
  List<ReviewWithAuthor> get items => throw _privateConstructorUsedError;
  PageMeta get page => throw _privateConstructorUsedError;

  /// Serializes this ReviewWithAuthorPage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ReviewWithAuthorPageCopyWith<ReviewWithAuthorPage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ReviewWithAuthorPageCopyWith<$Res> {
  factory $ReviewWithAuthorPageCopyWith(
    ReviewWithAuthorPage value,
    $Res Function(ReviewWithAuthorPage) then,
  ) = _$ReviewWithAuthorPageCopyWithImpl<$Res, ReviewWithAuthorPage>;
  @useResult
  $Res call({List<ReviewWithAuthor> items, PageMeta page});

  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class _$ReviewWithAuthorPageCopyWithImpl<
  $Res,
  $Val extends ReviewWithAuthorPage
>
    implements $ReviewWithAuthorPageCopyWith<$Res> {
  _$ReviewWithAuthorPageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _value.copyWith(
            items:
                null == items
                    ? _value.items
                    : items // ignore: cast_nullable_to_non_nullable
                        as List<ReviewWithAuthor>,
            page:
                null == page
                    ? _value.page
                    : page // ignore: cast_nullable_to_non_nullable
                        as PageMeta,
          )
          as $Val,
    );
  }

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PageMetaCopyWith<$Res> get page {
    return $PageMetaCopyWith<$Res>(_value.page, (value) {
      return _then(_value.copyWith(page: value) as $Val);
    });
  }
}

/// @nodoc
abstract class _$$ReviewWithAuthorPageImplCopyWith<$Res>
    implements $ReviewWithAuthorPageCopyWith<$Res> {
  factory _$$ReviewWithAuthorPageImplCopyWith(
    _$ReviewWithAuthorPageImpl value,
    $Res Function(_$ReviewWithAuthorPageImpl) then,
  ) = __$$ReviewWithAuthorPageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<ReviewWithAuthor> items, PageMeta page});

  @override
  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class __$$ReviewWithAuthorPageImplCopyWithImpl<$Res>
    extends _$ReviewWithAuthorPageCopyWithImpl<$Res, _$ReviewWithAuthorPageImpl>
    implements _$$ReviewWithAuthorPageImplCopyWith<$Res> {
  __$$ReviewWithAuthorPageImplCopyWithImpl(
    _$ReviewWithAuthorPageImpl _value,
    $Res Function(_$ReviewWithAuthorPageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _$ReviewWithAuthorPageImpl(
        items:
            null == items
                ? _value._items
                : items // ignore: cast_nullable_to_non_nullable
                    as List<ReviewWithAuthor>,
        page:
            null == page
                ? _value.page
                : page // ignore: cast_nullable_to_non_nullable
                    as PageMeta,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ReviewWithAuthorPageImpl implements _ReviewWithAuthorPage {
  const _$ReviewWithAuthorPageImpl({
    required final List<ReviewWithAuthor> items,
    required this.page,
  }) : _items = items;

  factory _$ReviewWithAuthorPageImpl.fromJson(Map<String, dynamic> json) =>
      _$$ReviewWithAuthorPageImplFromJson(json);

  final List<ReviewWithAuthor> _items;
  @override
  List<ReviewWithAuthor> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final PageMeta page;

  @override
  String toString() {
    return 'ReviewWithAuthorPage(items: $items, page: $page)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ReviewWithAuthorPageImpl &&
            const DeepCollectionEquality().equals(other._items, _items) &&
            (identical(other.page, page) || other.page == page));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_items),
    page,
  );

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ReviewWithAuthorPageImplCopyWith<_$ReviewWithAuthorPageImpl>
  get copyWith =>
      __$$ReviewWithAuthorPageImplCopyWithImpl<_$ReviewWithAuthorPageImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ReviewWithAuthorPageImplToJson(this);
  }
}

abstract class _ReviewWithAuthorPage implements ReviewWithAuthorPage {
  const factory _ReviewWithAuthorPage({
    required final List<ReviewWithAuthor> items,
    required final PageMeta page,
  }) = _$ReviewWithAuthorPageImpl;

  factory _ReviewWithAuthorPage.fromJson(Map<String, dynamic> json) =
      _$ReviewWithAuthorPageImpl.fromJson;

  @override
  List<ReviewWithAuthor> get items;
  @override
  PageMeta get page;

  /// Create a copy of ReviewWithAuthorPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ReviewWithAuthorPageImplCopyWith<_$ReviewWithAuthorPageImpl>
  get copyWith => throw _privateConstructorUsedError;
}
