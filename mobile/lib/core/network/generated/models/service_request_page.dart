import 'package:freezed_annotation/freezed_annotation.dart';

import 'page_meta.dart';
import 'service_request.dart';

part 'service_request_page.freezed.dart';
part 'service_request_page.g.dart';

/// Espelha o schema `ServiceRequestPage` (envelope de cursor `{ items, page }`).
@freezed
class ServiceRequestPage with _$ServiceRequestPage {
  const factory ServiceRequestPage({
    required List<ServiceRequest> items,
    required PageMeta page,
  }) = _ServiceRequestPage;

  factory ServiceRequestPage.fromJson(Map<String, dynamic> json) =>
      _$ServiceRequestPageFromJson(json);
}
