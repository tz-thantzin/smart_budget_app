enum AppCurrency {
  usd(
    code: 'USD',
    symbol: r'$',
    label: 'US dollar',
    decimalDigits: 2,
    colorHex: 0xFF2F6B3F,
  ),
  thb(
    code: 'THB',
    symbol: '฿',
    label: 'Thai baht',
    decimalDigits: 2,
    colorHex: 0xFF5B3A8C,
  ),
  mmk(
    code: 'MMK',
    symbol: 'Ks',
    label: 'Myanmar kyat',
    decimalDigits: 0,
    colorHex: 0xFF0B6577,
  ),
  eur(
    code: 'EUR',
    symbol: '€',
    label: 'Euro',
    decimalDigits: 2,
    colorHex: 0xFF1F4E9E,
  ),
  sgd(
    code: 'SGD',
    symbol: r'S$',
    label: 'Singapore dollar',
    decimalDigits: 2,
    colorHex: 0xFF9C2A5B,
  ),
  jpy(
    code: 'JPY',
    symbol: '¥',
    label: 'Japanese yen',
    decimalDigits: 0,
    colorHex: 0xFF3D4F66,
  ),
  cny(
    code: 'CNY',
    symbol: 'CN¥',
    label: 'Chinese yuan',
    decimalDigits: 2,
    colorHex: 0xFF6B4A3A,
  ),
  krw(
    code: 'KRW',
    symbol: '₩',
    label: 'South Korean won',
    decimalDigits: 0,
    colorHex: 0xFF5C6320,
  );

  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.label,
    required this.decimalDigits,
    required this.colorHex,
  });

  final String code;
  final String symbol;
  final String label;
  final int decimalDigits;
  final int colorHex;

  static AppCurrency fromCode(String code) {
    return AppCurrency.values.firstWhere(
      (currency) => currency.code == code,
      orElse: () => AppCurrency.usd,
    );
  }
}
