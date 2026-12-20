import '../../../core/network/generated/models/models.dart';
import '../../../l10n/generated/app_localizations.dart';

String walletLabel(AppLocalizations l10n, PaymentWallet w) => switch (w) {
  PaymentWallet.mpesa => l10n.walletMpesa,
  PaymentWallet.emola => l10n.walletEmola,
  PaymentWallet.mkesh => l10n.walletMkesh,
  PaymentWallet.unknown => l10n.walletUnknown,
};

String statusLabel(AppLocalizations l10n, SubscriptionStatus s) => switch (s) {
  SubscriptionStatus.pending => l10n.subscriptionStatusPending,
  SubscriptionStatus.active => l10n.subscriptionStatusActive,
  SubscriptionStatus.pastDue => l10n.subscriptionStatusPastDue,
  SubscriptionStatus.cancelled => l10n.subscriptionStatusCancelled,
  SubscriptionStatus.unknown => l10n.subscriptionStatusUnknown,
};
