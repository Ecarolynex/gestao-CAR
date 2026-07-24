import 'package:cloud_firestore/cloud_firestore.dart';

enum TipoAtendimento { orcamento, servico }

enum StatusAtendimento { aberto, convertido, concluido }

TipoAtendimento tipoAtendimentoFromString(String valor) {
  return TipoAtendimento.values.firstWhere((t) => t.name == valor);
}

StatusAtendimento statusAtendimentoFromString(String valor) {
  return StatusAtendimento.values.firstWhere((s) => s.name == valor);
}

/// Cabeçalho do atendimento (Orçamento ou Serviço). Os serviços em si ficam
/// na subcoleção atendimentos/{id}/itens (ver ItemAtendimento).
///
/// Para a listagem ser rápida no Firestore (sem precisar buscar veículo,
/// cliente e todos os itens toda vez que a tela abre), os campos abaixo são
/// calculados uma única vez ao salvar e gravados junto no documento
/// (desnormalizados). Registros antigos, salvos antes dessa mudança, podem
/// não ter esses campos ainda — nesse caso o repositório calcula na hora e
/// já aproveita para gravar de volta, então da segunda vez em diante também
/// fica rápido.
class Atendimento {
  final String? id;
  final String veiculoId;
  final TipoAtendimento tipo;
  final StatusAtendimento status;
  final DateTime data;

  final String? veiculoDescricao;
  final String? clienteNome;
  final String? servicosResumo;
  final double? valorTotal;
  final int? quantidadeItens;
  final int? quantidadeGarantiasGeradas;

  const Atendimento({
    this.id,
    required this.veiculoId,
    required this.tipo,
    required this.status,
    required this.data,
    this.veiculoDescricao,
    this.clienteNome,
    this.servicosResumo,
    this.valorTotal,
    this.quantidadeItens,
    this.quantidadeGarantiasGeradas,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'veiculoId': veiculoId,
      'tipo': tipo.name,
      'status': status.name,
      'data': Timestamp.fromDate(data),
      'veiculoDescricao': veiculoDescricao,
      'clienteNome': clienteNome,
      'servicosResumo': servicosResumo,
      'valorTotal': valorTotal,
      'quantidadeItens': quantidadeItens,
      'quantidadeGarantiasGeradas': quantidadeGarantiasGeradas,
    };
  }

  /// Só os campos agregados — usado para atualizar um atendimento já
  /// existente sem reescrever tudo.
  Map<String, dynamic> toFirestoreMapAgregados() {
    return {
      'veiculoDescricao': veiculoDescricao,
      'clienteNome': clienteNome,
      'servicosResumo': servicosResumo,
      'valorTotal': valorTotal,
      'quantidadeItens': quantidadeItens,
      'quantidadeGarantiasGeradas': quantidadeGarantiasGeradas,
    };
  }

  factory Atendimento.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final dados = doc.data()!;
    return Atendimento(
      id: doc.id,
      veiculoId: dados['veiculoId'] as String,
      tipo: tipoAtendimentoFromString(dados['tipo'] as String),
      status: statusAtendimentoFromString(dados['status'] as String),
      data: (dados['data'] as Timestamp).toDate(),
      veiculoDescricao: dados['veiculoDescricao'] as String?,
      clienteNome: dados['clienteNome'] as String?,
      servicosResumo: dados['servicosResumo'] as String?,
      valorTotal: (dados['valorTotal'] as num?)?.toDouble(),
      quantidadeItens: dados['quantidadeItens'] as int?,
      quantidadeGarantiasGeradas: dados['quantidadeGarantiasGeradas'] as int?,
    );
  }

  /// Verdadeiro quando este registro ainda não tem os campos agregados
  /// (foi salvo antes dessa otimização, ou nunca teve itens computados).
  bool get precisaDecoracaoLegado => valorTotal == null;

  Atendimento copyWith({
    TipoAtendimento? tipo,
    StatusAtendimento? status,
    String? veiculoDescricao,
    String? clienteNome,
    String? servicosResumo,
    double? valorTotal,
    int? quantidadeItens,
    int? quantidadeGarantiasGeradas,
  }) {
    return Atendimento(
      id: id,
      veiculoId: veiculoId,
      tipo: tipo ?? this.tipo,
      status: status ?? this.status,
      data: data,
      veiculoDescricao: veiculoDescricao ?? this.veiculoDescricao,
      clienteNome: clienteNome ?? this.clienteNome,
      servicosResumo: servicosResumo ?? this.servicosResumo,
      valorTotal: valorTotal ?? this.valorTotal,
      quantidadeItens: quantidadeItens ?? this.quantidadeItens,
      quantidadeGarantiasGeradas: quantidadeGarantiasGeradas ?? this.quantidadeGarantiasGeradas,
    );
  }
}
