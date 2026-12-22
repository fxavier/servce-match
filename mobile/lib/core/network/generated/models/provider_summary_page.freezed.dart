// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'provider_summary_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ProviderSummaryPage _$ProviderSummaryPageFromJson(Map<String, dynamic> json) {
  return _ProviderSummaryPage.fromJson(json);
}

/// @nodoc
mixin _$ProviderSummaryPage {
  List<ProviderSummary> get items => throw _privateConstructorUsedError;
  PageMeta get page => throw _privateConstructorUsedError;

  /// Serializes this ProviderSummaryPage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ProviderSummaryPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ProviderSummaryPageCopyWith<ProviderSummaryPage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ProviderSummaryPageCopyWith<$Res> {
  factory $ProviderSummaryPageCopyWith(
    ProviderSummaryPage value,
    $Res Function(ProviderSummaryPage) then,
  ) = _$ProviderSummaryPageCopyWithImpl<$Res, ProviderSummaryPage>;
  @useResult
  $Res call({List<ProviderSummary> items, PageMeta page});

  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class _$ProviderSummaryPageCopyWithImpl<$Res, $Val extends ProviderSummaryPage>
    implements $ProviderSummaryPageCopyWith<$Res> {
  _$ProviderSummaryPageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ProviderSummaryPage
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
                        as List<ProviderSummary>,
            page:
                null == page
                    ? _value.page
                    : page // ignore: cast_nullable_to_non_nullable
                        as PageMeta,
          )
          as $Val,
    );
  }

  /// Create a copy of ProviderSummaryPage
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
abstract class _$$ProviderSummaryPageImplCopyWith<$Res>
    implements $ProviderSummaryPageCopyWith<$Res> {
  factory _$$ProviderSummaryPageImplCopyWith(
    _$ProviderSummaryPageImpl value,
    $Res Function(_$ProviderSummaryPageImpl) then,
  ) = __$$ProviderSummaryPageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<ProviderSummary> items, PageMeta page});

  @override
  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class __$$ProviderSummaryPageImplCopyWithImpl<$Res>
    extends _$ProviderSummaryPageCopyWithImpl<$Res, _$ProviderSummaryPageImpl>
    implements _$$ProviderSummaryPageImplCopyWith<$Res> {
  __$$ProviderSummaryPageImplCopyWithImpl(
    _$ProviderSummaryPageImpl _value,
    $Res Function(_$ProviderSummaryPageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ProviderSummaryPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _$ProviderSummaryPageImpl(
        items:
            null == items
                ? _value._items
                : items // ignore: cast_nullable_to_non_nullable
                    as List<ProviderSummary>,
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
class _$ProviderSummaryPageImpl implements _ProviderSummaryPage {
  const _$ProviderSummaryPageImpl({
    required final List<ProviderSummary> items,
    required this.page,
  }) : _items = items;

  factory _$ProviderSummaryPageImpl.fromJson(Map<String, dynamic> json) =>
      _$$ProviderSummaryPageImplFromJson(json);

  final List<ProviderSummary> _items;
  @override
  List<ProviderSummary> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final PageMeta page;

  @override
  String toString() {
    return 'ProviderSummaryPage(items: $items, page: $page)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ProviderSummaryPageImpl &&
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

  /// Create a copy of ProviderSummaryPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ProviderSummaryPageImplCopyWith<_$ProviderSummaryPageImpl> get copyWith =>
      __$$ProviderSummaryPageImplCopyWithImpl<_$ProviderSummaryPageImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ProviderSummaryPageImplToJson(this);
  }
}

abstract class _ProviderSummaryPage implements ProviderSummaryPage {
  const factory _ProviderSummaryPage({
    required final List<ProviderSummary> items,
    required final PageMeta page,
  }) = _$ProviderSummaryPageImpl;

  factory _ProviderSummaryPage.fromJson(Map<String, dynamic> json) =
      _$ProviderSummaryPageImpl.fromJson;

  @override
  List<ProviderSummary> get items;
  @override
  PageMeta get page;

  /// Create a copy of ProviderSummaryPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ProviderSummaryPageImplCopyWith<_$ProviderSummaryPageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
