import 'package:cloud_firestore/cloud_firestore.dart';

class Cliente {
  final String? id;
  final String nome;
  final String telefone;
  final String? email;
  final String? cpfCnpj;
  final String? endereco;
  final String? observacoes;

  const Cliente({
    this.id,
    required this.nome,
    required this.telefone,
    this.email,
    this.cpfCnpj,
    this.endereco,
    this.observacoes,
  });

  Map<String, dynamic> toFirestoreMap() {
    return {
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'cpfCnpj': cpfCnpj,
      'endereco': endereco,
      'observacoes': observacoes,
    };
  }

  factory Cliente.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final dados = doc.data()!;
    return Cliente(
      id: doc.id,
      nome: dados['nome'] as String,
      telefone: dados['telefone'] as String,
      email: dados['email'] as String?,
      cpfCnpj: dados['cpfCnpj'] as String?,
      endereco: dados['endereco'] as String?,
      observacoes: dados['observacoes'] as String?,
    );
  }

  Cliente copyWith({
    String? id,
    String? nome,
    String? telefone,
    String? email,
    String? cpfCnpj,
    String? endereco,
    String? observacoes,
  }) {
    return Cliente(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      cpfCnpj: cpfCnpj ?? this.cpfCnpj,
      endereco: endereco ?? this.endereco,
      observacoes: observacoes ?? this.observacoes,
    );
  }
}
