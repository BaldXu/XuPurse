import 'amount.dart';

/// 金额展示：按币种加符号。
///
/// 项目里账单列表默认只显示数字（账户币种语境），但周期记账会跨币种出现，
/// 必须带上币种才不至于把 10 美元看成 10 港币。
String currencyPrefix(String code) {
  final upper = code.toUpperCase();
  return switch (upper) {
    'CNY' => '¥',
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    'JPY' => '¥',
    'HKD' => r'HK$',
    'KRW' => '₩',
    'SGD' => r'S$',
    'AUD' => r'A$',
    'CAD' => r'C$',
    'THB' => '฿',
    'TWD' => r'NT$',
    'MYR' => 'RM ',
    'INR' => '₹',
    'RUB' => '₽',
    _ => '$upper ',
  };
}

/// 例如 `¥3000.00` / `HK$78.26` / `USD 10.00`。
String formatMoney(int amount, String currencyCode) =>
    '${currencyPrefix(currencyCode)}${formatYuan(amount)}';
