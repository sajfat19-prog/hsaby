import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'order.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'orders.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (d, v) => d.execute('''
        CREATE TABLE orders(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          type TEXT NOT NULL,
          gov TEXT,
          size TEXT,
          price INTEGER NOT NULL,
          delivery INTEGER NOT NULL,
          print INTEGER NOT NULL,
          result INTEGER NOT NULL,
          note TEXT,
          date TEXT NOT NULL
        )
      '''),
    );
  }

  Future<int> insert(Order o) async =>
      (await db).insert('orders', o.toMap()..remove('id'));

  Future<void> update(Order o) async =>
      (await db).update('orders', o.toMap(), where: 'id = ?', whereArgs: [o.id]);

  Future<void> delete(int id) async =>
      (await db).delete('orders', where: 'id = ?', whereArgs: [id]);

  Future<List<Order>> all() async {
    final rows = await (await db).query('orders', orderBy: 'date DESC');
    return rows.map(Order.fromMap).toList();
  }

  Future<int> total() async {
    final r = await (await db).rawQuery('SELECT SUM(result) AS t FROM orders');
    return (r.first['t'] as int?) ?? 0;
  }
}
