import '../../models/garantia.dart';
import '../../repositories/cliente_repository.dart';
import '../../repositories/garantia_repository.dart';
import '../../repositories/servico_repository.dart';
import '../../repositories/veiculo_repository.dart';

/// Camada de coordenação entre módulos.
///
/// O Módulo de Ordem de Serviço completo ainda é "futuro" (ver documento de
/// especificação), então este orquestrador concentra, por enquanto, as duas
/// regras de negócio que atravessam mais de um módulo:
///
/// 1) Estatísticas do Dashboard (agrega dados de clientes, veículos,
///    serviços e garantias).
/// 2) Registro de um serviço executado em um veículo, que gera
///    automaticamente a Garantia correspondente — exatamente como descrito
///    no fluxo geral do sistema ("Garantia é criada automaticamente quando
///    uma Ordem de Serviço é finalizada").
class ServicoOrquestrador {
  final ClienteRepository _clienteRepository = ClienteRepository();
  final VeiculoRepository _veiculoRepository = VeiculoRepository();
  final ServicoRepository _servicoRepository = ServicoRepository();
  final GarantiaRepository _garantiaRepository = GarantiaRepository();

  Future<DashboardStats> obterEstatisticasDashboard() async {
    final totalClientes = await _clienteRepository.contarTotal();
    final totalVeiculos = await _veiculoRepository.contarTotal();
    final totalServicos = await _servicoRepository.contarTotal();
    final totalGarantias = await _garantiaRepository.contarTotal();
    final garantiasAtivas = await _garantiaRepository.contarAtivas();

    return DashboardStats(
      totalClientes: totalClientes,
      totalVeiculos: totalVeiculos,
      totalServicos: totalServicos,
      totalGarantias: totalGarantias,
      garantiasAtivas: garantiasAtivas,
    );
  }

  /// Registra a execução de um serviço em um veículo e cria automaticamente
  /// a garantia vinculada, com base no prazo (em dias) informado.
  Future<int> registrarServicoExecutadoComGarantia({
    required int veiculoId,
    required int servicoId,
    required String descricaoGarantia,
    required int prazoValidadeDias,
  }) async {
    final dataInicio = DateTime.now();
    final dataVencimento = dataInicio.add(Duration(days: prazoValidadeDias));

    final garantia = Garantia(
      veiculoId: veiculoId,
      servicoId: servicoId,
      descricao: descricaoGarantia,
      dataInicio: dataInicio,
      prazoValidadeDias: prazoValidadeDias,
      dataVencimento: dataVencimento,
    );

    return _garantiaRepository.inserir(garantia);
  }
}

class DashboardStats {
  final int totalClientes;
  final int totalVeiculos;
  final int totalServicos;
  final int totalGarantias;
  final int garantiasAtivas;

  const DashboardStats({
    required this.totalClientes,
    required this.totalVeiculos,
    required this.totalServicos,
    required this.totalGarantias,
    required this.garantiasAtivas,
  });
}
