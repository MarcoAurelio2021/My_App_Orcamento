class ServicoCatalogo {
  final String tipoServico;
  final double valorUnitario;
  final String tipoValor;
  final DateTime criadoEm;

  ServicoCatalogo({
    required this.tipoServico,
    required this.valorUnitario,
    this.tipoValor = 'valor',
    required this.criadoEm,
  });

  bool get isPercentual => tipoValor == 'percentual';

  Map<String, dynamic> toMap() {
    return {
      'tipoServico': tipoServico,
      'valorUnitario': valorUnitario,
      'tipoValor': tipoValor,
      'criadoEm': criadoEm.toIso8601String(),
    };
  }

  factory ServicoCatalogo.fromMap(Map<String, dynamic> map) {
    return ServicoCatalogo(
      tipoServico: map['tipoServico'] ?? '',
      valorUnitario: (map['valorUnitario'] ?? 0).toDouble(),
      tipoValor: map['tipoValor'] == 'percentual' ? 'percentual' : 'valor',
      criadoEm: DateTime.tryParse(map['criadoEm'] ?? '') ?? DateTime.now(),
    );
  }

  ServicoCatalogo copyWith({
    String? tipoServico,
    double? valorUnitario,
    String? tipoValor,
    DateTime? criadoEm,
  }) {
    return ServicoCatalogo(
      tipoServico: tipoServico ?? this.tipoServico,
      valorUnitario: valorUnitario ?? this.valorUnitario,
      tipoValor: tipoValor ?? this.tipoValor,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
