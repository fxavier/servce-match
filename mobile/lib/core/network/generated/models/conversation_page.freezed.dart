// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'conversation_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ConversationPage _$ConversationPageFromJson(Map<String, dynamic> json) {
  return _ConversationPage.fromJson(json);
}

/// @nodoc
mixin _$ConversationPage {
  List<ConversationSummary> get items => throw _privateConstructorUsedError;
  PageMeta get page => throw _privateConstructorUsedError;

  /// Serializes this ConversationPage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ConversationPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ConversationPageCopyWith<ConversationPage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ConversationPageCopyWith<$Res> {
  factory $ConversationPageCopyWith(
    ConversationPage value,
    $Res Function(ConversationPage) then,
  ) = _$ConversationPageCopyWithImpl<$Res, ConversationPage>;
  @useResult
  $Res call({List<ConversationSummary> items, PageMeta page});

  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class _$ConversationPageCopyWithImpl<$Res, $Val extends ConversationPage>
    implements $ConversationPageCopyWith<$Res> {
  _$ConversationPageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ConversationPage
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
                        as List<ConversationSummary>,
            page:
                null == page
                    ? _value.page
                    : page // ignore: cast_nullable_to_non_nullable
                        as PageMeta,
          )
          as $Val,
    );
  }

  /// Create a copy of ConversationPage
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
abstract class _$$ConversationPageImplCopyWith<$Res>
    implements $ConversationPageCopyWith<$Res> {
  factory _$$ConversationPageImplCopyWith(
    _$ConversationPageImpl value,
    $Res Function(_$ConversationPageImpl) then,
  ) = __$$ConversationPageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<ConversationSummary> items, PageMeta page});

  @override
  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class __$$ConversationPageImplCopyWithImpl<$Res>
    extends _$ConversationPageCopyWithImpl<$Res, _$ConversationPageImpl>
    implements _$$ConversationPageImplCopyWith<$Res> {
  __$$ConversationPageImplCopyWithImpl(
    _$ConversationPageImpl _value,
    $Res Function(_$ConversationPageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ConversationPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _$ConversationPageImpl(
        items:
            null == items
                ? _value._items
                : items // ignore: cast_nullable_to_non_nullable
                    as List<ConversationSummary>,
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
class _$ConversationPageImpl implements _ConversationPage {
  const _$ConversationPageImpl({
    required final List<ConversationSummary> items,
    required this.page,
  }) : _items = items;

  factory _$ConversationPageImpl.fromJson(Map<String, dynamic> json) =>
      _$$ConversationPageImplFromJson(json);

  final List<ConversationSummary> _items;
  @override
  List<ConversationSummary> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final PageMeta page;

  @override
  String toString() {
    return 'ConversationPage(items: $items, page: $page)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ConversationPageImpl &&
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

  /// Create a copy of ConversationPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ConversationPageImplCopyWith<_$ConversationPageImpl> get copyWith =>
      __$$ConversationPageImplCopyWithImpl<_$ConversationPageImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ConversationPageImplToJson(this);
  }
}

abstract class _ConversationPage implements ConversationPage {
  const factory _ConversationPage({
    required final List<ConversationSummary> items,
    required final PageMeta page,
  }) = _$ConversationPageImpl;

  factory _ConversationPage.fromJson(Map<String, dynamic> json) =
      _$ConversationPageImpl.fromJson;

  @override
  List<ConversationSummary> get items;
  @override
  PageMeta get page;

  /// Create a copy of ConversationPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ConversationPageImplCopyWith<_$ConversationPageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
