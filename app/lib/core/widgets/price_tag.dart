// A price, written the one way LCM writes prices: ink (never blue), bold, same-width digits. Spec 2.4 and 4.3.
//
// A price is information, not a button, which is why it is never the accent colour.
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

enum PriceSize {
  /// 34 points: the price on a listing's own page.
  display,

  /// 20 points: a feature card.
  regular,

  /// 17 points: a standard card, a row.
  small,
}

class PriceTag extends StatelessWidget {
  const PriceTag({required this.amount, this.size = PriceSize.small, this.perMonth = false, this.color, super.key});

  /// In dollars. Zero is written "Free".
  final double amount;
  final PriceSize size;

  /// True for housing: "$850/mo".
  final bool perMonth;

  /// Only for a surface where ink cannot be read (white on the board). Leave it out everywhere else.
  final Color? color;

  /// "$12", "$12.50", "$1,200", "Free", "$850/mo".
  static String format(double amount, {bool perMonth = false}) {
    if (amount <= 0) return 'Free';
    final bool whole = amount == amount.roundToDouble();
    final String digits = whole ? amount.round().toString() : amount.toStringAsFixed(2);
    final List<String> parts = digits.split('.');
    // Put a comma between every three digits of the dollars, counting from the right.
    final String dollars = parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
    final String cents = parts.length > 1 ? '.${parts[1]}' : '';
    return '\$$dollars$cents${perMonth ? '/mo' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle base = switch (size) {
      PriceSize.display => AppType.display.copyWith(fontFeatures: AppType.price.fontFeatures),
      PriceSize.regular => AppType.price,
      PriceSize.small => AppType.priceSmall,
    };
    return Text(
      format(amount, perMonth: perMonth),
      maxLines: 1,
      style: color == null ? base : base.copyWith(color: color),
    );
  }
}
