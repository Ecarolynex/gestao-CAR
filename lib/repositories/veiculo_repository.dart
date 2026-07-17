import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/veiculo.dart';

class VeiculoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<int> inserir(Veiculo veiculo) async {
    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tabelaVeiculos, veiculo.toMap());
  }

  Future<int> atualizar(Veiculo veiculo) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tabelaVeiculos,
      veiculo.toMap(),
      where: 'id = ?',
      whereArgs: [veiculo.id],
    );
  }

  Future<int> excluir(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tabelaVeiculos,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Veiculo?> buscarPorId(int id) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaVeiculos,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (resultado.isEmpty) return null;
    return Veiculo.fromMap(resultado.first);
  }

  Future<List<Veiculo>> listarTodos() async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaVeiculos,
      orderBy: 'placa ASC',
    );
    return resultado.map((map) => Veiculo.fromMap(map)).toList();
  }

  Future<List<Veiculo>> listarPorCliente(int clienteId) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaVeiculos,
      where: 'cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'placa ASC',
    );
    return resultado.map((map) => Veiculo.fromMap(map)).toList();
  }

  Future<List<Veiculo>> pesquisar(String termo) async {
    final db = await _dbHelper.database;
    final resultado = await db.query(
      DatabaseHelper.tabelaVeiculos,
      where: 'placa LIKE ? OR marca LIKE ? OR modelo LIKE ?',
      whereArgs: ['%$termo%', '%$termo%', '%$termo%'],
      orderBy: 'placa ASC',
    );
    return resultado.map((map) => Veiculo.fromMap(map)).toList();
  }

  Future<int> contarTotal() async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery(
      'SELECT COUNT(*) as total FROM ${DatabaseHelper.tabelaVeiculos}',
    );
    return Sqflite.firstIntValue(resultado) ?? 0;
  }
}
