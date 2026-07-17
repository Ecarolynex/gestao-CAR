enum StatusGarantia { ativa, proximaVencimento, vencida }

class Garantia {
  final int? id;
  final int veiculoId;
  final int servicoId;
  final String descricao;
  final DateTime dataInicio;
  final int prazoValidadeDias;
  final DateTime dataVencimento;

  // Campos auxiliares preenchidos via JOIN na consulta (não persistidos)
  final String? veiculoDescricao;
  final String? servicoNome;

  const Garantia({
    this.id,
    required this.veiculoId,
    required this.servicoId,
    required this.descricao,
    required this.dataInicio,
    required this.prazoValidadeDias,
    required this.dataVencimento,
    this.veiculoDescricao,
    this.servicoNome,
  });

  StatusGarantia get status {
    final agora = DateTime.now();
    final diasRestantes = dataVencimento.difference(agora).inDays;
    if (diasRestantes < 0) return StatusGarantia.vencida;
    if (diasRestantes <= 30) return StatusGarantia.proximaVencimento;
    return StatusGarantia.ativa;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'veiculo_id': veiculoId,
      'servico_id': servicoId,
      'descricao': descricao,
      'data_inicio': dataInicio.toIso8601String(),
      'prazo_validade_dias': prazoValidadeDias,
      'data_vencimento': dataVencimento.toIso8601String(),
    };
  }

  factory Garantia.fromMap(Map<String, dynamic> map) {
    return Garantia(
      id: map['id'] as int?,
      veiculoId: map['veiculo_id'] as int,
      servicoId: map['servico_id'] as int,
      descricao: map['descricao'] as String,
      dataInicio: DateTime.parse(map['data_inicio'] as String),
      prazoValidadeDias: map['prazo_validade_dias'] as int,
      dataVencimento: DateTime.parse(map['data_vencimento'] as String),
      veiculoDescricao: map['veiculo_descricao'] as String?,
      servicoNome: map['servico_nome'] as String?,
    );
  }
}
