import 'package:flutter/material.dart';

import '../../core/locale/market_locale.dart';
import '../../core/network/generated/models/models.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';

/// Montante em `amountCents` + moeda, formatado por `formatMoney` (a
/// constante única pt-MZ, ADR-0017 D10: `1200,00 MTn`). Encolhe em vez de
/// transbordar em ecrãs estreitos ou com texto grande.
class MoneyText extends StatelessWidget {
  const MoneyText(this.money, {this.large = false, super.key});

  final Money money;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        formatMoney(money.amountCents, money.currency),
        maxLines: 1,
        style: AppTypography.money(
          AppColors.of(context).foreground,
          large: large,
        ),
      ),
    );
  }
}
