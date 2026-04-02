class ItemOrcamento {
  final String tipoServico;
  final double precoUnitario;
  final int quantidade;

  ItemOrcamento({
    required this.tipoServico,
    required this.precoUnitario,
    required this.quantidade,
  });

  double get valor => precoUnitario * quantidade;

  Map<String, dynamic> toMap() {
    return {
      'tipoServico': tipoServico,
      'precoUnitario': precoUnitario,
      'quantidade': quantidade,
    };
  }

  factory ItemOrcamento.fromMap(Map<String, dynamic> map) {
    return ItemOrcamento(
      tipoServico: map['tipoServico'] ?? '',
      precoUnitario: (map['precoUnitario'] ?? 0).toDouble(),
      quantidade: (map['quantidade'] ?? 0).toInt(),
    );
  }

  ItemOrcamento copyWith({
    String? tipoServico,
    double? precoUnitario,
    int? quantidade,
  }) {
    return ItemOrcamento(
      tipoServico: tipoServico ?? this.tipoServico,
      precoUnitario: precoUnitario ?? this.precoUnitario,
      quantidade: quantidade ?? this.quantidade,
    );
  }
}
