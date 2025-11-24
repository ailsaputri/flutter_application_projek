import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../utils/encryption_helper.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('flixgo.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email TEXT,
            username TEXT UNIQUE,
            password TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS cards (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            card_number TEXT NOT NULL,
            card_holder TEXT NOT NULL,
            expiry_date TEXT NOT NULL,
            cvv TEXT NOT NULL,
            card_type TEXT,
            is_default INTEGER DEFAULT 0,
            created_at TEXT,
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS bookings (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            movie_title TEXT NOT NULL,
            cinema TEXT NOT NULL,
            date_time TEXT NOT NULL,
            seats TEXT NOT NULL,
            total_price REAL NOT NULL,
            currency TEXT,
            card_id INTEGER,
            payment_method TEXT,
            booking_code TEXT NOT NULL,
            created_at TEXT,
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
            FOREIGN KEY (card_id) REFERENCES cards (id) ON DELETE SET NULL
          )
        ''');
        
      },
      onOpen: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');

        final cardCols = await db.rawQuery("PRAGMA table_info(cards)");
        final cardColNames = cardCols.map((c) => c['name'] as String).toSet();
        if (!cardColNames.contains('is_default')) {
          await db.execute('ALTER TABLE cards ADD COLUMN is_default INTEGER DEFAULT 0');
        }
        if (!cardColNames.contains('created_at')) {
          await db.execute('ALTER TABLE cards ADD COLUMN created_at TEXT');
        }

        final bookingCols = await db.rawQuery("PRAGMA table_info(bookings)");
        final bookingColNames = bookingCols.map((c) => c['name'] as String).toSet();
        if (!bookingColNames.contains('currency')) {
          await db.execute('ALTER TABLE bookings ADD COLUMN currency TEXT');
        }

        final userCols = await db.rawQuery("PRAGMA table_info(users)");
        final userColNames = userCols.map((c) => c['name'] as String).toSet();
        if (!userColNames.contains('profile_photo')) {
          await db.execute('ALTER TABLE users ADD COLUMN profile_photo TEXT');
        }
      }
    );
  }

  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await instance.database;
    
    if (user.containsKey('password')) {
      user['password'] = EncryptionHelper.encryptPassword(user['password']);
    }
    
    return await db.insert('users', user);
  }

  Future<Map<String, dynamic>?> loginUser(
      String username, String password) async {
    final db = await instance.database;
    
    final encryptedPassword = EncryptionHelper.encryptPassword(password);
    
    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, encryptedPassword],
      limit: 1,
    );
    
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getUserById(int userId) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<int> updateUser(int userId, Map<String, dynamic> updates) async {
    final db = await database;
    return await db.update(
      'users',
      updates,
      where: 'id = ?',
      whereArgs: [userId],
    );
  }
  
  Future<int> insertCard(Map<String, dynamic> card) async {
    final db = await database;
    card['created_at'] = DateTime.now().toIso8601String();
    return await db.insert('cards', card);
  }

  Future<List<Map<String, dynamic>>> getCardsByUserId(int userId) async {
    final db = await database;
    return await db.query(
      'cards',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_default DESC, created_at DESC',
    );
  }

  Future<void> setDefaultCard(int cardId, int userId) async {
    final db = await database;
    await db.update(
      'cards',
      {'is_default': 0},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    await db.update(
      'cards',
      {'is_default': 1},
      where: 'id = ?',
      whereArgs: [cardId],
    );
  }

  Future<int> deleteCard(int cardId, int userId) async {
    final db = await database;
    return await db.delete(
      'cards',
      where: 'id = ? AND user_id = ?',
      whereArgs: [cardId, userId],
    );
  }

  Future<int> updateCard(int id, Map<String, dynamic> card) async {
  final db = await database;
  
  if (card.containsKey('id')) {
    card.remove('id'); 
  }
  if (card.containsKey('user_id')) {
    card.remove('user_id');
  }

  return await db.update(
    'cards',
    card,
    where: 'id = ?',
    whereArgs: [id],
  );
}
  
  Future<int> insertBooking(Map<String, dynamic> booking) async {
    final db = await database;
    booking['created_at'] = DateTime.now().toIso8601String();
    if (!booking.containsKey('booking_code')) {
      booking['booking_code'] = _generateBookingCode();
    }
    return await db.insert('bookings', booking);
  }

  Future<List<Map<String, dynamic>>> getBookingsByUserId(int userId) async {
    final db = await database;
    return await db.query(
      'bookings',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  Future<Map<String, dynamic>?> getBookingById(int bookingId) async {
    final db = await database;
    final result = await db.query(
      'bookings',
      where: 'id = ?',
      whereArgs: [bookingId],
      limit: 1,
    );
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  String _generateBookingCode() {
    final now = DateTime.now();
    final random = (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    return 'FLX${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}$random';
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
