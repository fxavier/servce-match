import 'package:flutter/material.dart';

import '../../core/network/generated/models/models.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/generated/app_localizations.dart';

/// Badge de estado (`Badge.tsx`). Os construtores nomeados mapeiam os enums
/// da API para rótulo pt e tom — a UI **nunca** mostra o valor cru do enum
/// (`IN_NEGOTIATION`); um valor desconhecido mostra "Estado desconhecido".
class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.label, this.tone = AppTone.neutral, super.key});

  factory StatusBadge.request(AppLocalizations l10n, RequestStatus status) {
    final (label, tone) = switch (status) {
      RequestStatus.draft => (l10n.requestStatusDraft, AppTone.neutral),
      RequestStatus.published => (l10n.requestStatusPublished, AppTone.signal),
      RequestStatus.inNegotiation => (
        l10n.requestStatusInNegotiation,
        AppTone.accent,
      ),
      RequestStatus.confirmed => (l10n.requestStatusConfirmed, AppTone.success),
      RequestStatus.inProgress => (l10n.requestStatusInProgress, AppTone.signal),
      RequestStatus.completed => (l10n.requestStatusCompleted, AppTone.success),
      RequestStatus.cancelled => (l10n.requestStatusCancelled, AppTone.neutral),
      RequestStatus.unknown => (l10n.commonStatusUnknown, AppTone.neutral),
    };
    return StatusBadge(label: label, tone: tone);
  }

  factory StatusBadge.proposal(AppLocalizations l10n, ProposalStatus status) {
    final (label, tone) = switch (status) {
      ProposalStatus.sent => (l10n.proposalStatusSent, AppTone.signal),
      ProposalStatus.accepted => (l10n.proposalStatusAccepted, AppTone.success),
      ProposalStatus.rejected => (l10n.proposalStatusRejected, AppTone.neutral),
      ProposalStatus.cancelled => (l10n.proposalStatusCancelled, AppTone.neutral),
      ProposalStatus.expired => (l10n.proposalStatusExpired, AppTone.neutral),
      ProposalStatus.superseded => (
        l10n.proposalStatusSuperseded,
        AppTone.neutral,
      ),
      ProposalStatus.unknown => (l10n.commonStatusUnknown, AppTone.neutral),
    };
    return StatusBadge(label: label, tone: tone);
  }

  factory StatusBadge.subscription(
    AppLocalizations l10n,
    SubscriptionStatus status,
  ) {
    final label = switch (status) {
      SubscriptionStatus.pending => l10n.subscriptionStatusPending,
      SubscriptionStatus.active => l10n.subscriptionStatusActive,
      SubscriptionStatus.pastDue => l10n.subscriptionStatusPastDue,
      SubscriptionStatus.cancelled => l10n.subscriptionStatusCancelled,
      SubscriptionStatus.unknown => l10n.commonStatusUnknown,
    };
    return StatusBadge(
      label: label,
      tone: status == SubscriptionStatus.active
          ? AppTone.success
          : AppTone.accent,
    );
  }

  /// Marcação (`Booking.status`).
  factory StatusBadge.booking(AppLocalizations l10n, BookingStatus status) {
    final (label, tone) = switch (status) {
      BookingStatus.confirmed => (l10n.bookingStatusConfirmed, AppTone.signal),
      BookingStatus.inProgress => (
        l10n.bookingStatusInProgress,
        AppTone.signal,
      ),
      BookingStatus.completed => (l10n.bookingStatusCompleted, AppTone.success),
      BookingStatus.cancelled => (l10n.bookingStatusCancelled, AppTone.neutral),
      BookingStatus.noShow => (l10n.bookingStatusNoShow, AppTone.warning),
      BookingStatus.unknown => (l10n.commonStatusUnknown, AppTone.neutral),
    };
    return StatusBadge(label: label, tone: tone);
  }

  /// Resultado da tentativa de cobrança por *push* (`ChargeAttempt`).
  factory StatusBadge.chargeAttempt(
    AppLocalizations l10n,
    ChargeAttemptStatus status,
  ) {
    final (label, tone) = switch (status) {
      ChargeAttemptStatus.pushSent => (l10n.chargeStatusPushSent, AppTone.signal),
      ChargeAttemptStatus.alreadyPending => (
        l10n.chargeStatusAlreadyPending,
        AppTone.accent,
      ),
      ChargeAttemptStatus.payerRejected => (
        l10n.chargeStatusPayerRejected,
        AppTone.warning,
      ),
      ChargeAttemptStatus.outcomeUnknown => (
        l10n.chargeStatusOutcomeUnknown,
        AppTone.neutral,
      ),
      ChargeAttemptStatus.unknown => (l10n.commonStatusUnknown, AppTone.neutral),
    };
    return StatusBadge(label: label, tone: tone);
  }

  final String label;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.toneBackground(tone),
          shape: StadiumBorder(side: BorderSide(color: colors.toneBorder(tone))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.toneText(tone),
            ),
          ),
        ),
      ),
    );
  }
}
