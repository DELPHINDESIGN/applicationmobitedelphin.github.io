
import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/user.dart';
import '../models/message.dart';

class DatabaseService {
  static Database? _db;
  static Future<DatabaseService> init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'local_messenger_ddg.db');
    _db = await openDatabase(path, version:1, onCreate: (db, v) async {
      await db.execute('CREATE TABLE users(id TEXT PRIMARY KEY, name TEXT, status TEXT, avatarPath TEXT)');
      await db.execute('CREATE TABLE messages(id TEXT PRIMARY KEY, fromId TEXT, toId TEXT, text TEXT, timestamp INTEGER, edited INTEGER)');
    });
    return DatabaseService();
  }

  Future<void> saveUser(UserProfile u) async {
    await _db!.insert('users', u.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<UserProfile>> allUsers() async {
    final rows = await _db!.query('users');
    return rows.map((r) => UserProfile.fromMap(r)).toList();
  }

  Future<void> saveMessage(Message m) async {
    await _db!.insert('messages', m.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Message>> messagesBetween(String a, String b) async {
    final rows = await _db!.query('messages',
      where: "(fromId=? AND toId=?) OR (fromId=? AND toId=?)",
      whereArgs: [a,b,b,a],
      orderBy: 'timestamp ASC');
    return rows.map((r)=>Message.fromMap(r)).toList();
  }

  Future<List<Message>> allMessages() async {
    final rows = await _db!.query('messages', orderBy: 'timestamp DESC');
    return rows.map((r)=>Message.fromMap(r)).toList();
  }

  Future<void> deleteMessage(String id) async {
    await _db!.delete('messages', where: 'id=?', whereArgs: [id]);
  }
}
