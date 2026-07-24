import 'package:cloud_firestore/cloud_firestore.dart';

class Servico {
  final String? id;
  final String nome;
  final String? descricao;
  final double valorPadrao;
  final int? tempoEstimadoMinutos;

  const Servico({
    this.id,
    required this.nome,
    this.descricao,
    required this.valorPadrao,
    this.tempoEstimadoMinutos,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'nome': nome,
      'descricao': descricao,
      'valorPadrao': valorPadrao,
      'tempoEstimadoMinutos': tempoEstimadoMinutos,
    };
  }

  factory Servico.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final dados = doc.data()!;
    return Servico(
      id: doc.id,
      nome: dados['nome'] as String,
      descricao: dados['descricao'] as String?,
      valorPadrao: (dados['valorPadrao'] as num).toDouble(),
      tempoEstimadoMinutos: dados['tempoEstimadoMinutos'] as int?,
    );
  }

  Servico copyWith({
    String? id,
    String? nome,
    String? descricao,
    double? valorPadrao,
    int? tempoEstimadoMinutos,
  }) {
    return Servico(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      valorPadrao: valorPadrao ?? this.valorPadrao,
      tempoEstimadoMinutos: tempoEstimadoMinutos ?? this.tempoEstimadoMinutos,
    );
  }
}
