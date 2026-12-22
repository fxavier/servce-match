// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'service_request_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ServiceRequestPage _$ServiceRequestPageFromJson(Map<String, dynamic> json) {
  return _ServiceRequestPage.fromJson(json);
}

/// @nodoc
mixin _$ServiceRequestPage {
  List<ServiceRequest> get items => throw _privateConstructorUsedError;
  PageMeta get page => throw _privateConstructorUsedError;

  /// Serializes this ServiceRequestPage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ServiceRequestPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ServiceRequestPageCopyWith<ServiceRequestPage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ServiceRequestPageCopyWith<$Res> {
  factory $ServiceRequestPageCopyWith(
    ServiceRequestPage value,
    $Res Function(ServiceRequestPage) then,
  ) = _$ServiceRequestPageCopyWithImpl<$Res, ServiceRequestPage>;
  @useResult
  $Res call({List<ServiceRequest> items, PageMeta page});

  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class _$ServiceRequestPageCopyWithImpl<$Res, $Val extends ServiceRequestPage>
    implements $ServiceRequestPageCopyWith<$Res> {
  _$ServiceRequestPageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ServiceRequestPage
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
                        as List<ServiceRequest>,
            page:
                null == page
                    ? _value.page
                    : page // ignore: cast_nullable_to_non_nullable
                        as PageMeta,
          )
          as $Val,
    );
  }

  /// Create a copy of ServiceRequestPage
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
abstract class _$$ServiceRequestPageImplCopyWith<$Res>
    implements $ServiceRequestPageCopyWith<$Res> {
  factory _$$ServiceRequestPageImplCopyWith(
    _$ServiceRequestPageImpl value,
    $Res Function(_$ServiceRequestPageImpl) then,
  ) = __$$ServiceRequestPageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<ServiceRequest> items, PageMeta page});

  @override
  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class __$$ServiceRequestPageImplCopyWithImpl<$Res>
    extends _$ServiceRequestPageCopyWithImpl<$Res, _$ServiceRequestPageImpl>
    implements _$$ServiceRequestPageImplCopyWith<$Res> {
  __$$ServiceRequestPageImplCopyWithImpl(
    _$ServiceRequestPageImpl _value,
    $Res Function(_$ServiceRequestPageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ServiceRequestPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _$ServiceRequestPageImpl(
        items:
            null == items
                ? _value._items
                : items // ignore: cast_nullable_to_non_nullable
                    as List<ServiceRequest>,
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
class _$ServiceRequestPageImpl implements _ServiceRequestPage {
  const _$ServiceRequestPageImpl({
    required final List<ServiceRequest> items,
    required this.page,
  }) : _items = items;

  factory _$ServiceRequestPageImpl.fromJson(Map<String, dynamic> json) =>
      _$$ServiceRequestPageImplFromJson(json);

  final List<ServiceRequest> _items;
  @override
  List<ServiceRequest> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final PageMeta page;

  @override
  String toString() {
    return 'ServiceRequestPage(items: $items, page: $page)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ServiceRequestPageImpl &&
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

  /// Create a copy of ServiceRequestPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ServiceRequestPageImplCopyWith<_$ServiceRequestPageImpl> get copyWith =>
      __$$ServiceRequestPageImplCopyWithImpl<_$ServiceRequestPageImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ServiceRequestPageImplToJson(this);
  }
}

abstract class _ServiceRequestPage implements ServiceRequestPage {
  const factory _ServiceRequestPage({
    required final List<ServiceRequest> items,
    required final PageMeta page,
  }) = _$ServiceRequestPageImpl;

  factory _ServiceRequestPage.fromJson(Map<String, dynamic> json) =
      _$ServiceRequestPageImpl.fromJson;

  @override
  List<ServiceRequest> get items;
  @override
  PageMeta get page;

  /// Create a copy of ServiceRequestPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ServiceRequestPageImplCopyWith<_$ServiceRequestPageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
