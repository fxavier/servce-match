import 'package:freezed_annotation/freezed_annotation.dart';

import 'page_meta.dart';
import 'provider_summary.dart';

part 'provider_summary_page.freezed.dart';
part 'provider_summary_page.g.dart';

/// Espelha o schema `ProviderSummaryPage` (envelope de cursor `{ items, page }`).
@freezed
class ProviderSummaryPage with _$ProviderSummaryPage {
  const factory ProviderSummaryPage({
    required List<ProviderSummary> items,
    required PageMeta page,
  }) = _ProviderSummaryPage;

  factory ProviderSummaryPage.fromJson(Map<String, dynamic> json) =>
      _$ProviderSummaryPageFromJson(json);
}
