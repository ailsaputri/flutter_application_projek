import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../services/currency_rates.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class TicketHistoryScreen extends StatefulWidget {
  final int userId;
  const TicketHistoryScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<TicketHistoryScreen> createState() => _TicketHistoryScreenState();
}

class _TicketHistoryScreenState extends State<TicketHistoryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final data = await DatabaseHelper.instance.getBookingsByUserId(widget.userId);
      if (!mounted) return;
      setState(() {
        _bookings = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat riwayat tiket: $e')),
      );
    }
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171625),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171625),
        automaticallyImplyLeading: false,
        title: const Text('Riwayat Tiket', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _bookings.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada tiket yang dibeli',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _bookings.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final b = _bookings[index];
                    
                    final currency = (b['currency'] as String?)?.toUpperCase() ?? 'IDR';
                    final baseIdr = (b['total_price'] ?? 0) as num;
                    final displayAmount = CurrencyRates.fromIdr(baseIdr.toDouble(), currency);
                    return Container
                    (
                      decoration: BoxDecoration(
                        color: const Color(0xFF2C2939),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        title: Text(
                          b['movie_title'] ?? '-',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.theaters, color: Colors.white38, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    b['cinema'] ?? '-',
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.schedule, color: Colors.white38, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    b['date_time'] ?? '-',
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.event_seat, color: Colors.white38, size: 16),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Kursi: ${b['seats'] ?? '-'}',
                                    style: const TextStyle(color: Colors.white70),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatCurrency(displayAmount, currency),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Kode: ${b['booking_code'] ?? '-'}',
                                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    return BottomNavigationBar(
      backgroundColor: const Color(0xFF171625),
      selectedItemColor: const Color(0xFFA35C7A),
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.confirmation_number_outlined),
          label: 'Tiket',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profil',
        ),
      ],
      currentIndex: 1,
      onTap: (index) {
        if (index == 0) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HomeScreen(userId: widget.userId),
            ),
          );
        } else if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileScreen(userId: widget.userId),
            ),
          );
        }
      },
    );
  }
}
