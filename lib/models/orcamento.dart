import 'item_orcamento.dart';

class Orcamento {
  final String id;
  final int numero;
  final String nomeCliente;
  final String endereco;
  final String tecnico;
  final DateTime data;
  final String observacoes;
  final String formaPagamento;
  final double desconto;
  final List<ItemOrcamento> itens;

  Orcamento({
    required this.id,
    required this.numero,
    required this.nomeCliente,
    required this.endereco,
    required this.tecnico,
    required this.data,
    required this.observacoes,
    required this.formaPagamento,
    required this.desconto,
    required this.itens,
  });

  double get subtotal => itens.fold(0, (soma, item) => soma + item.valor);

  double get total {
    final resultado = subtotal - desconto;
    return resultado < 0 ? 0 : resultado;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'numero': numero,
      'nomeCliente': nomeCliente,
      'endereco': endereco,
      'tecnico': tecnico,
      'data': data.toIso8601String(),
      'observacoes': observacoes,
      'formaPagamento': formaPagamento,
      'desconto': desconto,
      'itens': itens.map((e) => e.toMap()).toList(),
    };
  }

  factory Orcamento.fromMap(Map<String, dynamic> map) {
    return Orcamento(
      id: map['id'] ?? '',
      numero: (map['numero'] ?? 0).toInt(),
      nomeCliente: map['nomeCliente'] ?? '',
      endereco: map['endereco'] ?? '',
      tecnico: map['tecnico'] ?? '',
      data: DateTime.tryParse(map['data'] ?? '') ?? DateTime.now(),
      observacoes: map['observacoes'] ?? '',
      formaPagamento: map['formaPagamento'] ?? '',
      desconto: (map['desconto'] ?? 0).toDouble(),
      itens: (map['itens'] as List<dynamic>? ?? [])
          .map((e) => ItemOrcamento.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Orcamento copyWith({
    String? id,
    int? numero,
    String? nomeCliente,
    String? endereco,
    String? tecnico,
    DateTime? data,
    String? observacoes,
    String? formaPagamento,
    double? desconto,
    List<ItemOrcamento>? itens,
  }) {
    return Orcamento(
      id: id ?? this.id,
      numero: numero ?? this.numero,
      nomeCliente: nomeCliente ?? this.nomeCliente,
      endereco: endereco ?? this.endereco,
      tecnico: tecnico ?? this.tecnico,
      data: data ?? this.data,
      observacoes: observacoes ?? this.observacoes,
      formaPagamento: formaPagamento ?? this.formaPagamento,
      desconto: desconto ?? this.desconto,
      itens: itens ?? this.itens,
    );
  }
}
