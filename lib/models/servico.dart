class Servico {
  final int? id;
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
      'valor_padrao': valorPadrao,
      'tempo_estimado_minutos': tempoEstimadoMinutos,
    };
  }

  factory Servico.fromMap(Map<String, dynamic> map) {
    return Servico(
      id: map['id'] as int?,
      nome: map['nome'] as String,
      descricao: map['descricao'] as String?,
      valorPadrao: (map['valor_padrao'] as num).toDouble(),
      tempoEstimadoMinutos: map['tempo_estimado_minutos'] as int?,
    );
  }

  Servico copyWith({
    int? id,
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
