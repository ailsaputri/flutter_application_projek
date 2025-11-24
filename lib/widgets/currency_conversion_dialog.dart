import 'package:flutter/material.dart';
import '../services/currency_rates.dart';

class CurrencyOption {
  final String code; 
  final String label; 
  final String symbol; 
  const CurrencyOption(this.code, this.label, this.symbol);
}

class CurrencyConversionDialog extends StatefulWidget {
  final String currentCurrency; 
  final int totalPriceIdr; 

  const CurrencyConversionDialog({
    Key? key,
    required this.currentCurrency,
    required this.totalPriceIdr,
  }) : super(key: key);

  @override
  State<CurrencyConversionDialog> createState() => _CurrencyConversionDialogState();
}

class _CurrencyConversionDialogState extends State<CurrencyConversionDialog> {

  static const List<CurrencyOption> _options = [
    CurrencyOption('IDR', 'Rupiah', 'Rp'),
    CurrencyOption('USD', 'US Dollar', '\$'),
    CurrencyOption('EUR', 'Euro', '€'),
    CurrencyOption('CNY', 'Yuan', '¥'),
  ];

  late String _selectedCode;
  late TextEditingController _amountController;
  String _lastValue = '';

  @override
  void initState() {
    super.initState();
    
    final supported = _options.map((o) => o.code).toSet();
    _selectedCode = supported.contains(widget.currentCurrency)
        ? widget.currentCurrency
        : 'IDR';
    final initialAmount = _convert('IDR', _selectedCode, widget.totalPriceIdr.toDouble());
    _amountController = TextEditingController(text: _formatAmount(initialAmount, _selectedCode));
    _lastValue = _amountController.text;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  double _toIdr(double amount, String code) => CurrencyRates.toIdr(amount, code);
  double _fromIdr(double idrAmount, String code) => CurrencyRates.fromIdr(idrAmount, code);

  double _convert(String srcCode, String dstCode, double amount) {
    if (srcCode == dstCode) return amount;
    final idr = _toIdr(amount, srcCode);
    return _fromIdr(idr, dstCode);
  }

  double _parseAmount(String text, String code) {
    var s = text.trim();
    for (final o in _options) {
      s = s.replaceAll(o.symbol, '');
      s = s.replaceAll(o.code, '');
      s = s.replaceAll(o.label, '');
    }
    s = s.replaceAll(',', '').replaceAll(' ', '');
    if (code == 'IDR') {
      s = s.replaceAll(RegExp(r'[^0-9]'), '');
      if (s.isEmpty) return 0;
      return double.tryParse(s) ?? 0;
    } else {
      final parts = s.split('.');
      if (parts.length > 2) s = parts.sublist(0, 2).join('.');
      s = s.replaceAll(RegExp(r'[^0-9\.]'), '');
      if (s.isEmpty || s == '.') return 0;
      return double.tryParse(s) ?? 0;
    }
  }

  String _formatThousands(String input) {
    final regex = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return input.replaceAllMapped(regex, (m) => ',');
  }

  String _formatAmount(double amount, String code) {
    if (code == 'IDR') {
      final intPart = amount.round();
      return 'Rp${_formatThousands(intPart.toString())}';
    } else {
      final fixed = amount.toStringAsFixed(2);
      final parts = fixed.split('.');
      final intFmt = _formatThousands(parts[0]);
      final symbol = _options.firstWhere((o) => o.code == code).symbol;
      return '$symbol$intFmt.${parts[1]}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF2B273B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Konversi Mata Uang',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    onChanged: (value) {
                      final isDeleting = value.length < _lastValue.length;
                      String text = value;
                      if (!isDeleting) {
                        final amt = _parseAmount(text, _selectedCode);
                        final formatted = _formatAmount(amt, _selectedCode);
                        if (formatted != value) {
                          _amountController.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(offset: formatted.length),
                          );
                        }
                      } else {
                        if (text.length > 32) {
                          text = text.substring(0, 32);
                          _amountController.value = TextEditingValue(
                            text: text,
                            selection: TextSelection.collapsed(offset: text.length),
                          );
                        }
                      }
                      _lastValue = _amountController.text;
                    },
                    decoration: InputDecoration(
                      hintStyle: const TextStyle(color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFA35C7A)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    value: _selectedCode,
                    dropdownColor: const Color(0xFF2B273B),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFA35C7A)),
                      ),
                    ),
                    items: _options.map((o) => DropdownMenuItem(
                      value: o.code,
                      child: Text(o.code),
                    )).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        final amt = _parseAmount(_amountController.text, _selectedCode);
                        final converted = _convert(_selectedCode, val, amt);
                        setState(() {
                          _selectedCode = val;
                          _amountController.text = _formatAmount(converted, _selectedCode);
                          _lastValue = _amountController.text;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'currency': _selectedCode,
                    'amount': _amountController.text,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA35C7A),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
