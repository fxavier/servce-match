import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/generated/models/models.dart';
import '../../../core/network/problem_mapping.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/errors/problem_message.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/inline_notice.dart';
import '../../../shared/widgets/offline_banner.dart';
import '../customer_flow_paths.dart';
import '../domain/action_state.dart';
import 'booking_providers.dart';
import 'rating_input.dart';

/// Avaliar a contraparte de uma marcação concluída: 1–5 estrelas e
/// comentário opcional (`NewReviewPage` no web).
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  final _comment = TextEditingController();
  int _rating = 0;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit(BookingDetail booking) {
    return ref
        .read(reviewControllerProvider(widget.bookingId).notifier)
        .submit(
          targetId: booking.counterpartUserId,
          rating: _rating,
          comment: _comment.text,
        );
  }

  String _errorMessage(AppLocalizations l10n, Object error) {
    final problem = mapProblem(error);
    final hasDetail = problem.detail?.trim().isNotEmpty ?? false;
    // 409 sem explicação do servidor: o caso típico é "já avaliado".
    if (problem.kind == ProblemKind.conflict && !hasDetail) {
      return l10n.customer_flow_review_already;
    }
    return problemMessage(l10n, problem);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final booking = ref.watch(bookingProvider(widget.bookingId));
    final action = ref.watch(reviewControllerProvider(widget.bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.customer_flow_review_title)),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child:
                action.done
                    ? _Thanks(onDone: () => context.go(myRequestsPath))
                    : AsyncValueView<BookingDetail>(
                      value: booking,
                      onRetry:
                          () => ref.invalidate(
                            bookingProvider(widget.bookingId),
                          ),
                      dataBuilder:
                          (context, detail) =>
                              detail.canReview
                                  ? _form(context, l10n, detail, action)
                                  : ListView(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    children: [
                                      EmptyState(
                                        title: l10n.customer_flow_review_title,
                                        description:
                                            l10n.customer_flow_review_not_ready,
                                        icon: Icons.star_outline_rounded,
                                      ),
                                    ],
                                  ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _form(
    BuildContext context,
    AppLocalizations l10n,
    BookingDetail detail,
    ActionState action,
  ) {
    final text = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          l10n.customer_flow_review_heading(detail.counterpartName),
          style: text.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          detail.requestTitle,
          style: text.bodyMedium?.copyWith(color: colors.muted),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.customer_flow_review_rating_label, style: text.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: RatingInput(
            value: _rating,
            onChanged:
                action.busy ? null : (value) => setState(() => _rating = value),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          fieldKey: const Key('reviewComment'),
          label: l10n.customer_flow_review_comment_label,
          controller: _comment,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          enabled: !action.busy,
        ),
        if (action.error != null) ...[
          const SizedBox(height: AppSpacing.lg),
          InlineNotice(
            key: const Key('reviewError'),
            title: l10n.customer_flow_review_failed_title,
            message: _errorMessage(l10n, action.error!),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          key: const Key('submitReview'),
          label: l10n.customer_flow_review_submit,
          expand: true,
          loading: action.busy,
          onPressed: _rating == 0 ? null : () => _submit(detail),
        ),
      ],
    );
  }
}

class _Thanks extends StatelessWidget {
  const _Thanks({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        EmptyState(
          title: l10n.customer_flow_review_done_title,
          description: l10n.customer_flow_review_done_message,
          icon: Icons.check_circle_outline_rounded,
          action: AppButton(
            key: const Key('reviewDone'),
            label: l10n.customer_flow_review_done_cta,
            onPressed: onDone,
          ),
        ),
      ],
    );
  }
}
