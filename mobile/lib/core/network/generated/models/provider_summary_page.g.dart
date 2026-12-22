// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'provider_summary_page.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProviderSummaryPageImpl _$$ProviderSummaryPageImplFromJson(
  Map<String, dynamic> json,
) => _$ProviderSummaryPageImpl(
  items:
      (json['items'] as List<dynamic>)
          .map((e) => ProviderSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
  page: PageMeta.fromJson(json['page'] as Map<String, dynamic>),
);

Map<String, dynamic> _$$ProviderSummaryPageImplToJson(
  _$ProviderSummaryPageImpl instance,
) => <String, dynamic>{'items': instance.items, 'page': instance.page};
