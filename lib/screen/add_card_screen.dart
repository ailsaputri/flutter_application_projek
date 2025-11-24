import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../utils/encryption_helper.dart';

class AddCardScreen extends StatefulWidget {
  final int userId;
  final Map<String, dynamic>? cardToEdit;

  const AddCardScreen({
    Key? key,
    required this.userId,
    this.cardToEdit,
  }) : super(key: key);

  @override
  State<AddCardScreen> createState() => _AddCardScreenState();
}

class _AddCardScreenState extends State<AddCardScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _cvvController = TextEditingController();
  
  String _selectedCardType = 'Visa';
  bool _isLoading = false;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    if (widget.cardToEdit != null) {
      _isEditMode = true;
      _fillFormForEdit();
    }
  }

  void _fillFormForEdit() {
    final card = widget.cardToEdit!;
    
    _cardNumberController.text = card['card_number'];
    _cardHolderController.text = card['card_holder'];
    _expiryDateController.text = card['expiry_date'];
    
    _cvvController.text = ''; 
    
    _selectedCardType = card['card_type'] ?? 'Visa';
    
    _cardNumberController.text = _CardNumberFormatter().formatEditUpdate(
      const TextEditingValue(text: ''), 
      TextEditingValue(text: card['card_number']),
    ).text;
    
    _expiryDateController.text = _ExpiryDateFormatter().formatEditUpdate(
      const TextEditingValue(text: ''), 
      TextEditingValue(text: card['expiry_date'].replaceAll('/', '')),
    ).text;
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _expiryDateController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  String? _validateCardNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Wajib diisi';
    }
    String cleanValue = value.replaceAll(' ', '');
    if (cleanValue.length < 13 || cleanValue.length > 19) {
      return 'Nomor kartu tidak valid';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(cleanValue)) {
      return 'Hanya angka yang diperbolehkan';
    }
    return null;
  }

  String? _validateCardHolder(String? value) {
    if (value == null || value.isEmpty) {
      return 'Wajib diisi';
    }
    if (value.length < 3) {
      return 'Nama terlalu pendek';
    }
    return null;
  }

  String? _validateExpiryDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Wajib diisi';
    }
    if (!RegExp(r'^(0[1-9]|1[0-2])\/([0-9]{2})$').hasMatch(value)) {
      return 'Format salah (MM/YY)';
    }
    
    final parts = value.split('/');
    final month = int.parse(parts[0]);
    final year = int.parse('20${parts[1]}');
    final now = DateTime.now();
    final expiryDate = DateTime(year, month + 1, 0); 
    
    if (expiryDate.isBefore(DateTime(now.year, now.month))) {
      return 'Kartu sudah kadaluarsa';
    }
    
    return null;
  }

  String? _validateCVV(String? value) {
    if (value == null || value.isEmpty) {
      if (!_isEditMode) return 'Wajib diisi'; 
      return null;
    }
    
    String cleanValue = value.trim();
    if (cleanValue.isNotEmpty && (cleanValue.length < 3 || cleanValue.length > 4)) {
      return 'CVV tidak valid';
    }
    if (cleanValue.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(cleanValue)) {
      return 'Hanya angka yang diperbolehkan';
    }
    return null;
  }

  Future<void> _saveCard() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    
    final cleanCardNumber = _cardNumberController.text.replaceAll(' ', '');
    
    final cardData = <String, dynamic>{
        'card_number': cleanCardNumber, 
        'card_holder': _cardHolderController.text.trim(),
        'expiry_date': _expiryDateController.text,
        'card_type': _selectedCardType,
        'is_default': 0, 
    };
    
    if (_cvvController.text.isNotEmpty) {
        cardData['cvv'] = EncryptionHelper.encryptCVV(_cvvController.text);
    } else if (!_isEditMode) {
        cardData['cvv'] = EncryptionHelper.encryptCVV('');
    }
    

    try {
      int id = -1;
      if (_isEditMode) {
        id = widget.cardToEdit!['id'] as int;
        await DatabaseHelper.instance.updateCard(id, cardData); 
      } else {
        cardData['user_id'] = widget.userId; 
        id = await DatabaseHelper.instance.insertCard(cardData);
      }

      if (mounted && id > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kartu berhasil ${_isEditMode ? 'diperbarui' : 'ditambahkan'}')),
        );
        Navigator.pop(context, true); 
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan kartu: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
        title: Text(
          _isEditMode ? 'Edit Kartu' : 'Tambah Kartu',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    
              const Text(
                'Tipe Kartu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildCardTypeChip('Visa'),
                  const SizedBox(width: 12),
                  _buildCardTypeChip('Mastercard'),
                ],
              ),
              const SizedBox(height: 24),

              const Text(
                'Nomor Kartu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cardNumberController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: '1234 5678 9012 3456',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF2C2939),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.credit_card, color: Colors.white38),
                  errorStyle: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                  ),
                  errorMaxLines: 2,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(19),
                  _CardNumberFormatter(),
                ],
                validator: _validateCardNumber,
              ),
              const SizedBox(height: 20),

              const Text(
                'Nama Pemegang Kartu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cardHolderController,
                style: const TextStyle(color: Colors.white),
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Nama Sesuai Kartu',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF2C2939),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.person, color: Colors.white38),
                  errorStyle: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 11,
                  ),
                  errorMaxLines: 2,
                ),
                validator: _validateCardHolder,
              ),
              const SizedBox(height: 20),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Berlaku Hingga',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _expiryDateController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'MM/YY',
                            hintStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: const Color(0xFF2C2939),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            errorStyle: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 11,
                            ),
                            errorMaxLines: 2,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                            _ExpiryDateFormatter(),
                          ],
                          validator: _validateExpiryDate,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CVV',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _cvvController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          obscuringCharacter: '•',
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: '123',
                            hintStyle: const TextStyle(color: Colors.white38),
                            filled: true,
                            fillColor: const Color(0xFF2C2939),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            errorStyle: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 11,
                            ),
                            errorMaxLines: 2,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          validator: _validateCVV,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 100), 
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _saveCard,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA35C7A),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      _isEditMode ? 'Perbarui Kartu' : 'Simpan Kartu',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardTypeChip(String type) {
    final isSelected = _selectedCardType == type; 
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCardType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFA35C7A) : const Color(0xFF2C2939),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFA35C7A) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Text(
          type,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();

    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(text[i]);
    }

    final string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

class _ExpiryDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll('/', '');

    if (text.length >= 2) {
      final month = text.substring(0, 2);
      final year = text.substring(2);
      final formatted = '$month/${year.length > 2 ? year.substring(0, 2) : year}';

      return newValue.copyWith(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }

    return newValue;
  }
}