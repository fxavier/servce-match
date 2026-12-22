// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CreateMessage _$CreateMessageFromJson(Map<String, dynamic> json) {
  return _CreateMessage.fromJson(json);
}

/// @nodoc
mixin _$CreateMessage {
  String get body => throw _privateConstructorUsedError;
  List<String> get attachmentIds => throw _privateConstructorUsedError;

  /// Serializes this CreateMessage to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CreateMessage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CreateMessageCopyWith<CreateMessage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CreateMessageCopyWith<$Res> {
  factory $CreateMessageCopyWith(
    CreateMessage value,
    $Res Function(CreateMessage) then,
  ) = _$CreateMessageCopyWithImpl<$Res, CreateMessage>;
  @useResult
  $Res call({String body, List<String> attachmentIds});
}

/// @nodoc
class _$CreateMessageCopyWithImpl<$Res, $Val extends CreateMessage>
    implements $CreateMessageCopyWith<$Res> {
  _$CreateMessageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CreateMessage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? body = null, Object? attachmentIds = null}) {
    return _then(
      _value.copyWith(
            body:
                null == body
                    ? _value.body
                    : body // ignore: cast_nullable_to_non_nullable
                        as String,
            attachmentIds:
                null == attachmentIds
                    ? _value.attachmentIds
                    : attachmentIds // ignore: cast_nullable_to_non_nullable
                        as List<String>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CreateMessageImplCopyWith<$Res>
    implements $CreateMessageCopyWith<$Res> {
  factory _$$CreateMessageImplCopyWith(
    _$CreateMessageImpl value,
    $Res Function(_$CreateMessageImpl) then,
  ) = __$$CreateMessageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String body, List<String> attachmentIds});
}

/// @nodoc
class __$$CreateMessageImplCopyWithImpl<$Res>
    extends _$CreateMessageCopyWithImpl<$Res, _$CreateMessageImpl>
    implements _$$CreateMessageImplCopyWith<$Res> {
  __$$CreateMessageImplCopyWithImpl(
    _$CreateMessageImpl _value,
    $Res Function(_$CreateMessageImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CreateMessage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? body = null, Object? attachmentIds = null}) {
    return _then(
      _$CreateMessageImpl(
        body:
            null == body
                ? _value.body
                : body // ignore: cast_nullable_to_non_nullable
                    as String,
        attachmentIds:
            null == attachmentIds
                ? _value._attachmentIds
                : attachmentIds // ignore: cast_nullable_to_non_nullable
                    as List<String>,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(includeIfNull: false)
class _$CreateMessageImpl implements _CreateMessage {
  const _$CreateMessageImpl({
    required this.body,
    final List<String> attachmentIds = const <String>[],
  }) : _attachmentIds = attachmentIds;

  factory _$CreateMessageImpl.fromJson(Map<String, dynamic> json) =>
      _$$CreateMessageImplFromJson(json);

  @override
  final String body;
  final List<String> _attachmentIds;
  @override
  @JsonKey()
  List<String> get attachmentIds {
    if (_attachmentIds is EqualUnmodifiableListView) return _attachmentIds;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_attachmentIds);
  }

  @override
  String toString() {
    return 'CreateMessage(body: $body, attachmentIds: $attachmentIds)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CreateMessageImpl &&
            (identical(other.body, body) || other.body == body) &&
            const DeepCollectionEquality().equals(
              other._attachmentIds,
              _attachmentIds,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    body,
    const DeepCollectionEquality().hash(_attachmentIds),
  );

  /// Create a copy of CreateMessage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CreateMessageImplCopyWith<_$CreateMessageImpl> get copyWith =>
      __$$CreateMessageImplCopyWithImpl<_$CreateMessageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$CreateMessageImplToJson(this);
  }
}

abstract class _CreateMessage implements CreateMessage {
  const factory _CreateMessage({
    required final String body,
    final List<String> attachmentIds,
  }) = _$CreateMessageImpl;

  factory _CreateMessage.fromJson(Map<String, dynamic> json) =
      _$CreateMessageImpl.fromJson;

  @override
  String get body;
  @override
  List<String> get attachmentIds;

  /// Create a copy of CreateMessage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CreateMessageImplCopyWith<_$CreateMessageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
