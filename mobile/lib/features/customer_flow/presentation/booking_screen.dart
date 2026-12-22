import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/locale/market_locale.dart';
import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/confirm_sheet.dart';
import '../../../shared/widgets/eyebrow_text.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../../../shared/widgets/status_badge.dart';
import '../customer_flow_paths.dart';
import 'booking_providers.dart';

/// Detalhe de uma marcação: estado, datas, "Concluir serviço" e, depois de
/// concluída, "Avaliar". Abre-se com o `bookingId` da rota.
class BookingScreen extends ConsumerWidget {
  const BookingScreen({required this.bookingId, super.key});

  final String bookingId;

  Future<void> _complete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmSheet.show(
      context,
      title: l10n.customer_flow_complete_title,
      message: l10n.customer_flow_complete_message,
      confirmLabel: l10n.customer_flow_complete_confirm,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(completeBookingProvider(bookingId).notifier).complete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final booking = ref.watch(bookingProvider(bookingId));
    final action = ref.watch(completeBookingProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.customer_flow_booking_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(bookingProvider(bookingId).future),
              child: AsyncValueView<BookingDetail>(
                value: booking,
                onRetry: () => ref.invalidate(bookingProvider(bookingId)),
                dataBuilder:
                    (context, detail) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        _BookingCard(detail: detail),
                        if (action.done) ...[
                          const SizedBox(height: AppSpacing.lg),
                          InlineNotice(
                            key: const Key('completeSuccess'),
                            tone: AppTone.success,
                            message: l10n.customer_flow_complete_success,
                          ),
                        ],
                        if (action.error != null) ...[
                          const SizedBox(height: AppSpacing.lg),
                          InlineNotice(
                            key: const Key('completeError'),
                            title: l10n.customer_flow_complete_failed_title,
                            message: problemMessage(
                              l10n,
                              mapProblem(action.error!),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        if (_canComplete(detail.status))
                          AppButton(
                            key: const Key('completeBooking'),
                            label: l10n.customer_flow_complete_action,
                            expand: true,
                            loading: action.busy,
                            onPressed: () => _complete(context, ref),
                          ),
                        if (detail.canReview)
                          AppButton(
                            key: const Key('reviewBooking'),
                            label: l10n.customer_flow_review_action,
                            expand: true,
                            onPressed:
                                () => context.push(bookingReviewPath(bookingId)),
                          ),
                      ],
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _canComplete(BookingStatus status) =>
    status == BookingStatus.confirmed || status == BookingStatus.inProgress;

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.detail});

  final BookingDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final muted = text.bodyMedium?.copyWith(color: colors.muted);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EyebrowText(l10n.customer_flow_booking_eyebrow),
          const SizedBox(height: AppSpacing.sm),
          Text(detail.requestTitle, style: text.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.customer_flow_booking_provider(detail.counterpartName),
            style: text.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          StatusBadge.booking(l10n, detail.status),
          const SizedBox(height: AppSpacing.lg),
          if (detail.scheduledStart != null)
            Text(
              l10n.customer_flow_booking_start(
                formatDateTime(detail.scheduledStart!),
              ),
              style: muted,
            ),
          if (detail.scheduledEnd != null)
            Text(
              l10n.customer_flow_booking_end(
                formatDateTime(detail.scheduledEnd!),
              ),
              style: muted,
            ),
          if (detail.completedAt != null)
            Text(
              l10n.customer_flow_booking_completed_at(
                formatDateTime(detail.completedAt!),
              ),
              style: muted,
            ),
        ],
      ),
    );
  }
}
