class Cliente {
  final int? id;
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'cpf_cnpj': cpfCnpj,
      'endereco': endereco,
      'observacoes': observacoes,
    };
  }

  factory Cliente.fromMap(Map<String, dynamic> map) {
    return Cliente(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      telefone: map['telefone'] as String,
      email: map['email'] as String?,
      cpfCnpj: map['cpf_cnpj'] as String?,
      endereco: map['endereco'] as String?,
      observacoes: map['observacoes'] as String?,
    );
  }

  Cliente copyWith({
    int? id,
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
