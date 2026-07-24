import 'package:cloud_firestore/cloud_firestore.dart';

class Veiculo {
  final String? id;
  final String clienteId;
  final String placa;
  final String marca;
  final String modelo;
  final int ano;
  final String? cor;
  final int? quilometragem;
  final String? observacoes;

  const Veiculo({
    this.id,
    required this.clienteId,
    required this.placa,
    required this.marca,
    required this.modelo,
    required this.ano,
    this.cor,
    this.quilometragem,
    this.observacoes,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'clienteId': clienteId,
      'placa': placa,
      'marca': marca,
      'modelo': modelo,
      'ano': ano,
      'cor': cor,
      'quilometragem': quilometragem,
      'observacoes': observacoes,
    };
  }

  factory Veiculo.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final dados = doc.data()!;
    return Veiculo(
      id: doc.id,
      clienteId: dados['clienteId'] as String,
      placa: dados['placa'] as String,
      marca: dados['marca'] as String,
      modelo: dados['modelo'] as String,
      ano: dados['ano'] as int,
      cor: dados['cor'] as String?,
      quilometragem: dados['quilometragem'] as int?,
      observacoes: dados['observacoes'] as String?,
    );
  }

  Veiculo copyWith({
    String? id,
    String? clienteId,
    String? placa,
    String? marca,
    String? modelo,
    int? ano,
    String? cor,
    int? quilometragem,
    String? observacoes,
  }) {
    return Veiculo(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      placa: placa ?? this.placa,
      marca: marca ?? this.marca,
      modelo: modelo ?? this.modelo,
      ano: ano ?? this.ano,
      cor: cor ?? this.cor,
      quilometragem: quilometragem ?? this.quilometragem,
      observacoes: observacoes ?? this.observacoes,
    );
  }
}
