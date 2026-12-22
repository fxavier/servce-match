// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'conversation_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ConversationSummary _$ConversationSummaryFromJson(Map<String, dynamic> json) {
  return _ConversationSummary.fromJson(json);
}

/// @nodoc
mixin _$ConversationSummary {
  String get id => throw _privateConstructorUsedError;
  String get counterpartName => throw _privateConstructorUsedError;
  String get counterpartAvatarSeed => throw _privateConstructorUsedError;
  String? get lastMessagePreview => throw _privateConstructorUsedError;
  DateTime? get lastMessageAt => throw _privateConstructorUsedError;
  int get unreadCount => throw _privateConstructorUsedError;
  String get requestTitle => throw _privateConstructorUsedError;

  /// Serializes this ConversationSummary to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ConversationSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ConversationSummaryCopyWith<ConversationSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ConversationSummaryCopyWith<$Res> {
  factory $ConversationSummaryCopyWith(
    ConversationSummary value,
    $Res Function(ConversationSummary) then,
  ) = _$ConversationSummaryCopyWithImpl<$Res, ConversationSummary>;
  @useResult
  $Res call({
    String id,
    String counterpartName,
    String counterpartAvatarSeed,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int unreadCount,
    String requestTitle,
  });
}

/// @nodoc
class _$ConversationSummaryCopyWithImpl<$Res, $Val extends ConversationSummary>
    implements $ConversationSummaryCopyWith<$Res> {
  _$ConversationSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ConversationSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? counterpartName = null,
    Object? counterpartAvatarSeed = null,
    Object? lastMessagePreview = freezed,
    Object? lastMessageAt = freezed,
    Object? unreadCount = null,
    Object? requestTitle = null,
  }) {
    return _then(
      _value.copyWith(
            id:
                null == id
                    ? _value.id
                    : id // ignore: cast_nullable_to_non_nullable
                        as String,
            counterpartName:
                null == counterpartName
                    ? _value.counterpartName
                    : counterpartName // ignore: cast_nullable_to_non_nullable
                        as String,
            counterpartAvatarSeed:
                null == counterpartAvatarSeed
                    ? _value.counterpartAvatarSeed
                    : counterpartAvatarSeed // ignore: cast_nullable_to_non_nullable
                        as String,
            lastMessagePreview:
                freezed == lastMessagePreview
                    ? _value.lastMessagePreview
                    : lastMessagePreview // ignore: cast_nullable_to_non_nullable
                        as String?,
            lastMessageAt:
                freezed == lastMessageAt
                    ? _value.lastMessageAt
                    : lastMessageAt // ignore: cast_nullable_to_non_nullable
                        as DateTime?,
            unreadCount:
                null == unreadCount
                    ? _value.unreadCount
                    : unreadCount // ignore: cast_nullable_to_non_nullable
                        as int,
            requestTitle:
                null == requestTitle
                    ? _value.requestTitle
                    : requestTitle // ignore: cast_nullable_to_non_nullable
                        as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ConversationSummaryImplCopyWith<$Res>
    implements $ConversationSummaryCopyWith<$Res> {
  factory _$$ConversationSummaryImplCopyWith(
    _$ConversationSummaryImpl value,
    $Res Function(_$ConversationSummaryImpl) then,
  ) = __$$ConversationSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String counterpartName,
    String counterpartAvatarSeed,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int unreadCount,
    String requestTitle,
  });
}

/// @nodoc
class __$$ConversationSummaryImplCopyWithImpl<$Res>
    extends _$ConversationSummaryCopyWithImpl<$Res, _$ConversationSummaryImpl>
    implements _$$ConversationSummaryImplCopyWith<$Res> {
  __$$ConversationSummaryImplCopyWithImpl(
    _$ConversationSummaryImpl _value,
    $Res Function(_$ConversationSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ConversationSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? counterpartName = null,
    Object? counterpartAvatarSeed = null,
    Object? lastMessagePreview = freezed,
    Object? lastMessageAt = freezed,
    Object? unreadCount = null,
    Object? requestTitle = null,
  }) {
    return _then(
      _$ConversationSummaryImpl(
        id:
            null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                    as String,
        counterpartName:
            null == counterpartName
                ? _value.counterpartName
                : counterpartName // ignore: cast_nullable_to_non_nullable
                    as String,
        counterpartAvatarSeed:
            null == counterpartAvatarSeed
                ? _value.counterpartAvatarSeed
                : counterpartAvatarSeed // ignore: cast_nullable_to_non_nullable
                    as String,
        lastMessagePreview:
            freezed == lastMessagePreview
                ? _value.lastMessagePreview
                : lastMessagePreview // ignore: cast_nullable_to_non_nullable
                    as String?,
        lastMessageAt:
            freezed == lastMessageAt
                ? _value.lastMessageAt
                : lastMessageAt // ignore: cast_nullable_to_non_nullable
                    as DateTime?,
        unreadCount:
            null == unreadCount
                ? _value.unreadCount
                : unreadCount // ignore: cast_nullable_to_non_nullable
                    as int,
        requestTitle:
            null == requestTitle
                ? _value.requestTitle
                : requestTitle // ignore: cast_nullable_to_non_nullable
                    as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ConversationSummaryImpl implements _ConversationSummary {
  const _$ConversationSummaryImpl({
    required this.id,
    required this.counterpartName,
    required this.counterpartAvatarSeed,
    required this.lastMessagePreview,
    required this.lastMessageAt,
    required this.unreadCount,
    required this.requestTitle,
  });

  factory _$ConversationSummaryImpl.fromJson(Map<String, dynamic> json) =>
      _$$ConversationSummaryImplFromJson(json);

  @override
  final String id;
  @override
  final String counterpartName;
  @override
  final String counterpartAvatarSeed;
  @override
  final String? lastMessagePreview;
  @override
  final DateTime? lastMessageAt;
  @override
  final int unreadCount;
  @override
  final String requestTitle;

  @override
  String toString() {
    return 'ConversationSummary(id: $id, counterpartName: $counterpartName, counterpartAvatarSeed: $counterpartAvatarSeed, lastMessagePreview: $lastMessagePreview, lastMessageAt: $lastMessageAt, unreadCount: $unreadCount, requestTitle: $requestTitle)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ConversationSummaryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.counterpartName, counterpartName) ||
                other.counterpartName == counterpartName) &&
            (identical(other.counterpartAvatarSeed, counterpartAvatarSeed) ||
                other.counterpartAvatarSeed == counterpartAvatarSeed) &&
            (identical(other.lastMessagePreview, lastMessagePreview) ||
                other.lastMessagePreview == lastMessagePreview) &&
            (identical(other.lastMessageAt, lastMessageAt) ||
                other.lastMessageAt == lastMessageAt) &&
            (identical(other.unreadCount, unreadCount) ||
                other.unreadCount == unreadCount) &&
            (identical(other.requestTitle, requestTitle) ||
                other.requestTitle == requestTitle));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    counterpartName,
    counterpartAvatarSeed,
    lastMessagePreview,
    lastMessageAt,
    unreadCount,
    requestTitle,
  );

  /// Create a copy of ConversationSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ConversationSummaryImplCopyWith<_$ConversationSummaryImpl> get copyWith =>
      __$$ConversationSummaryImplCopyWithImpl<_$ConversationSummaryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$ConversationSummaryImplToJson(this);
  }
}

abstract class _ConversationSummary implements ConversationSummary {
  const factory _ConversationSummary({
    required final String id,
    required final String counterpartName,
    required final String counterpartAvatarSeed,
    required final String? lastMessagePreview,
    required final DateTime? lastMessageAt,
    required final int unreadCount,
    required final String requestTitle,
  }) = _$ConversationSummaryImpl;

  factory _ConversationSummary.fromJson(Map<String, dynamic> json) =
      _$ConversationSummaryImpl.fromJson;

  @override
  String get id;
  @override
  String get counterpartName;
  @override
  String get counterpartAvatarSeed;
  @override
  String? get lastMessagePreview;
  @override
  DateTime? get lastMessageAt;
  @override
  int get unreadCount;
  @override
  String get requestTitle;

  /// Create a copy of ConversationSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ConversationSummaryImplCopyWith<_$ConversationSummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
