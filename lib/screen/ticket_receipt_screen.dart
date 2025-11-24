import 'package:flutter/material.dart';
import 'ticket_history_screen.dart';
import '../services/currency_rates.dart';

class TicketReceiptScreen extends StatelessWidget {
  final Map<String, dynamic> booking;
  const TicketReceiptScreen({Key? key, required this.booking}) : super(key: key);

  String _withThousands(String s) {
    if (!s.contains('.')) {
      final regex = RegExp(r'\B(?=(\d{3})+(?!\d))');
      return s.replaceAllMapped(regex, (m) => ',');
    }
    final parts = s.split('.');
    final regex = RegExp(r'\B(?=(\d{3})+(?!\d))');
    final intPart = parts[0].replaceAllMapped(regex, (m) => ',');
    return parts.length > 1 ? '$intPart.${parts[1]}' : intPart;
  }

  String _formatCurrency(num amount, String? currency) {
    switch ((currency ?? 'IDR').toUpperCase()) {
      case 'USD':
        return '\$' + _withThousands(amount.toStringAsFixed(2));
      case 'EUR':
        return '€' + _withThousands(amount.toStringAsFixed(2));
      case 'CNY':
        return '¥' + _withThousands(amount.toStringAsFixed(2));
      default:
        return 'Rp ' + _withThousands(amount.toStringAsFixed(0));
    }
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, bool isLarge = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: isLarge ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: isLarge ? 18 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalIdr = booking['total_price'] as num? ?? 0; 
    final currency = booking['currency'] as String? ?? 'IDR';
    final userId = booking['user_id'] as int? ?? 0;
    
    
    final displayTotal = CurrencyRates.fromIdr(totalIdr, currency);

    return Scaffold(
      backgroundColor: const Color(0xFF1C1A29),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1A29),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: const Text(
          'Struk Pembayaran',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 80,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pembayaran Berhasil!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2939),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'STRUK PEMBAYARAN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFA35C7A),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white24),
                        const SizedBox(height: 16),
                        _buildReceiptRow('Kode Booking', booking['booking_code']?.toString() ?? '-', isBold: true),
                        const SizedBox(height: 12),
                        _buildReceiptRow('Film', booking['movie_title']?.toString() ?? '-'),
                        const SizedBox(height: 8),
                        _buildReceiptRow('Bioskop', booking['cinema']?.toString() ?? '-'),
                        const SizedBox(height: 8),
                        _buildReceiptRow('Waktu', booking['date_time']?.toString() ?? '-'),
                        const SizedBox(height: 8),
                        _buildReceiptRow('Kursi', booking['seats']?.toString() ?? '-'),
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white24),
                        const SizedBox(height: 16),
                        _buildReceiptRow(
                          'Total Bayar',
                          _formatCurrency(displayTotal, currency),
                          isBold: true,
                          isLarge: true,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Metode: ${booking['payment_method']?.toString() ?? '-'}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => TicketHistoryScreen(userId: userId),
                    ),
                    (route) => route.isFirst,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA35C7A),
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
