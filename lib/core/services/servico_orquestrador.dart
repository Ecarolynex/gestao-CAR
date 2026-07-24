import '../../models/atendimento.dart';
import '../../models/cliente.dart';
import '../../models/garantia.dart';
import '../../models/item_atendimento.dart';
import '../../models/veiculo.dart';
import '../../repositories/atendimento_repository.dart';
import '../../repositories/cliente_repository.dart';
import '../../repositories/garantia_repository.dart';
import '../../repositories/servico_repository.dart';
import '../../repositories/veiculo_repository.dart';

/// Camada de coordenação entre módulos.
///
/// O Atendimento é o ponto de entrada do sistema: o mecânico informa a
/// placa e um ou mais serviços; Cliente e Veículo são localizados (por
/// placa/telefone) ou criados automaticamente por aqui.
///
/// Os totais do atendimento (valor total, resumo dos serviços, quantidade
/// de itens/garantias) são calculados aqui, uma única vez, e gravados junto
/// com o cabeçalho — assim as telas de listagem e o dashboard não precisam
/// recalcular nada toda vez que abrem, o que deixava o app lento.
class ServicoOrquestrador {
  final ClienteRepository _clienteRepository = ClienteRepository();
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ServicoRepository _servicoRepository = ServicoRepository();
  final GarantiaRepository _garantiaRepository = GarantiaRepository();
  final AtendimentoRepository _atendimentoRepository = AtendimentoRepository();

  // ---------------------------------------------------------------------
  // Busca por placa (usada pela tela de Atendimento para autocompletar)
  // ---------------------------------------------------------------------

  Future<VeiculoComCliente?> buscarVeiculoPorPlaca(String placa) async {
    final placaFormatada = placa.trim().toUpperCase();
    if (placaFormatada.isEmpty) return null;

    final encontrados = await _veiculoRepository.pesquisar(placaFormatada);
    Veiculo? veiculo;
    for (final v in encontrados) {
      if (v.placa == placaFormatada) {
        veiculo = v;
        break;
      }
    }
    if (veiculo == null) return null;

    final cliente = await _clienteRepository.buscarPorId(veiculo.clienteId);
    if (cliente == null) return null;

    return VeiculoComCliente(veiculo: veiculo, cliente: cliente);
  }

  // ---------------------------------------------------------------------
  // Registro de Atendimento — com vários itens de serviço
  // ---------------------------------------------------------------------

  /// Localiza (por placa) ou cria (Cliente + Veículo) automaticamente, e
  /// então registra o Atendimento com todos os itens informados. Cada item
  /// pode ter sua própria garantia; se o atendimento já for do tipo Serviço,
  /// as garantias marcadas são criadas imediatamente. Se for Orçamento, ficam
  /// guardadas para quando o orçamento for convertido.
  ///
  /// Retorna o id do Atendimento criado.
  Future<String> registrarAtendimento({
    required String placa,
    required String nomeCliente,
    required String telefoneCliente,
    required String marca,
    required String modelo,
    required int ano,
    required TipoAtendimento tipo,
    required List<ItemAtendimentoEntrada> itens,
    DateTime? data,
  }) async {
    final dataAtendimento = data ?? DateTime.now();
    final veiculo = await _buscarOuCriarVeiculo(
      placa: placa,
      nomeCliente: nomeCliente,
      telefoneCliente: telefoneCliente,
      marca: marca,
      modelo: modelo,
      ano: ano,
    );

    final veiculoDescricao = '${veiculo.placa} - ${veiculo.marca} ${veiculo.modelo}';

    // Busca os nomes dos serviços de uma vez só (não um a um dentro do
    // loop), para montar o resumo sem repetir consultas.
    final catalogoServicos = {for (final s in await _servicoRepository.listarTodos()) s.id!: s};

    // Monta tudo em memória primeiro (cabeçalho + itens + garantias) e
    // grava de uma vez só no final — em vez de uma ida ao servidor por
    // item/garantia, é uma única viagem, bem mais rápido em conexões
    // lentas.
    final batch = _atendimentoRepository.novoBatch();
    final atendimentoRef = _atendimentoRepository.novaReferenciaAtendimento();

    var valorTotal = 0.0;
    var quantidadeGarantias = 0;
    final nomesServicos = <String>[];

    for (final entrada in itens) {
      final itemRef = _atendimentoRepository.novaReferenciaItem(atendimentoRef.id);
      valorTotal += entrada.valor;
      final nomeServico = catalogoServicos[entrada.servicoId]?.nome;
      if (nomeServico != null) nomesServicos.add(nomeServico);

      String? garantiaId;
      if (tipo == TipoAtendimento.servico && entrada.geraGarantia && entrada.prazoGarantiaDias != null) {
        final garantiaRef = _garantiaRepository.novaReferencia();
        final dataVencimento = dataAtendimento.add(Duration(days: entrada.prazoGarantiaDias!));
        batch.set(
          garantiaRef,
          Garantia(
            veiculoId: veiculo.id!,
            servicoId: entrada.servicoId,
            descricao: nomeServico ?? 'Garantia de serviço',
            dataInicio: dataAtendimento,
            prazoValidadeDias: entrada.prazoGarantiaDias!,
            dataVencimento: dataVencimento,
            veiculoDescricao: veiculoDescricao,
            servicoNome: nomeServico ?? '',
          ).toFirestoreMap(),
        );
        garantiaId = garantiaRef.id;
        quantidadeGarantias++;
      }

      batch.set(
        itemRef,
        ItemAtendimento(
          atendimentoId: atendimentoRef.id,
          servicoId: entrada.servicoId,
          valor: entrada.valor,
          geraGarantia: entrada.geraGarantia,
          prazoGarantiaDias: entrada.prazoGarantiaDias,
          garantiaId: garantiaId,
        ).toFirestoreMap(),
      );
    }

    batch.set(
      atendimentoRef,
      Atendimento(
        veiculoId: veiculo.id!,
        tipo: tipo,
        status: tipo == TipoAtendimento.orcamento ? StatusAtendimento.aberto : StatusAtendimento.concluido,
        data: dataAtendimento,
        veiculoDescricao: veiculoDescricao,
        clienteNome: nomeCliente.trim(),
        servicosResumo: nomesServicos.isEmpty ? '' : nomesServicos.join(', '),
        valorTotal: valorTotal,
        quantidadeItens: itens.length,
        quantidadeGarantiasGeradas: quantidadeGarantias,
      ).toFirestoreMap(),
    );

    await batch.commit();
    return atendimentoRef.id;
  }

  /// Converte um Orçamento em Serviço (sem redigitar nada). As garantias dos
  /// itens que já estavam marcados com "gerar garantia" são criadas agora,
  /// tudo numa única gravação em lote.
  Future<void> converterOrcamentoEmServico(String atendimentoId) async {
    final atendimento = await _atendimentoRepository.buscarPorId(atendimentoId);
    if (atendimento == null) return;

    final itens = await _atendimentoRepository.listarItensPorAtendimento(atendimentoId);
    final batch = _atendimentoRepository.novoBatch();
    var quantidadeGarantias = 0;

    for (final item in itens) {
      if (!item.geraGarantia || item.prazoGarantiaDias == null) continue;

      if (item.garantiaId == null) {
        final garantiaRef = _garantiaRepository.novaReferencia();
        final agora = DateTime.now();
        final dataVencimento = agora.add(Duration(days: item.prazoGarantiaDias!));
        batch.set(
          garantiaRef,
          Garantia(
            veiculoId: atendimento.veiculoId,
            servicoId: item.servicoId,
            descricao: item.servicoNome ?? 'Garantia de serviço',
            dataInicio: agora,
            prazoValidadeDias: item.prazoGarantiaDias!,
            dataVencimento: dataVencimento,
            veiculoDescricao: atendimento.veiculoDescricao,
            servicoNome: item.servicoNome ?? '',
          ).toFirestoreMap(),
        );
        batch.update(
          _atendimentoRepository.referenciaItem(atendimentoId, item.id!),
          {'garantiaId': garantiaRef.id},
        );
      }
      quantidadeGarantias++;
    }

    batch.update(
      _atendimentoRepository.referenciaAtendimento(atendimentoId),
      {
        'tipo': TipoAtendimento.servico.name,
        'status': StatusAtendimento.concluido.name,
        'quantidadeGarantiasGeradas': quantidadeGarantias,
      },
    );

    await batch.commit();
  }

  Future<List<ItemAtendimento>> listarItensDoAtendimento(String atendimentoId) {
    return _atendimentoRepository.listarItensPorAtendimento(atendimentoId);
  }

  Future<Veiculo> _buscarOuCriarVeiculo({
    required String placa,
    required String nomeCliente,
    required String telefoneCliente,
    required String marca,
    required String modelo,
    required int ano,
  }) async {
    final placaFormatada = placa.trim().toUpperCase();

    final veiculosEncontrados = await _veiculoRepository.pesquisar(placaFormatada);
    for (final v in veiculosEncontrados) {
      if (v.placa == placaFormatada) return v;
    }

    final telefoneFormatado = telefoneCliente.trim();
    String clienteId;
    final clientesEncontrados = await _clienteRepository.pesquisar(telefoneFormatado);
    Cliente? clienteExistente;
    for (final c in clientesEncontrados) {
      if (c.telefone == telefoneFormatado) {
        clienteExistente = c;
        break;
      }
    }

    if (clienteExistente != null) {
      clienteId = clienteExistente.id!;
    } else {
      clienteId = await _clienteRepository.inserir(
        Cliente(nome: nomeCliente.trim(), telefone: telefoneFormatado),
      );
    }

    final novoVeiculoId = await _veiculoRepository.inserir(
      Veiculo(
        clienteId: clienteId,
        placa: placaFormatada,
        marca: marca.trim(),
        modelo: modelo.trim(),
        ano: ano,
      ),
    );

    return Veiculo(
      id: novoVeiculoId,
      clienteId: clienteId,
      placa: placaFormatada,
      marca: marca.trim(),
      modelo: modelo.trim(),
      ano: ano,
    );
  }

  // ---------------------------------------------------------------------
  // Dashboard — uma única leitura da coleção de atendimentos, independente
  // de quantos indicadores forem exibidos.
  // ---------------------------------------------------------------------

  Future<EstatisticasHoje> obterEstatisticasHoje() async {
    final hoje = DateTime.now();
    return _obterEstatisticas(hoje, hoje);
  }

  /// Mesmas estatísticas de "Hoje", mas calculadas para um período
  /// escolhido pelo usuário (ex.: 04/05/2026 a 15/05/2026).
  Future<EstatisticasHoje> obterEstatisticasPorPeriodo(DateTime inicio, DateTime fim) {
    return _obterEstatisticas(inicio, fim);
  }

  Future<EstatisticasHoje> _obterEstatisticas(DateTime inicio, DateTime fim) async {
    final agregado = await _atendimentoRepository.obterAgregados(inicio, fim);
    final orcamentosAbertos = await _atendimentoRepository.contarOrcamentosAbertos();
    final garantiasAtivas = await _garantiaRepository.contarAtivas();

    return EstatisticasHoje(
      servicosHoje: agregado.servicos,
      faturamentoHoje: agregado.faturamento,
      orcamentosAbertos: orcamentosAbertos,
      garantiasGeradasHoje: agregado.garantiasGeradas,
      garantiasAtivas: garantiasAtivas,
    );
  }
}

/// Um item informado no formulário de Atendimento, antes de ser salvo.
class ItemAtendimentoEntrada {
  final String servicoId;
  final double valor;
  final bool geraGarantia;
  final int? prazoGarantiaDias;

  const ItemAtendimentoEntrada({
    required this.servicoId,
    required this.valor,
    this.geraGarantia = false,
    this.prazoGarantiaDias,
  });
}

class VeiculoComCliente {
  final Veiculo veiculo;
  final Cliente cliente;

  const VeiculoComCliente({required this.veiculo, required this.cliente});
}

class EstatisticasHoje {
  final int servicosHoje;
  final double faturamentoHoje;
  final int orcamentosAbertos;
  final int garantiasGeradasHoje;
  final int garantiasAtivas;

  const EstatisticasHoje({
    required this.servicosHoje,
    required this.faturamentoHoje,
    required this.orcamentosAbertos,
    required this.garantiasGeradasHoje,
    required this.garantiasAtivas,
  });
}
