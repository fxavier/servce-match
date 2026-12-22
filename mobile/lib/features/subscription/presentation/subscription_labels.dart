import '../../../core/network/generated/models/models.dart';
import '../../../l10n/generated/app_localizations.dart';

String walletLabel(AppLocalizations l10n, PaymentWallet w) => switch (w) {
  PaymentWallet.mpesa => l10n.walletMpesa,
  PaymentWallet.emola => l10n.walletEmola,
  PaymentWallet.mkesh => l10n.walletMkesh,
  PaymentWallet.unknown => l10n.walletUnknown,
};
