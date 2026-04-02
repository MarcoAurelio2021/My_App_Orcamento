class ServicoCatalogo {
  final String tipoServico;
  final double valorUnitario;
  final DateTime criadoEm;

  ServicoCatalogo({
    required this.tipoServico,
    required this.valorUnitario,
    required this.criadoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'tipoServico': tipoServico,
      'valorUnitario': valorUnitario,
      'criadoEm': criadoEm.toIso8601String(),
    };
  }

  factory ServicoCatalogo.fromMap(Map<String, dynamic> map) {
    return ServicoCatalogo(
      tipoServico: map['tipoServico'] ?? '',
      valorUnitario: (map['valorUnitario'] ?? 0).toDouble(),
      criadoEm: DateTime.tryParse(map['criadoEm'] ?? '') ?? DateTime.now(),
    );
  }

  ServicoCatalogo copyWith({
    String? tipoServico,
    double? valorUnitario,
    DateTime? criadoEm,
  }) {
    return ServicoCatalogo(
      tipoServico: tipoServico ?? this.tipoServico,
      valorUnitario: valorUnitario ?? this.valorUnitario,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
