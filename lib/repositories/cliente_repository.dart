import '../core/services/oficina_contexto.dart';
import '../models/cliente.dart';

class ClienteRepository {
  final _colecao = OficinaContexto.colecao('clientes');

  Future<String> inserir(Cliente cliente) async {
    final doc = await _colecao.add(cliente.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizar(Cliente cliente) async {
    await _colecao.doc(cliente.id).update(cliente.toFirestoreMap());
  }

  Future<void> excluir(String id) async {
    await _colecao.doc(id).delete();
  }

  Future<Cliente?> buscarPorId(String id) async {
    final doc = await _colecao.doc(id).get();
    if (!doc.exists) return null;
    return Cliente.fromFirestore(doc);
  }

  Future<List<Cliente>> listarTodos() async {
    final snapshot = await _colecao.get();
    final lista = snapshot.docs.map((doc) => Cliente.fromFirestore(doc)).toList();
    lista.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return lista;
  }

  Future<List<Cliente>> pesquisar(String termo) async {
    final todos = await listarTodos();
    final termoBusca = termo.toLowerCase();
    return todos
        .where((c) => c.nome.toLowerCase().contains(termoBusca) || c.telefone.contains(termo))
        .toList();
  }

  Future<int> contarTotal() async {
    final snapshot = await _colecao.get();
    return snapshot.docs.length;
  }
}
