import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/cliente.dart';

class ClienteRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> inserir(Cliente cliente) async {
    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tabelaClientes, cliente.toMap());
  }

  Future<int> atualizar(Cliente cliente) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tabelaClientes,
      cliente.toMap(),
      where: 'id = ?',
      whereArgs: [cliente.id],
    );
  }

  Future<int> excluir(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tabelaClientes,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Cliente?> buscarPorId(int id) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaClientes,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (resultado.isEmpty) return null;
    return Cliente.fromMap(resultado.first);
  }

  Future<List<Cliente>> listarTodos() async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaClientes,
      orderBy: 'nome COLLATE NOCASE ASC',
    );
    return resultado.map((map) => Cliente.fromMap(map)).toList();
  }

  Future<List<Cliente>> pesquisar(String termo) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaClientes,
      where: 'nome LIKE ? OR telefone LIKE ?',
      whereArgs: ['%$termo%', '%$termo%'],
      orderBy: 'nome COLLATE NOCASE ASC',
    );
    return resultado.map((map) => Cliente.fromMap(map)).toList();
  }

  Future<int> contarTotal() async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery(
      'SELECT COUNT(*) as total FROM ${DatabaseHelper.tabelaClientes}',
    );
    return Sqflite.firstIntValue(resultado) ?? 0;
  }
}
