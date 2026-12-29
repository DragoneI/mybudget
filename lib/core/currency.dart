enum AppCurrency {
  usd('USD', r'$', 2, 'US Dollar'),
  eur('EUR', '€', 2, 'Euro'),
  gbp('GBP', '£', 2, 'British Pound'),
  mad('MAD', 'MAD', 2, 'Moroccan Dirham'),
  cad('CAD', r'CA$', 2, 'Canadian Dollar'),
  aud('AUD', r'A$', 2, 'Australian Dollar'),
  chf('CHF', 'CHF', 2, 'Swiss Franc'),
  jpy('JPY', '¥', 0, 'Japanese Yen'),
  cny('CNY', '¥', 2, 'Chinese Yuan'),
  rub('RUB', '₽', 2, 'Russian Ruble'),
  aed('AED', 'AED', 2, 'UAE Dirham'),
  sar('SAR', 'SAR', 2, 'Saudi Riyal'),
  dzd('DZD', 'DZD', 2, 'Algerian Dinar'),
  tnd('TND', 'TND', 3, 'Tunisian Dinar'),
  egp('EGP', 'EGP', 2, 'Egyptian Pound'),
  inr('INR', '₹', 2, 'Indian Rupee'),
  brl('BRL', r'R$', 2, 'Brazilian Real'),
  mxn('MXN', r'MX$', 2, 'Mexican Peso'),
  tryCur('TRY', '₺', 2, 'Turkish Lira'),
  krw('KRW', '₩', 0, 'South Korean Won');

  const AppCurrency(this.code, this.symbol, this.decimals, this.englishName);

  final String code;
  final String symbol;
  final int decimals;
  final String englishName;

  static const List<AppCurrency> pinnedCurrencies = [
    AppCurrency.usd,
    AppCurrency.eur,
    AppCurrency.gbp,
    AppCurrency.mad,
  ];

  static AppCurrency fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    for (final c in AppCurrency.values) {
      if (c.code.toUpperCase() == normalized) return c;
    }
    return AppCurrency.mad;
  }
}