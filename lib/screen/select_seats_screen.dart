import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/seat_grid.dart';
import '../services/cinema_service.dart';
import 'map_bottomsheet.dart';
import '../widgets/booking_summary_sheet.dart';

class SelectSeatsScreen extends StatefulWidget {
  final int movieId;
  final String? movieTitle;

  const SelectSeatsScreen({
    super.key,
    required this.movieId,
    this.movieTitle,
  });

  @override
  State<SelectSeatsScreen> createState() => _SelectSeatsScreenState();
}

class _SelectSeatsScreenState extends State<SelectSeatsScreen> {
  int selectedDate = 1;
  int selectedTime = 2;
  String cinemaName = "Izinkan lokasi";
  String cinemaAddress = "untuk menampilkan bioskop terdekat";
  bool _isLoadingCinema = false;
  List<String> _selectedSeats = [];
  String _userTimezone = 'WIB'; 
  String _cinemaTimezone = 'WIB';

  @override
  void initState() {
    super.initState();
    _checkAndRequestLocationPermission();
    _detectUserTimezone();
    _generateDateOptions();
  }

  void _generateDateOptions({int daysCount = 7}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dateOptions = List.generate(
      daysCount,
      (i) => today.add(Duration(days: i)),
    );
  }

  String _weekdayAbbrev(DateTime d) {
    switch (d.weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return '';
    }
  }

  String _dateLabel(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd-$mm';
  }

  
  Future<void> _detectUserTimezone() async {
    try {
      final permission = await Permission.location.status;
      if (!permission.isGranted) {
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
          _userTimezone = timezone;
        });
      }
    } catch (e) {
     
      debugPrint('Error detecting timezone: $e');
    }
  }

  Future<void> _checkAndRequestLocationPermission() async {
    final prefs = await SharedPreferences.getInstance();
    final hasAskedBefore = prefs.getBool('location_permission_asked') ?? false;

    if (!hasAskedBefore) {
     
      await _requestLocationPermission();
      await prefs.setBool('location_permission_asked', true);
    } else {
     
      final status = await Permission.location.status;
      if (status.isGranted) {
        await _loadNearestCinema();
      }
    }
  }

  Future<void> _loadNearestCinema() async {
    setState(() => _isLoadingCinema = true);

    try {
     
      final position = await CinemaService.getCurrentPosition();
      
      final cinemas = await CinemaService.fetchNearbyCinemas(
        centerLat: position.latitude,
        centerLng: position.longitude,
        radius: 50000,
        limit: 1,
      );

      if (cinemas.isNotEmpty && mounted) {
        final nearest = cinemas.first;
        final distanceKm = (nearest.distanceMeters / 1000).toStringAsFixed(1);
        
        setState(() {
          cinemaName = nearest.name;
          cinemaAddress = nearest.address.isNotEmpty 
              ? '${nearest.address} (~$distanceKm km)' 
              : '~$distanceKm km dari lokasi Anda';
          _cinemaTimezone = _tzFromLongitude(position.longitude);
        });
      } else if (mounted) {
        setState(() {
          cinemaName = "Tidak ada bioskop terdekat";
          cinemaAddress = "dalam radius 50 km";
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          cinemaName = "Gagal mendapatkan lokasi";
          cinemaAddress = "Silakan coba lagi";
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingCinema = false);
      }
    }
  }

  Future<void> _requestLocationPermission() async {
    final status = await Permission.location.request();

    if (status.isGranted) {
    
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin lokasi diberikan')),
        );
        await _loadNearestCinema();
      }
    } else if (status.isDenied) {
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin lokasi ditolak')),
        );
      }
    } else if (status.isPermanentlyDenied) {
      if (mounted) {
        _showPermissionDialog();
      }
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Izin Lokasi Diperlukan'),
        content: const Text(
          'Aplikasi memerlukan izin lokasi untuk menampilkan bioskop terdekat. '
          'Silakan aktifkan izin lokasi di pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  void updateCinema(String name, String address, double lat, double lng) {
    setState(() {
      cinemaName = name;
      cinemaAddress = address;
      _cinemaTimezone = _tzFromLongitude(lng);
    });
  }

  String _tzFromLongitude(double longitude) {
    if (longitude < 120) return 'WIB';
    if (longitude < 135) return 'WITA';
    return 'WIT';
  }

  List<DateTime> _dateOptions = [];
  final List<String> times = ["08:00", "10:00", "12:00", "14:00"];

  DateTime _parseSelectedDate() {
    if (_dateOptions.isEmpty) return DateTime.now();
    final idx = selectedDate.clamp(0, _dateOptions.length - 1);
    return _dateOptions[idx];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1A29),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.movieTitle ?? "Select Seats",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1C1A29),
        elevation: 0,
      ),
      body: Column(
        children: [
          
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                      Expanded(
                        child: _isLoadingCinema
                            ? const Row(
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Mencari bioskop terdekat...',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cinemaName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on_outlined,
                                        size: 16,
                                        color: Colors.white60,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          cinemaAddress,
                                          style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 14,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                      TextButton(
                        onPressed: () => showModalBottomSheet(
                          context: context,
                          backgroundColor: const Color(0xFF1B1725),
                          isScrollControlled: true,
                          builder: (_) =>
                              MapBottomSheet(onCinemaSelected: updateCinema),
                        ),
                        child: const Text(
                          "Change",
                          style: TextStyle(
                            color: Color(0xFFA35C7A),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

               
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Date",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(_dateOptions.length, (i) {
                            final isSelected = selectedDate == i;
                            final d = _dateOptions[i];
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: GestureDetector(
                                onTap: () => setState(() => selectedDate = i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFA35C7A)
                                        : const Color(0xFF2C2939),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _weekdayAbbrev(d),
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.white70,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _dateLabel(d),
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.white60,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            "Time",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFA35C7A).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: const Color(0xFFA35C7A),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              _userTimezone,
                              style: const TextStyle(
                                color: Color(0xFFA35C7A),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(times.length, (i) {
                            final isSelected = selectedTime == i;
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: GestureDetector(
                                onTap: () => setState(() => selectedTime = i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFA35C7A)
                                        : const Color(0xFF2C2939),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    times[i],
                                    style: TextStyle(
                                      color:
                                          isSelected ? Colors.white : Colors.white70,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withOpacity(0.5),
                          Colors.transparent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    "Screen",
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

               
                SeatGrid(
                  onSelectionChanged: (seats) {
                    setState(() => _selectedSeats = seats);
                  },
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),

        
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1A29),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA35C7A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: () {
                
                final hasLocation = cinemaName != "Izinkan lokasi";
                if (!hasLocation) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih lokasi bioskop terlebih dahulu'),
                      backgroundColor: Color(0xFFA35C7A),
                    ),
                  );
                  return;
                }

                if (_selectedSeats.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pilih minimal 1 kursi'),
                    ),
                  );
                  return;
                }

                final selDate = _parseSelectedDate();
                final selTime = times[selectedTime];

                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: const Color(0xFF1C1A29),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  builder: (ctx) => Padding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(ctx).viewInsets.bottom,
                    ),
                    child: BookingSummarySheet(
                      selectedSeats: _selectedSeats,
                      selectedDate: selDate,
                      selectedTime: selTime,
                      pricePerSeat: 30000,
                      movieTitle: widget.movieTitle,
                      cinema: cinemaName,
                      cinemaTimezone: _cinemaTimezone,
                    ),
                  ),
                );
              },
              child: const Text(
                "Beli Tiket",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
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
