import 'dart:convert';
import 'package:crypto/crypto.dart';

class EncryptionHelper {
 
  static String encryptPassword(String password) {
    final bytes = utf8.encode(password);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  static bool verifyPassword(String inputPassword, String hashedPassword) {
    final inputHash = encryptPassword(inputPassword);
    return inputHash == hashedPassword;
  }

  static String encryptCVV(String cvv) {
    if (cvv.isEmpty) return '';
    final bytes = utf8.encode(cvv);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  static String decryptCVV(String hashedCvv) {
    return '*'; 
  }
}