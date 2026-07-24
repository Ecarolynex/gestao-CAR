import 'package:cloud_firestore/cloud_firestore.dart';

/// Um item de serviço dentro de um Atendimento (subcoleção de
/// atendimentos/{atendimentoId}/itens no Firestore). Um único Atendimento
/// pode conter vários itens — por exemplo, "Troca de óleo" + "Alinhamento"
/// no mesmo atendimento, cada um com seu próprio valor e garantia opcional.
class ItemAtendimento {
  final String? id;
  final String? atendimentoId;
  final String servicoId;
  final double valor;
  final bool geraGarantia;
  final int? prazoGarantiaDias;
  final String? garantiaId;

  // Auxiliar preenchido ao combinar com o catálogo de serviços (não persistido)
  final String? servicoNome;

  const ItemAtendimento({
    this.id,
    this.atendimentoId,
    required this.servicoId,
    required this.valor,
    this.geraGarantia = false,
    this.prazoGarantiaDias,
    this.garantiaId,
    this.servicoNome,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'servicoId': servicoId,
      'valor': valor,
      'geraGarantia': geraGarantia,
      'prazoGarantiaDias': prazoGarantiaDias,
      'garantiaId': garantiaId,
    };
  }

  factory ItemAtendimento.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String atendimentoId,
  ) {
    final dados = doc.data()!;
    return ItemAtendimento(
      id: doc.id,
      atendimentoId: atendimentoId,
      servicoId: dados['servicoId'] as String,
      valor: (dados['valor'] as num).toDouble(),
      geraGarantia: dados['geraGarantia'] as bool? ?? false,
      prazoGarantiaDias: dados['prazoGarantiaDias'] as int?,
      garantiaId: dados['garantiaId'] as String?,
    );
  }

  ItemAtendimento copyWith({String? atendimentoId, String? garantiaId, String? servicoNome}) {
    return ItemAtendimento(
      id: id,
      atendimentoId: atendimentoId ?? this.atendimentoId,
      servicoId: servicoId,
      valor: valor,
      geraGarantia: geraGarantia,
      prazoGarantiaDias: prazoGarantiaDias,
      garantiaId: garantiaId ?? this.garantiaId,
      servicoNome: servicoNome ?? this.servicoNome,
    );
  }
}
