import '../core/services/oficina_contexto.dart';
import '../models/veiculo.dart';

class VeiculoRepository {
  final _colecao = OficinaContexto.colecao('veiculos');

  Future<String> inserir(Veiculo veiculo) async {
    final doc = await _colecao.add(veiculo.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizar(Veiculo veiculo) async {
    await _colecao.doc(veiculo.id).update(veiculo.toFirestoreMap());
  }

  Future<void> excluir(String id) async {
    await _colecao.doc(id).delete();
  }

  Future<Veiculo?> buscarPorId(String id) async {
    final doc = await _colecao.doc(id).get();
    if (!doc.exists) return null;
    return Veiculo.fromFirestore(doc);
  }

  Future<List<Veiculo>> listarTodos() async {
    final snapshot = await _colecao.get();
    final lista = snapshot.docs.map((doc) => Veiculo.fromFirestore(doc)).toList();
    lista.sort((a, b) => a.placa.compareTo(b.placa));
    return lista;
  }

  Future<List<Veiculo>> listarPorCliente(String clienteId) async {
    final todos = await listarTodos();
    return todos.where((v) => v.clienteId == clienteId).toList();
  }

  Future<List<Veiculo>> pesquisar(String termo) async {
    final todos = await listarTodos();
    final termoBusca = termo.toLowerCase();
    return todos
        .where((v) =>
            v.placa.toLowerCase().contains(termoBusca) ||
            v.marca.toLowerCase().contains(termoBusca) ||
            v.modelo.toLowerCase().contains(termoBusca))
        .toList();
  }

  Future<int> contarTotal() async {
    final snapshot = await _colecao.get();
    return snapshot.docs.length;
  }
}
