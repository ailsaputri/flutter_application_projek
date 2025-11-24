import 'package:flutter/material.dart';
import 'package:flutter_application_projek/services/notification_service.dart';
import 'package:flutter_application_projek/services/currency_rates.dart';
import 'package:flutter_application_projek/widgets/in_app_notification.dart';
import '../db/database_helper.dart';
import 'add_card_screen.dart';
import 'ticket_receipt_screen.dart';

class PaymentMethodScreen extends StatefulWidget {
  final int userId;
  final String movieTitle;
  final String cinema;
  final String dateTime;
  final List<String> seats;
  final double totalPrice;
  final String? currency;
  final double? displayTotal;

  const PaymentMethodScreen({
    Key? key,
    required this.userId,
    required this.movieTitle,
    required this.cinema,
    required this.dateTime,
    required this.seats,
    required this.totalPrice,
    this.currency,
    this.displayTotal,
  }) : super(key: key);

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  List<Map<String, dynamic>> _cards = [];
  int? _selectedCardId;
  bool _isLoading = true;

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

  String _formatCurrency(num amount, String currency) {
    switch (currency.toUpperCase()) {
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

  String get _displayCurrency => (widget.currency ?? 'IDR');
  double get _displayTotal {
    if (widget.displayTotal != null) return widget.displayTotal!;
    return CurrencyRates.fromIdr(widget.totalPrice, _displayCurrency);
  }

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    try {
      final cards = await DatabaseHelper.instance.getCardsByUserId(widget.userId);
      setState(() {
        _cards = cards;
        _isLoading = false;
        if (_cards.isNotEmpty) {
          final defaultCard = _cards.firstWhere(
            (card) => card['is_default'] == 1,
            orElse: () => _cards.first,
          );
          if (_selectedCardId == null || !_cards.any((card) => card['id'] == _selectedCardId)) {
            _selectedCardId = defaultCard['id'];
          }
        } else {
          _selectedCardId = null;
        }
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  String _maskCardNumber(String cardNumber) {
    if (cardNumber.length < 4) return cardNumber;
    return '**** **** **** ${cardNumber.substring(cardNumber.length - 4)}';
  }

  void _confirmDeleteCard(int cardId) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Color(0xFF2C2939),
          title: const Text('Hapus Kartu Pembayaran', style: TextStyle(color: Colors.white)),
          content: const Text('Apakah Anda yakin ingin menghapus kartu ini? Aksi ini tidak dapat dibatalkan.', style: TextStyle(color: Colors.white)),
          actions: <Widget>[
            TextButton(
              child: const Text('Batal', style: TextStyle(color: Colors.white),),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            TextButton(
              child: const Text('Hapus', style: TextStyle(color: Color(0xFFA35C7A))),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _deleteCard(cardId);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteCard(int cardId) async {
    setState(() => _isLoading = true);

    try {
      final rowsDeleted = await DatabaseHelper.instance.deleteCard(cardId, widget.userId);

      if (rowsDeleted > 0) {
        await _loadCards();
        if (mounted) {
          InAppNotification.showSuccess(
            context,
            title: 'Berhasil Dihapus',
            message: 'Kartu pembayaran telah berhasil dihapus.',
          );
        }
      } else {
        throw Exception('Gagal menghapus kartu. Kartu tidak ditemukan.');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus kartu: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
  
  // 🚨 FUNGSI BARU UNTUK NAVIGASI EDIT
  Future<void> _navigateToEditCardScreen(Map<String, dynamic> cardData) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCardScreen(
          userId: widget.userId,
          cardToEdit: cardData,
        ),
      ),
    );
    
    if (result == true) {
      _loadCards();
    }
  }

  void _processPayment() async {
    if (_selectedCardId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih metode pembayaran terlebih dahulu')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final bookingData = {
        'user_id': widget.userId,
        'movie_title': widget.movieTitle,
        'cinema': widget.cinema,
        'date_time': widget.dateTime,
        'seats': widget.seats.join(', '),
        'total_price': widget.totalPrice,
        'currency': _displayCurrency,
        'card_id': _selectedCardId,
        'payment_method': 'Card',
      };

      final bookingId = await DatabaseHelper.instance.insertBooking(bookingData);
      final booking = await DatabaseHelper.instance.getBookingById(bookingId);

      if (booking == null || !mounted) return;

      setState(() => _isLoading = false);

      const title = 'Pembayaran Berhasil';
      final body = '${widget.cinema} • ${widget.dateTime}';
      if (mounted) {
        InAppNotification.showSuccess(context, title: title, message: body);
      }

      await NotificationService.showPaymentSuccess(title: title, body: body);

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TicketReceiptScreen(booking: booking),
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memproses pembayaran: $e')),
        );
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1A29),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1A29),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Metode Pembayaran',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2939),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Ringkasan Pesanan',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildSummaryRow('Film', widget.movieTitle),
                              _buildSummaryRow('Bioskop', widget.cinema),
                              _buildSummaryRow('Waktu', widget.dateTime),
                              _buildSummaryRow('Kursi', widget.seats.join(', ')),
                              const Divider(color: Colors.white24, height: 24),
                              _buildSummaryRow(
                                'Total',
                                _formatCurrency(_displayTotal, _displayCurrency),
                                isBold: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Kartu Pembayaran',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AddCardScreen(userId: widget.userId),
                                  ),
                                );
                                if (result == true) {
                                  _loadCards();
                                }
                              },
                              icon: const Icon(Icons.add, color: Color(0xFFA35C7A)),
                              label: const Text(
                                'Tambah Kartu',
                                style: TextStyle(color: Color(0xFFA35C7A)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (_cards.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2C2939),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text(
                                'Belum ada kartu tersimpan.\nTambahkan kartu untuk melanjutkan.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          )
                        else
                          ..._cards.map((card) => _buildCardItem(card)).toList(),
                      ],
                    ),
                  ),
                ),

                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: ElevatedButton(
                      onPressed: _processPayment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFA35C7A),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Bayar',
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

  Widget _buildSummaryRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white70,
              fontSize: isBold ? 16 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: isBold ? 16 : 14,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardItem(Map<String, dynamic> card) {
    final cardId = card['id'] as int;
    final isSelected = _selectedCardId == cardId;
    final isDefault = card['is_default'] == 1;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCardId = cardId;
        });
      },
      onLongPress: () => _navigateToEditCardScreen(card),

      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF2C2939),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFFA35C7A) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isSelected ? const Color(0xFFA35C7A) : Colors.white38,
            ),
            const SizedBox(width: 12),
            Icon(
              _getCardIcon(card['card_type']),
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        card['card_holder'] ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFA35C7A),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Default',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _maskCardNumber(card['card_number'] ?? ''),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            
            IconButton(
              icon: const Icon(Icons.delete, color: Color(0xFFA35C7A)),
              onPressed: () => _confirmDeleteCard(cardId),
            ),
            
          ],
        ),
      ),
    );
  }

  IconData _getCardIcon(String? cardType) {
    switch (cardType?.toLowerCase()) {
      case 'visa':
        return Icons.credit_card;
      case 'mastercard':
        return Icons.credit_card;
      default:
        return Icons.credit_card;
    }
  }
}