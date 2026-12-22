// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'message_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MessagePage _$MessagePageFromJson(Map<String, dynamic> json) {
  return _MessagePage.fromJson(json);
}

/// @nodoc
mixin _$MessagePage {
  List<Message> get items => throw _privateConstructorUsedError;
  PageMeta get page => throw _privateConstructorUsedError;

  /// Serializes this MessagePage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MessagePage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MessagePageCopyWith<MessagePage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MessagePageCopyWith<$Res> {
  factory $MessagePageCopyWith(
    MessagePage value,
    $Res Function(MessagePage) then,
  ) = _$MessagePageCopyWithImpl<$Res, MessagePage>;
  @useResult
  $Res call({List<Message> items, PageMeta page});

  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class _$MessagePageCopyWithImpl<$Res, $Val extends MessagePage>
    implements $MessagePageCopyWith<$Res> {
  _$MessagePageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MessagePage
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
                        as List<Message>,
            page:
                null == page
                    ? _value.page
                    : page // ignore: cast_nullable_to_non_nullable
                        as PageMeta,
          )
          as $Val,
    );
  }

  /// Create a copy of MessagePage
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
abstract class _$$MessagePageImplCopyWith<$Res>
    implements $MessagePageCopyWith<$Res> {
  factory _$$MessagePageImplCopyWith(
    _$MessagePageImpl value,
    $Res Function(_$MessagePageImpl) then,
  ) = __$$MessagePageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({List<Message> items, PageMeta page});

  @override
  $PageMetaCopyWith<$Res> get page;
}

/// @nodoc
class __$$MessagePageImplCopyWithImpl<$Res>
    extends _$MessagePageCopyWithImpl<$Res, _$MessagePageImpl>
    implements _$$MessagePageImplCopyWith<$Res> {
  __$$MessagePageImplCopyWithImpl(
    _$MessagePageImpl _value,
    $Res Function(_$MessagePageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MessagePage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? items = null, Object? page = null}) {
    return _then(
      _$MessagePageImpl(
        items:
            null == items
                ? _value._items
                : items // ignore: cast_nullable_to_non_nullable
                    as List<Message>,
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
class _$MessagePageImpl implements _MessagePage {
  const _$MessagePageImpl({
    required final List<Message> items,
    required this.page,
  }) : _items = items;

  factory _$MessagePageImpl.fromJson(Map<String, dynamic> json) =>
      _$$MessagePageImplFromJson(json);

  final List<Message> _items;
  @override
  List<Message> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final PageMeta page;

  @override
  String toString() {
    return 'MessagePage(items: $items, page: $page)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MessagePageImpl &&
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

  /// Create a copy of MessagePage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MessagePageImplCopyWith<_$MessagePageImpl> get copyWith =>
      __$$MessagePageImplCopyWithImpl<_$MessagePageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MessagePageImplToJson(this);
  }
}

abstract class _MessagePage implements MessagePage {
  const factory _MessagePage({
    required final List<Message> items,
    required final PageMeta page,
  }) = _$MessagePageImpl;

  factory _MessagePage.fromJson(Map<String, dynamic> json) =
      _$MessagePageImpl.fromJson;

  @override
  List<Message> get items;
  @override
  PageMeta get page;

  /// Create a copy of MessagePage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MessagePageImplCopyWith<_$MessagePageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
