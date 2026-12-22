// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$BookingDetailImpl _$$BookingDetailImplFromJson(Map<String, dynamic> json) =>
    _$BookingDetailImpl(
      id: json['id'] as String,
      proposalId: json['proposalId'] as String,
      scheduledStart:
          json['scheduledStart'] == null
              ? null
              : DateTime.parse(json['scheduledStart'] as String),
      scheduledEnd:
          json['scheduledEnd'] == null
              ? null
              : DateTime.parse(json['scheduledEnd'] as String),
      status: $enumDecode(
        _$BookingStatusEnumMap,
        json['status'],
        unknownValue: BookingStatus.unknown,
      ),
      completedAt:
          json['completedAt'] == null
              ? null
              : DateTime.parse(json['completedAt'] as String),
      requestTitle: json['requestTitle'] as String,
      counterpartUserId: json['counterpartUserId'] as String,
      counterpartName: json['counterpartName'] as String,
      canReview: json['canReview'] as bool,
    );

Map<String, dynamic> _$$BookingDetailImplToJson(_$BookingDetailImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'proposalId': instance.proposalId,
      'scheduledStart': instance.scheduledStart?.toIso8601String(),
      'scheduledEnd': instance.scheduledEnd?.toIso8601String(),
      'status': _$BookingStatusEnumMap[instance.status]!,
      'completedAt': instance.completedAt?.toIso8601String(),
      'requestTitle': instance.requestTitle,
      'counterpartUserId': instance.counterpartUserId,
      'counterpartName': instance.counterpartName,
      'canReview': instance.canReview,
    };

const _$BookingStatusEnumMap = {
  BookingStatus.confirmed: 'CONFIRMED',
  BookingStatus.inProgress: 'IN_PROGRESS',
  BookingStatus.completed: 'COMPLETED',
  BookingStatus.cancelled: 'CANCELLED',
  BookingStatus.noShow: 'NO_SHOW',
  BookingStatus.unknown: '__unknown__',
};
