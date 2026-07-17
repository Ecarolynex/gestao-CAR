import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/servico.dart';

class ServicoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> inserir(Servico servico) async {
    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tabelaServicos, servico.toMap());
  }

  Future<int> atualizar(Servico servico) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tabelaServicos,
      servico.toMap(),
      where: 'id = ?',
      whereArgs: [servico.id],
    );
  }

  Future<int> excluir(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tabelaServicos,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Servico?> buscarPorId(int id) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaServicos,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (resultado.isEmpty) return null;
    return Servico.fromMap(resultado.first);
  }

  Future<List<Servico>> listarTodos() async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaServicos,
      orderBy: 'nome COLLATE NOCASE ASC',
    );
    return resultado.map((map) => Servico.fromMap(map)).toList();
  }

  Future<List<Servico>> pesquisar(String termo) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaServicos,
      where: 'nome LIKE ?',
      whereArgs: ['%$termo%'],
      orderBy: 'nome COLLATE NOCASE ASC',
    );
    return resultado.map((map) => Servico.fromMap(map)).toList();
  }

  Future<int> contarTotal() async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery(
      'SELECT COUNT(*) as total FROM ${DatabaseHelper.tabelaServicos}',
    );
    return Sqflite.firstIntValue(resultado) ?? 0;
  }
}
