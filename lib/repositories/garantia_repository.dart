import 'package:sqflite/sqflite.dart';

import '../core/database/database_helper.dart';
import '../models/garantia.dart';

class GarantiaRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // JOIN usado em todas as consultas de listagem para trazer placa/modelo
  // do veículo e o nome do serviço, sem precisar de consultas extras.
  static const String _selectComJoin = '''
    SELECT
      g.id AS id,
      g.veiculo_id AS veiculo_id,
      g.servico_id AS servico_id,
      g.descricao AS descricao,
      g.data_inicio AS data_inicio,
      g.prazo_validade_dias AS prazo_validade_dias,
      g.data_vencimento AS data_vencimento,
      (v.placa || ' - ' || v.marca || ' ' || v.modelo) AS veiculo_descricao,
      s.nome AS servico_nome
    FROM garantias g
    INNER JOIN veiculos v ON v.id = g.veiculo_id
    INNER JOIN servicos s ON s.id = g.servico_id
  ''';

  Future<int> inserir(Garantia garantia) async {
    final db = await _dbHelper.database;
    return db.insert(DatabaseHelper.tabelaGarantias, garantia.toMap());
  }

  Future<int> atualizar(Garantia garantia) async {
    final db = await _dbHelper.database;
    return db.update(
      DatabaseHelper.tabelaGarantias,
      garantia.toMap(),
      where: 'id = ?',
      whereArgs: [garantia.id],
    );
  }

  Future<int> excluir(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      DatabaseHelper.tabelaGarantias,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Garantia>> listarTodas() async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery('$_selectComJoin ORDER BY g.data_vencimento ASC');
    return resultado.map((map) => Garantia.fromMap(map)).toList();
  }

  Future<List<Garantia>> listarPorVeiculo(int veiculoId) async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery(
      '$_selectComJoin WHERE g.veiculo_id = ? ORDER BY g.data_vencimento ASC',
      [veiculoId],
    );
    return resultado.map((map) => Garantia.fromMap(map)).toList();
  }

  Future<int> contarTotal() async {
    final db = await _dbHelper.database;
    final resultado = await db.rawQuery(
      'SELECT COUNT(*) as total FROM ${DatabaseHelper.tabelaGarantias}',
    );
    return Sqflite.firstIntValue(resultado) ?? 0;
  }

  /// Conta quantas garantias estão com status "ativa" (vencimento > 30 dias).
  /// O cálculo de status é feito em Dart (via Garantia.status) pois depende
  /// da data atual no momento da consulta.
  Future<int> contarAtivas() async {
    final todas = await listarTodas();
    return todas.where((g) => g.status == StatusGarantia.ativa).length;
  }
}
