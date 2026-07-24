import 'package:cloud_firestore/cloud_firestore.dart';

enum StatusGarantia { ativa, proximaVencimento, vencida }

class Garantia {
  final String? id;
  final String veiculoId;
  final String servicoId;
  final String descricao;
  final DateTime dataInicio;
  final int prazoValidadeDias;
  final DateTime dataVencimento;

  // Descrição do veículo e nome do serviço: gravados junto ao criar a
  // garantia (o app já tem essa informação em mãos nesse momento), assim
  // a tela de Garantias não precisa buscar veículos e serviços de novo
  // toda vez que abre.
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

  bool get precisaDecoracaoLegado => veiculoDescricao == null;

  Map<String, dynamic> toFirestoreMap() {
    return {
      'veiculoId': veiculoId,
      'servicoId': servicoId,
      'descricao': descricao,
      'dataInicio': Timestamp.fromDate(dataInicio),
      'prazoValidadeDias': prazoValidadeDias,
      'dataVencimento': Timestamp.fromDate(dataVencimento),
      'veiculoDescricao': veiculoDescricao,
      'servicoNome': servicoNome,
    };
  }

  Map<String, dynamic> toFirestoreMapAgregados() {
    return {
      'veiculoDescricao': veiculoDescricao,
      'servicoNome': servicoNome,
    };
  }

  factory Garantia.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final dados = doc.data()!;
    return Garantia(
      id: doc.id,
      veiculoId: dados['veiculoId'] as String,
      servicoId: dados['servicoId'] as String,
      descricao: dados['descricao'] as String,
      dataInicio: (dados['dataInicio'] as Timestamp).toDate(),
      prazoValidadeDias: dados['prazoValidadeDias'] as int,
      dataVencimento: (dados['dataVencimento'] as Timestamp).toDate(),
      veiculoDescricao: dados['veiculoDescricao'] as String?,
      servicoNome: dados['servicoNome'] as String?,
    );
  }

  Garantia copyComDadosRelacionados({String? veiculoDescricao, String? servicoNome}) {
    return Garantia(
      id: id,
      veiculoId: veiculoId,
      servicoId: servicoId,
      descricao: descricao,
      dataInicio: dataInicio,
      prazoValidadeDias: prazoValidadeDias,
      dataVencimento: dataVencimento,
      veiculoDescricao: veiculoDescricao ?? this.veiculoDescricao,
      servicoNome: servicoNome ?? this.servicoNome,
    );
  }
}
