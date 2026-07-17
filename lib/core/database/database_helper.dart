import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Responsável por criar e fornecer acesso único ao banco SQLite.
/// Camada: DatabaseHelper (SQLite), conforme arquitetura do projeto.
class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  static const String tabelaClientes = 'clientes';
  static const String tabelaVeiculos = 'veiculos';
  static const String tabelaServicos = 'servicos';
  static const String tabelaGarantias = 'garantias';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String path = join(await getDatabasesPath(), 'gestao_car.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tabelaClientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        telefone TEXT NOT NULL,
        email TEXT,
        cpf_cnpj TEXT,
        endereco TEXT,
        observacoes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tabelaVeiculos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_id INTEGER NOT NULL,
        placa TEXT NOT NULL,
        marca TEXT NOT NULL,
        modelo TEXT NOT NULL,
        ano INTEGER NOT NULL,
        cor TEXT,
        quilometragem INTEGER,
        observacoes TEXT,
        FOREIGN KEY (cliente_id) REFERENCES $tabelaClientes (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tabelaServicos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        descricao TEXT,
        valor_padrao REAL NOT NULL DEFAULT 0,
        tempo_estimado_minutos INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE $tabelaGarantias (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        veiculo_id INTEGER NOT NULL,
        servico_id INTEGER NOT NULL,
        descricao TEXT NOT NULL,
        data_inicio TEXT NOT NULL,
        prazo_validade_dias INTEGER NOT NULL,
        data_vencimento TEXT NOT NULL,
        FOREIGN KEY (veiculo_id) REFERENCES $tabelaVeiculos (id) ON DELETE CASCADE,
        FOREIGN KEY (servico_id) REFERENCES $tabelaServicos (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
