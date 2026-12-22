import '../../core/network/generated/models/models.dart';
import '../../l10n/generated/app_localizations.dart';

/// Rótulo pt de uma urgência; um valor que a app ainda não conhece mostra o
/// rótulo genérico de "estado desconhecido" (nunca "Urgente" por omissão).
String urgencyLabel(AppLocalizations l10n, UrgencyLevel urgency) =>
    switch (urgency) {
      UrgencyLevel.low => l10n.urgencyLow,
      UrgencyLevel.normal => l10n.urgencyNormal,
      UrgencyLevel.high => l10n.urgencyHigh,
      UrgencyLevel.urgent => l10n.urgencyUrgent,
      UrgencyLevel.unknown => l10n.commonStatusUnknown,
    };
