class ItemOrcamento {
  static const String tipoValorMonetario = 'valor';
  static const String tipoValorPercentual = 'percentual';

  final String tipoServico;
  final double precoUnitario;
  final int quantidade;
  final String tipoValor;

  ItemOrcamento({
    required this.tipoServico,
    required this.precoUnitario,
    required this.quantidade,
    this.tipoValor = tipoValorMonetario,
  });

  bool get isPercentual => tipoValor == tipoValorPercentual;

  double valorSobreBase(double subtotalBase) {
    if (isPercentual) {
      return subtotalBase * (precoUnitario / 100) * quantidade;
    }
    return precoUnitario * quantidade;
  }

  double get valor => isPercentual ? 0 : precoUnitario * quantidade;

  Map<String, dynamic> toMap() {
    return {
      'tipoServico': tipoServico,
      'precoUnitario': precoUnitario,
      'quantidade': quantidade,
      'tipoValor': tipoValor,
    };
  }

  factory ItemOrcamento.fromMap(Map<String, dynamic> map) {
    return ItemOrcamento(
      tipoServico: map['tipoServico'] ?? '',
      precoUnitario: (map['precoUnitario'] ?? 0).toDouble(),
      quantidade: (map['quantidade'] ?? 0).toInt(),
      tipoValor: map['tipoValor'] == tipoValorPercentual
          ? tipoValorPercentual
          : tipoValorMonetario,
    );
  }

  ItemOrcamento copyWith({
    String? tipoServico,
    double? precoUnitario,
    int? quantidade,
    String? tipoValor,
  }) {
    return ItemOrcamento(
      tipoServico: tipoServico ?? this.tipoServico,
      precoUnitario: precoUnitario ?? this.precoUnitario,
      quantidade: quantidade ?? this.quantidade,
      tipoValor: tipoValor ?? this.tipoValor,
    );
  }
}
