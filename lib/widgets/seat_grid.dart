import 'package:flutter/material.dart';

class SeatGrid extends StatefulWidget {
  final ValueChanged<List<String>>? onSelectionChanged;

  const SeatGrid({super.key, this.onSelectionChanged});

  @override
  State<SeatGrid> createState() => _SeatGridState();
}

class _SeatGridState extends State<SeatGrid> {
  static const int maxSeats = 5; 
  final List<int> colsPerRowPerBlock = [2, 3, 3, 3, 3, 3, 2]; // 7 baris

  late final List<List<int>> leftSeats;
  late final List<List<int>> rightSeats;

  _SeatGridState() {
    leftSeats = List.generate(
      colsPerRowPerBlock.length,
      (r) => List<int>.filled(colsPerRowPerBlock[r], 0),
      growable: false,
    );
    rightSeats = List.generate(
      colsPerRowPerBlock.length,
      (r) => List<int>.filled(colsPerRowPerBlock[r], 0),
      growable: false,
    );

   
    if (leftSeats.length > 1 && leftSeats[1].length > 1) leftSeats[1][1] = 2;
    if (rightSeats.length > 3 && rightSeats[3].isNotEmpty) rightSeats[3][0] = 2;
    if (rightSeats.length > 5 && rightSeats[5].length > 2) rightSeats[5][2] = 2;
  }

  int get selectedSeatsCount {
    int count = 0;
    for (var row in leftSeats) {
      for (var seat in row) {
        if (seat == 1) count++;
      }
    }
    for (var row in rightSeats) {
      for (var seat in row) {
        if (seat == 1) count++;
      }
    }
    return count;
  }

  List<String> _selectedSeatLabels() {
    final labels = <String>[];
    for (int r = 0; r < leftSeats.length; r++) {
      final rowLetter = String.fromCharCode(65 + r); // A, B, ...
      
      for (int c = 0; c < leftSeats[r].length; c++) {
        if (leftSeats[r][c] == 1) {
          final number = c + 1;
          labels.add('$rowLetter$number');
        }
      }
     
      for (int c = 0; c < rightSeats[r].length; c++) {
        if (rightSeats[r][c] == 1) {
          final number = leftSeats[r].length + c + 1;
          labels.add('$rowLetter$number');
        }
      }
    }
    return labels;
  }

  void _notifySelection() {
    final cb = widget.onSelectionChanged;
    if (cb != null) cb(_selectedSeatLabels());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
        
          for (int row = 0; row < colsPerRowPerBlock.length; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                 
                  for (int col = 0; col < leftSeats[row].length; col++)
                    _buildSeatBox(row, col, isLeft: true),

                  
                  const SizedBox(width: 28),

                
                  for (int col = 0; col < rightSeats[row].length; col++)
                    _buildSeatBox(row, col, isLeft: false),
                ],
              ),
            ),
          const SizedBox(height: 20),
       
          if (selectedSeatsCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Kursi dipilih: $selectedSeatsCount/$maxSeats',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFA35C7A),
                ),
              ),
            ),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(const Color(0xFF2C2939), "Available"),
              const SizedBox(width: 20),
              _buildLegendItem(const Color(0xFFA35C7A), "Selected"),
              const SizedBox(width: 20),
              _buildLegendItem(const Color(0xFFE5E5E5), "Booked"),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSeatBox(int row, int col, {required bool isLeft}) {
    final seats = isLeft ? leftSeats : rightSeats;
    final status = seats[row][col];

    return GestureDetector(
      onTap: () {
        if (status == 2) return; 

        
        if (status == 0 && selectedSeatsCount >= maxSeats) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Maksimal 5 kursi per transaksi'),
              duration: Duration(seconds: 2),
              backgroundColor: Color(0xFFA35C7A),
            ),
          );
          return;
        }

        setState(() {
          seats[row][col] = status == 0 ? 1 : 0;
        });
        _notifySelection();
      },
      child: Container(
        width: 32,
        height: 32,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: _getSeatColor(status),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: status == 0 ? Colors.white24 : Colors.transparent,
            width: 1,
          ),
        ),
      ),
    );
  }

  Color _getSeatColor(int status) {
    switch (status) {
      case 1:
        return const Color(0xFFA35C7A); 
      case 2:
        return const Color(0xFFE5E5E5); 
      default:
        return const Color(0xFF2C2939); 
    }
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: color == const Color(0xFF2C2939)
                  ? Colors.white24
                  : Colors.transparent,
              width: 1,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}
