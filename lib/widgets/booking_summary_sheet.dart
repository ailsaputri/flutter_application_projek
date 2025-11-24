import 'package:flutter/material.dart';
import 'time_conversion_dialog.dart';
import 'currency_conversion_dialog.dart';
import '../screen/payment_method_screen.dart';
import '../services/session_manager.dart';
import '../services/currency_rates.dart';
import 'package:geolocator/geolocator.dart';

class BookingSummarySheet extends StatefulWidget {
  final List<String> selectedSeats;
  final DateTime selectedDate;
  final String selectedTime;
  final int pricePerSeat;
  final String? movieTitle;
  final String? cinema;
  final String? cinemaTimezone; 

  const BookingSummarySheet({
    Key? key,
    required this.selectedSeats,
    required this.selectedDate,
    required this.selectedTime,
    required this.pricePerSeat,
    this.movieTitle,
    this.cinema,
    this.cinemaTimezone,
  }) : super(key: key);

  @override
  State<BookingSummarySheet> createState() => _BookingSummarySheetState();
}

class _BookingSummarySheetState extends State<BookingSummarySheet> {
  late String _displayTime;
  String _displayZone = 'WIB';
  String _currency = 'IDR';

  @override
  void initState() {
    super.initState();
    _displayTime = widget.selectedTime;
    _detectUserTimezone();
  }

  int _zoneOffsetHours(String zone) {
    switch (zone.toUpperCase()) {
      case 'WITA':
        return 8;
      case 'WIT':
        return 9;
      case 'WIB':
      default:
        return 7;
    }
  }

  String _applyOffsetToTime(String time, int hourDelta) {
    final parts = time.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final base = DateTime(2000, 1, 1, h, m);
    final shifted = base.add(Duration(hours: hourDelta));
    final hh = shifted.hour.toString().padLeft(2, '0');
    final mm = shifted.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

 
  Future<void> _detectUserTimezone() async {
    try {
     
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied || 
          permission == LocationPermission.deniedForever) {
        
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw Exception('Timeout'),
      );

      
      String timezone;
      if (position.longitude < 120) {
        timezone = 'WIB';
      } else if (position.longitude < 135) {
        timezone = 'WITA';
      } else {
        timezone = 'WIT';
      }

      if (mounted) {
        setState(() {
         
          if (widget.cinemaTimezone != null) {
            final src = _zoneOffsetHours(widget.cinemaTimezone!);
            final dst = _zoneOffsetHours(timezone);
            final delta = dst - src; 
            if (delta != 0) {
              _displayTime = _applyOffsetToTime(_displayTime, delta);
            }
          }
          _displayZone = timezone;
        });
      }
    } catch (e) {
      
      debugPrint('Error detecting timezone: $e');
    }
  }

  String _formatPrice(int price) {
    return 'Rp${price.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},'
    )}';
  }

  String _formatCurrency(int baseIdr, String currency) {
    final amount = CurrencyRates.fromIdr(baseIdr, currency);
    switch (currency) {
      case 'USD':
        return '\$' + _withThousands(amount.toStringAsFixed(2));
      case 'EUR':
        return '€' + _withThousands(amount.toStringAsFixed(2));
      case 'CNY':
        return '¥' + _withThousands(amount.toStringAsFixed(2));
      default:
        return _formatPrice(baseIdr);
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
    return '${intPart}.${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final totalPrice = widget.selectedSeats.length * widget.pricePerSeat;
    String formatDate(DateTime d) {
      const months = [
        'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      final monthName = months[d.month - 1];
      return '${d.day} $monthName';
    }
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF2B273B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Text(
                      'Kursi terpilih',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.selectedSeats.join(', '),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tanggal',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
              Text(
                formatDate(widget.selectedDate),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jam',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
              Row(
                children: [
                  Text(
                    '$_displayTime $_displayZone',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.public,
                      color: Colors.grey,
                      size: 20,
                    ),
                    tooltip: 'Konversi waktu',
                    onPressed: () async {
                      final result = await showDialog<Map<String, String>?>(
                        context: context,
                        builder: (ctx) => TimeConversionDialog(
                          selectedTime: _displayTime,
                        ),
                      );
                      if (result != null && mounted) {
                        setState(() {
                          _displayTime = result['time'] ?? _displayTime;
                          _displayZone = result['zone'] ?? _displayZone;
                        });
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),
              Row(
                children: [
                  Text(
                    _formatCurrency(totalPrice, _currency),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.currency_exchange,
                      color: Colors.grey,
                      size: 20,
                    ),
                    tooltip: 'Konversi mata uang',
                    onPressed: () async {
                      final result = await showDialog<Map<String, String>?>(
                        context: context,
                        builder: (ctx) => CurrencyConversionDialog(
                          currentCurrency: _currency,
                          totalPriceIdr: totalPrice,
                        ),
                      );
                      if (result != null && mounted) {
                        setState(() {
                          _currency = result['currency'] ?? _currency;
                        });
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                
                final userId = await SessionManager.instance.getUserId();
                if (userId == null) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Silakan login terlebih dahulu')),
                  );
                  return;
                }

                final movieTitle = widget.movieTitle ?? 'Film';
                final cinema = widget.cinema ?? 'Bioskop';
                final dateTime = '${formatDate(widget.selectedDate)}, $_displayTime $_displayZone';

                if (!mounted) return;
                Navigator.pop(context); 
                
                
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PaymentMethodScreen(
                      userId: userId,
                      movieTitle: movieTitle,
                      cinema: cinema,
                      dateTime: dateTime,
                      seats: widget.selectedSeats,
                      totalPrice: totalPrice.toDouble(),
                      currency: _currency,
                      displayTotal: CurrencyRates.fromIdr(totalPrice, _currency),
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA35C7A),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Beli Tiket',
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
    );
  }
}