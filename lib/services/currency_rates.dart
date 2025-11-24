class CurrencyRates {
  static const Map<String, double> rateFromIdr = {
    'IDR': 1.0,
    'USD': 1 / 16649, 
    'EUR': 1 / 19175, 
    'CNY': 1 / 2337,  
  };

  static double fromIdr(num idrAmount, String code) {
    final rate = rateFromIdr[code.toUpperCase()] ?? 1.0;
    return idrAmount.toDouble() * rate;
  }

  static double toIdr(num amount, String code) {
    final rate = rateFromIdr[code.toUpperCase()] ?? 1.0;
    return amount.toDouble() / rate;
  }
}
