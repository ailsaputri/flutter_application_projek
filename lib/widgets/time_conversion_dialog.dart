import 'package:flutter/material.dart';

class TimeZoneOption {
  final String name;
  final Duration offset;

  const TimeZoneOption(this.name, this.offset);
}

class TimeConversionDialog extends StatefulWidget {
  final String selectedTime;

  const TimeConversionDialog({
    Key? key,
    required this.selectedTime,
  }) : super(key: key);

  @override
  State<TimeConversionDialog> createState() => _TimeConversionDialogState();
}

class _TimeConversionDialogState extends State<TimeConversionDialog> {
  final List<TimeZoneOption> _timeZones = [
    TimeZoneOption('WIB', Duration(hours: 7)),
    TimeZoneOption('WITA', Duration(hours: 8)),
    TimeZoneOption('WIT', Duration(hours: 9)),
    TimeZoneOption('London', Duration(hours: 0)),
  ];

  late TextEditingController _timeController;
  late TimeOfDay _selectedTime;
  String _selectedZone = 'WIB';
  String _lastValue = '';

  @override
  void initState() {
    super.initState();
   
    final timeParts = widget.selectedTime.split(':');
    _selectedTime = TimeOfDay(
      hour: int.parse(timeParts[0]),
      minute: int.parse(timeParts[1]),
    );
    _timeController = TextEditingController(text: widget.selectedTime);
    _lastValue = widget.selectedTime;
  }

  @override
  void dispose() {
    _timeController.dispose();
    super.dispose();
  }

  Duration _offsetOf(String zone) {
    return _timeZones.firstWhere((z) => z.name == zone).offset;
  }

  String convertTime(String sourceZone, String targetZone, String time) {
    if (!time.contains(':')) return 'Invalid format. Use HH:mm';
    final parts = time.split(':');
    if (parts.length < 2) return 'Invalid format. Use HH:mm';

    final hour = int.tryParse(parts[0].trim());
    final minute = int.tryParse(parts[1].trim());
    if (hour == null || minute == null) return 'Invalid time numbers';
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return 'Time out of range';

    
    final src = _offsetOf(sourceZone).inMinutes;
    final tgt = _offsetOf(targetZone).inMinutes;
    final totalSrcMinutes = hour * 60 + minute;
    final utcMinutes = totalSrcMinutes - src;
    int targetMinutes = utcMinutes + tgt;
    
    targetMinutes = ((targetMinutes % 1440) + 1440) % 1440;
    final hh = (targetMinutes ~/ 60).toString().padLeft(2, '0');
    final mm = (targetMinutes % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }


  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _timeController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF2B273B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Konversi Waktu',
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
                    controller: _timeController,
                    style: const TextStyle(color: Colors.white),
                    onChanged: (value) {
                     
                      final isDeleting = value.length < _lastValue.length;

                     
                      if (!isDeleting) {
                        final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
                        String formatted;
                        if (digits.isEmpty) {
                          formatted = '';
                        } else if (digits.length == 1) {
                          formatted = digits;
                        } else if (digits.length == 2) {
                          formatted = '${digits.substring(0, 2)}:';
                        } else {
                          final mm = digits.length >= 4 ? digits.substring(2, 4) : digits.substring(2);
                          formatted = '${digits.substring(0, 2)}:${mm}';
                        }

                        if (formatted.length > 5) {
                          formatted = formatted.substring(0, 5);
                        }

                        if (formatted != value) {
                          _timeController.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(offset: formatted.length),
                          );
                        }

                        
                        final regex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
                        if (regex.hasMatch(formatted)) {
                          final timeParts = formatted.split(':');
                          _selectedTime = TimeOfDay(
                            hour: int.parse(timeParts[0]),
                            minute: int.parse(timeParts[1]),
                          );
                          setState(() {});
                        }
                      } else {
                       
                        if (value.length > 5) {
                          final cut = value.substring(0, 5);
                          _timeController.value = TextEditingValue(
                            text: cut,
                            selection: TextSelection.collapsed(offset: cut.length),
                          );
                        }
                      }

                      _lastValue = _timeController.text;
                    },
                    decoration: InputDecoration(
                      hintText: '00:00',
                      hintStyle: const TextStyle(color: Colors.grey),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.access_time, color: Colors.grey),
                        onPressed: _selectTime,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Colors.grey),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFA35C7A)),
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    value: _selectedZone,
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
                      isDense: true,
                    ),
                    isExpanded: true,
                    items: _timeZones.map((zone) {
                      return DropdownMenuItem(
                        value: zone.name,
                        child: Text(
                          zone.name,
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        
                        final converted = convertTime(
                          _selectedZone,
                          value,
                          _timeController.text,
                        );
                        setState(() {
                          _selectedZone = value;
                          if (!converted.startsWith('Invalid') && !converted.contains('range')) {
                            _timeController.text = converted;
                            _lastValue = converted;
                          }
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
                    'time': _timeController.text,
                    'zone': _selectedZone,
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
      ),
    );
  }
}