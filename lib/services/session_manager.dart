import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static final SessionManager instance = SessionManager._init();
  SessionManager._init();

 
  static const String _keyIsLoggedIn = 'isLoggedIn';
  static const String _keyUserId = 'userId';
  static const String _keyUsername = 'username';
  static const String _keyEmail = 'email';
  static const String _keyLoginTime = 'loginTime';
  static const String _keyLocationPermissionGranted = 'locationPermissionGranted';

  
  Future<void> saveLoginSession({
    required int userId,
    required String username,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setInt(_keyUserId, userId);
    await prefs.setString(_keyUsername, username);
    if (email != null) {
      await prefs.setString(_keyEmail, email);
    }
    await prefs.setString(_keyLoginTime, DateTime.now().toIso8601String());
    await prefs.setBool(_keyLocationPermissionGranted, false);
  }

  
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  
  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyUserId);
  }


  Future<String?> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUsername);
  }


  Future<String?> getEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyEmail);
  }

 
  Future<DateTime?> getLoginTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timeString = prefs.getString(_keyLoginTime);
    if (timeString != null) {
      return DateTime.parse(timeString);
    }
    return null;
  }

  
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUsername);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyLoginTime);
    await prefs.remove(_keyLocationPermissionGranted);
  }

  
  Future<Map<String, dynamic>?> getSessionData() async {
    final isLogged = await isLoggedIn();
    if (!isLogged) return null;

    return {
      'userId': await getUserId(),
      'username': await getUsername(),
      'email': await getEmail(),
      'loginTime': await getLoginTime(),
    };
  }

  
  Future<bool> isLocationPermissionGrantedInSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLocationPermissionGranted) ?? false;
  }

  
  Future<void> setLocationPermissionGranted(bool granted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLocationPermissionGranted, granted);
  }
}
