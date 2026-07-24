import '../core/services/oficina_contexto.dart';
import '../models/servico.dart';

class ServicoRepository {
  final _colecao = OficinaContexto.colecao('servicos');

  Future<String> inserir(Servico servico) async {
    final doc = await _colecao.add(servico.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizar(Servico servico) async {
    await _colecao.doc(servico.id).update(servico.toFirestoreMap());
  }

  Future<void> excluir(String id) async {
    await _colecao.doc(id).delete();
  }

  Future<Servico?> buscarPorId(String id) async {
    final doc = await _colecao.doc(id).get();
    if (!doc.exists) return null;
    return Servico.fromFirestore(doc);
  }

  Future<List<Servico>> listarTodos() async {
    final snapshot = await _colecao.get();
    final lista = snapshot.docs.map((doc) => Servico.fromFirestore(doc)).toList();
    lista.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return lista;
  }

  Future<List<Servico>> pesquisar(String termo) async {
    final todos = await listarTodos();
    final termoBusca = termo.toLowerCase();
    return todos.where((s) => s.nome.toLowerCase().contains(termoBusca)).toList();
  }

  Future<int> contarTotal() async {
    final snapshot = await _colecao.get();
    return snapshot.docs.length;
  }
}
