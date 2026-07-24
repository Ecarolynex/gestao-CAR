import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/services/oficina_contexto.dart';
import '../models/atendimento.dart';
import '../models/item_atendimento.dart';
import 'cliente_repository.dart';
import 'servico_repository.dart';
import 'veiculo_repository.dart';

class AgregadoAtendimentos {
  final int servicos;
  final double faturamento;
  final int garantiasGeradas;

  const AgregadoAtendimentos({
    required this.servicos,
    required this.faturamento,
    required this.garantiasGeradas,
  });
}

class AtendimentoRepository {
  final _colecao = OficinaContexto.colecao('atendimentos');
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ClienteRepository _clienteRepository = ClienteRepository();
  final ServicoRepository _servicoRepository = ServicoRepository();

  CollectionReference<Map<String, dynamic>> _colecaoItens(String atendimentoId) {
    return _colecao.doc(atendimentoId).collection('itens');
  }

  /// Cria uma referência de documento com ID novo, sem gravar nada ainda —
  /// usado para montar operações em lote (batch), onde todas as gravações
  /// (cabeçalho + itens + garantias) acontecem de uma vez só.
  DocumentReference<Map<String, dynamic>> novaReferenciaAtendimento() => _colecao.doc();

  DocumentReference<Map<String, dynamic>> novaReferenciaItem(String atendimentoId) =>
      _colecaoItens(atendimentoId).doc();

  DocumentReference<Map<String, dynamic>> referenciaAtendimento(String atendimentoId) =>
      _colecao.doc(atendimentoId);

  DocumentReference<Map<String, dynamic>> referenciaItem(String atendimentoId, String itemId) =>
      _colecaoItens(atendimentoId).doc(itemId);

  WriteBatch novoBatch() => _colecao.firestore.batch();

  // ---------------------------------------------------------------------
  // Cabeçalho
  // ---------------------------------------------------------------------

  Future<String> inserirCabecalho(Atendimento atendimento) async {
    final doc = await _colecao.add(atendimento.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizarCabecalho(Atendimento atendimento) async {
    await _colecao.doc(atendimento.id).update(atendimento.toFirestoreMap());
  }

  /// Atualiza só os campos agregados (total, resumo, quantidades) sem
  /// mexer no resto do documento. Usado depois de inserir os itens.
  Future<void> atualizarAgregados(String atendimentoId, Atendimento comAgregados) async {
    await _colecao.doc(atendimentoId).update(comAgregados.toFirestoreMapAgregados());
  }

  Future<void> excluir(String id) async {
    final itens = await _colecaoItens(id).get();
    for (final doc in itens.docs) {
      await doc.reference.delete();
    }
    await _colecao.doc(id).delete();
  }

  Future<Atendimento?> buscarPorId(String id) async {
    final doc = await _colecao.doc(id).get();
    if (!doc.exists) return null;
    return Atendimento.fromFirestore(doc);
  }

  /// Lista todos os atendimentos. Para os que já têm os campos agregados
  /// (o caso normal, calculados na hora de salvar), a leitura é direta —
  /// sem nenhuma consulta extra. Para registros antigos sem esses campos,
  /// calcula na hora (e aproveita para gravar de volta, então da próxima
  /// vez também fica rápido).
  Future<List<Atendimento>> listarTodos() async {
    final snapshot = await _colecao.get();
    final cabecalhos = snapshot.docs.map((doc) => Atendimento.fromFirestore(doc)).toList();

    final legados = cabecalhos.where((a) => a.precisaDecoracaoLegado).toList();
    final decorados = <String, Atendimento>{};
    if (legados.isNotEmpty) {
      for (final legado in legados) {
        decorados[legado.id!] = await _decorarLegadoEGravar(legado);
      }
    }

    final resultado = cabecalhos.map((a) => decorados[a.id] ?? a).toList();
    resultado.sort((a, b) => b.data.compareTo(a.data));
    return resultado;
  }

  Future<List<Atendimento>> listarOrcamentos() async {
    final todos = await listarTodos();
    return todos.where((a) => a.tipo == TipoAtendimento.orcamento).toList();
  }

  // ---------------------------------------------------------------------
  // Itens
  // ---------------------------------------------------------------------

  Future<String> inserirItem(String atendimentoId, ItemAtendimento item) async {
    final doc = await _colecaoItens(atendimentoId).add(item.toFirestoreMap());
    return doc.id;
  }

  Future<void> atualizarItem(String atendimentoId, ItemAtendimento item) async {
    await _colecaoItens(atendimentoId).doc(item.id).update(item.toFirestoreMap());
  }

  Future<List<ItemAtendimento>> listarItensPorAtendimento(String atendimentoId) async {
    final snapshot = await _colecaoItens(atendimentoId).get();
    final itens = snapshot.docs
        .map((doc) => ItemAtendimento.fromFirestore(doc, atendimentoId))
        .toList();

    final servicos = {for (final s in await _servicoRepository.listarTodos()) s.id!: s};
    return itens.map((item) => item.copyWith(servicoNome: servicos[item.servicoId]?.nome)).toList();
  }

  // ---------------------------------------------------------------------
  // Estatísticas (dashboard) — uma única leitura da coleção, sem consultas
  // extras por atendimento (os totais já vêm prontos de listarTodos()).
  // ---------------------------------------------------------------------

  Future<AgregadoAtendimentos> obterAgregados(DateTime inicio, DateTime fim) async {
    final intervalo = _intervaloDoDia(inicio, fim);
    final todos = await listarTodos();

    var servicos = 0;
    var faturamento = 0.0;
    var garantias = 0;

    for (final a in todos) {
      if (!_dentroDoIntervalo(a.data, intervalo)) continue;
      garantias += a.quantidadeGarantiasGeradas ?? 0;
      if (a.tipo == TipoAtendimento.servico) {
        servicos += a.quantidadeItens ?? 0;
        faturamento += a.valorTotal ?? 0;
      }
    }

    return AgregadoAtendimentos(servicos: servicos, faturamento: faturamento, garantiasGeradas: garantias);
  }

  Future<int> contarOrcamentosAbertos() async {
    final snapshot = await _colecao
        .where('tipo', isEqualTo: TipoAtendimento.orcamento.name)
        .where('status', isEqualTo: StatusAtendimento.aberto.name)
        .get();
    return snapshot.docs.length;
  }

  (DateTime, DateTime) _intervaloDoDia(DateTime inicio, DateTime fim) {
    final inicioAjustado = DateTime(inicio.year, inicio.month, inicio.day);
    final fimAjustado = DateTime(fim.year, fim.month, fim.day, 23, 59, 59, 999);
    return (inicioAjustado, fimAjustado);
  }

  bool _dentroDoIntervalo(DateTime data, (DateTime, DateTime) intervalo) {
    return !data.isBefore(intervalo.$1) && !data.isAfter(intervalo.$2);
  }

  /// Calcula os campos agregados de um atendimento antigo (sem eles ainda)
  /// e grava de volta no Firestore, para as próximas leituras já virem
  /// prontas.
  Future<Atendimento> _decorarLegadoEGravar(Atendimento a) async {
    final veiculo = await _veiculoRepository.buscarPorId(a.veiculoId);
    final cliente = veiculo != null ? await _clienteRepository.buscarPorId(veiculo.clienteId) : null;
    final itensSnapshot = await _colecaoItens(a.id!).get();

    var total = 0.0;
    var comGarantia = 0;
    final nomes = <String>[];
    for (final doc in itensSnapshot.docs) {
      final dados = doc.data();
      total += (dados['valor'] as num).toDouble();
      if (dados['garantiaId'] != null) comGarantia++;
      final servico = await _servicoRepository.buscarPorId(dados['servicoId'] as String);
      if (servico != null) nomes.add(servico.nome);
    }

    final decorado = a.copyWith(
      veiculoDescricao: veiculo != null ? '${veiculo.placa} - ${veiculo.marca} ${veiculo.modelo}' : '',
      clienteNome: cliente?.nome ?? '',
      servicosResumo: nomes.isEmpty ? '' : nomes.join(', '),
      valorTotal: total,
      quantidadeItens: itensSnapshot.docs.length,
      quantidadeGarantiasGeradas: comGarantia,
    );

    await atualizarAgregados(a.id!, decorado);
    return decorado;
  }
}
