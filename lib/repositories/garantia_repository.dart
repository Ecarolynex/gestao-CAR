import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/services/oficina_contexto.dart';
import '../models/garantia.dart';
import 'servico_repository.dart';
import 'veiculo_repository.dart';

class GarantiaRepository {
  final _colecao = OficinaContexto.colecao('garantias');
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ServicoRepository _servicoRepository = ServicoRepository();

  /// Cria uma referência de documento com ID novo, sem gravar nada ainda —
  /// usado para incluir a garantia dentro de uma gravação em lote (batch)
  /// junto com o atendimento, numa única viagem ao servidor.
  DocumentReference<Map<String, dynamic>> novaReferencia() => _colecao.doc();

  Future<String> inserir(Garantia garantia) async {
    final doc = await _colecao.add(garantia.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizar(Garantia garantia) async {
    await _colecao.doc(garantia.id).update(garantia.toFirestoreMap());
  }

  Future<void> excluir(String id) async {
    await _colecao.doc(id).delete();
  }

  /// Lista todas as garantias. As que já têm descrição do veículo/serviço
  /// gravada (o caso normal) são lidas direto, sem nenhuma consulta extra.
  /// Registros antigos sem esses campos são decorados na hora e gravados
  /// de volta, para a próxima leitura já vir pronta.
  Future<List<Garantia>> listarTodas() async {
    final snapshot = await _colecao.get();
    final garantias = snapshot.docs.map((doc) => Garantia.fromFirestore(doc)).toList();

    final resultado = <Garantia>[];
    for (final g in garantias) {
      resultado.add(g.precisaDecoracaoLegado ? await _decorarLegadoEGravar(g) : g);
    }

    resultado.sort((a, b) => a.dataVencimento.compareTo(b.dataVencimento));
    return resultado;
  }

  Future<List<Garantia>> listarPorVeiculo(String veiculoId) async {
    final todas = await listarTodas();
    return todas.where((g) => g.veiculoId == veiculoId).toList();
  }

  Future<int> contarTotal() async {
    final snapshot = await _colecao.get();
    return snapshot.docs.length;
  }

  /// Conta as garantias que ainda estão em vigor (não vencidas) — inclui
  /// tanto as "ativa" quanto as "próxima de vencer" (até 30 dias), já que
  /// as duas ainda são válidas para o cliente. Antes contava só "ativa",
  /// então uma garantia a menos de 30 dias do vencimento desaparecia do
  /// card do dashboard mesmo continuando válida.
  Future<int> contarAtivas() async {
    final todas = await listarTodas();
    return todas.where((g) => g.status != StatusGarantia.vencida).length;
  }

  Future<Garantia> _decorarLegadoEGravar(Garantia g) async {
    final veiculo = await _veiculoRepository.buscarPorId(g.veiculoId);
    final servico = await _servicoRepository.buscarPorId(g.servicoId);

    final decorada = g.copyComDadosRelacionados(
      veiculoDescricao:
          veiculo != null ? '${veiculo.placa} - ${veiculo.marca} ${veiculo.modelo}' : '',
      servicoNome: servico?.nome ?? '',
    );

    await _colecao.doc(g.id).update(decorada.toFirestoreMapAgregados());
    return decorada;
  }
}
