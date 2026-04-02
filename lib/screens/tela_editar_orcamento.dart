import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/item_orcamento.dart';
import '../models/orcamento.dart';
import '../models/servico_catalogo.dart';
import '../repositories/app_repository.dart';
import '../services/pdf_service.dart';
import 'tela_preview_pdf.dart';

class TelaEditarOrcamento extends StatefulWidget {
  final Orcamento orcamento;

  const TelaEditarOrcamento({super.key, required this.orcamento});

  @override
  State<TelaEditarOrcamento> createState() => _TelaEditarOrcamentoState();
}

class _TelaEditarOrcamentoState extends State<TelaEditarOrcamento> {
  final AppRepository repository = AppRepository();

  late TextEditingController nomeClienteController;
  late TextEditingController enderecoController;
  late TextEditingController tecnicoController;
  late TextEditingController observacoesController;
  late TextEditingController formaPagamentoController;
  late TextEditingController descontoController;
  final tipoServicoController = TextEditingController();
  final valorUnitarioController = TextEditingController();
  final quantidadeController = TextEditingController(text: '1');

  late DateTime dataSelecionada;
  late List<ItemOrcamento> itens;
  List<ServicoCatalogo> catalogo = [];
  List<ServicoCatalogo> sugestoes = [];

  @override
  void initState() {
    super.initState();
    nomeClienteController = TextEditingController(
      text: widget.orcamento.nomeCliente,
    );
    enderecoController = TextEditingController(text: widget.orcamento.endereco);
    tecnicoController = TextEditingController(text: widget.orcamento.tecnico);
    observacoesController = TextEditingController(
      text: widget.orcamento.observacoes,
    );
    formaPagamentoController = TextEditingController(
      text: widget.orcamento.formaPagamento,
    );
    descontoController = TextEditingController(
      text: widget.orcamento.desconto == 0
          ? ''
          : widget.orcamento.desconto.toStringAsFixed(2),
    );
    dataSelecionada = widget.orcamento.data;
    itens = List<ItemOrcamento>.from(widget.orcamento.itens);
    catalogo = repository.carregarCatalogo();

    tipoServicoController.addListener(_atualizarSugestoes);
  }

  @override
  void dispose() {
    nomeClienteController.dispose();
    enderecoController.dispose();
    tecnicoController.dispose();
    observacoesController.dispose();
    formaPagamentoController.dispose();
    descontoController.dispose();
    tipoServicoController.dispose();
    valorUnitarioController.dispose();
    quantidadeController.dispose();
    super.dispose();
  }

  void _atualizarSugestoes() {
    final termo = tipoServicoController.text.trim().toLowerCase();

    if (termo.isEmpty) {
      setState(() {
        sugestoes = [];
      });
      return;
    }

    setState(() {
      sugestoes = catalogo
          .where((s) => s.tipoServico.toLowerCase().contains(termo))
          .take(5)
          .toList();
    });
  }

  double parseDoubleOpcional(String valor) {
    final texto = valor.trim();
    if (texto.isEmpty) return 0;
    return double.tryParse(texto.replaceAll(',', '.')) ?? 0;
  }

  int parseIntOpcional(String valor) {
    final texto = valor.trim();
    if (texto.isEmpty) return 1;
    final numero = int.tryParse(texto);
    if (numero == null || numero <= 0) return 1;
    return numero;
  }

  String formatarData(DateTime data) {
    return DateFormat('dd/MM/yyyy').format(data);
  }

  String formatarMoeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  double get descontoAtual => parseDoubleOpcional(descontoController.text);

  double get subtotalAtual => itens.fold(0, (soma, item) => soma + item.valor);

  double get totalFinalAtual {
    final resultado = subtotalAtual - descontoAtual;
    return resultado < 0 ? 0 : resultado;
  }

  Future<void> selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: dataSelecionada,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('pt', 'BR'),
    );

    if (data != null) {
      setState(() {
        dataSelecionada = data;
      });
    }
  }

  Future<void> adicionarItem() async {
    final tipo = tipoServicoController.text.trim();
    final valor = parseDoubleOpcional(valorUnitarioController.text);
    final quantidade = parseIntOpcional(quantidadeController.text);

    if (tipo.isEmpty) {
      mostrarMensagem('Preencha pelo menos o tipo de serviço.');
      return;
    }

    final indexExistente = itens.indexWhere(
      (item) => item.tipoServico.trim().toLowerCase() == tipo.toLowerCase(),
    );

    if (indexExistente >= 0) {
      final itemExistente = itens[indexExistente];

      setState(() {
        itens[indexExistente] = itemExistente.copyWith(
          quantidade: itemExistente.quantidade + quantidade,
          precoUnitario: valor > 0 ? valor : itemExistente.precoUnitario,
        );
        sugestoes = [];
      });
    } else {
      setState(() {
        itens.add(
          ItemOrcamento(
            tipoServico: tipo,
            precoUnitario: valor,
            quantidade: quantidade,
          ),
        );
        sugestoes = [];
      });
    }

    final indexCatalogo = catalogo.indexWhere(
      (s) => s.tipoServico.toLowerCase() == tipo.toLowerCase(),
    );

    if (indexCatalogo >= 0) {
      catalogo[indexCatalogo] = catalogo[indexCatalogo].copyWith(
        valorUnitario: valor > 0
            ? valor
            : catalogo[indexCatalogo].valorUnitario,
      );
    } else {
      catalogo.add(
        ServicoCatalogo(
          tipoServico: tipo,
          valorUnitario: valor,
          criadoEm: DateTime.now(),
        ),
      );
    }

    await repository.salvarCatalogo(catalogo);

    tipoServicoController.clear();
    valorUnitarioController.clear();
    quantidadeController.text = '1';
  }

  Future<void> editarItemRapido(int index) async {
    final item = itens[index];

    final valorController = TextEditingController(
      text: item.precoUnitario == 0
          ? ''
          : item.precoUnitario.toStringAsFixed(2),
    );
    final quantidadeDialogController = TextEditingController(
      text: item.quantidade.toString(),
    );

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1F29),
          title: Text('Editar ${item.tipoServico}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: valorController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Valor unitário',
                  hintText: 'Opcional',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: quantidadeDialogController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantidade'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    if (confirmou == true) {
      final novoValor = parseDoubleOpcional(valorController.text);
      final novaQuantidade = parseIntOpcional(quantidadeDialogController.text);

      setState(() {
        itens[index] = item.copyWith(
          precoUnitario: novoValor,
          quantidade: novaQuantidade,
        );
      });
    }
  }

  Future<void> editarItemCompleto(int index) async {
    final item = itens[index];

    final tipoController = TextEditingController(text: item.tipoServico);
    final valorController = TextEditingController(
      text: item.precoUnitario == 0
          ? ''
          : item.precoUnitario.toStringAsFixed(2),
    );
    final quantidadeDialogController = TextEditingController(
      text: item.quantidade.toString(),
    );

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1F29),
          title: const Text('Editar item completo'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: tipoController,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de serviço',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: valorController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Valor unitário',
                    hintText: 'Opcional',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantidadeDialogController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantidade'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    if (confirmou == true) {
      final novoTipo = tipoController.text.trim();
      final novoValor = parseDoubleOpcional(valorController.text);
      final novaQuantidade = parseIntOpcional(quantidadeDialogController.text);

      if (novoTipo.isEmpty) {
        mostrarMensagem('O tipo de serviço não pode ficar vazio.');
        return;
      }

      setState(() {
        itens[index] = ItemOrcamento(
          tipoServico: novoTipo,
          precoUnitario: novoValor,
          quantidade: novaQuantidade,
        );
      });
    }
  }

  void excluirItem(int index) {
    setState(() {
      itens.removeAt(index);
    });
  }

  void aumentarQuantidade(int index) {
    setState(() {
      final item = itens[index];
      itens[index] = item.copyWith(quantidade: item.quantidade + 1);
    });
  }

  void diminuirQuantidade(int index) {
    setState(() {
      final item = itens[index];

      if (item.quantidade > 1) {
        itens[index] = item.copyWith(quantidade: item.quantidade - 1);
      } else {
        itens.removeAt(index);
      }
    });
  }

  Future<void> salvarEdicao() async {
    final atualizado = widget.orcamento.copyWith(
      nomeCliente: nomeClienteController.text.trim(),
      endereco: enderecoController.text.trim(),
      tecnico: tecnicoController.text.trim(),
      data: dataSelecionada,
      observacoes: observacoesController.text.trim(),
      formaPagamento: formaPagamentoController.text.trim(),
      desconto: descontoAtual,
      itens: List<ItemOrcamento>.from(itens),
    );

    await repository.salvarOrcamento(atualizado);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Orçamento atualizado com sucesso.')),
    );
  }

  Future<void> visualizarPdf() async {
    final orcamentoAtual = widget.orcamento.copyWith(
      nomeCliente: nomeClienteController.text.trim(),
      endereco: enderecoController.text.trim(),
      tecnico: tecnicoController.text.trim(),
      data: dataSelecionada,
      observacoes: observacoesController.text.trim(),
      formaPagamento: formaPagamentoController.text.trim(),
      desconto: descontoAtual,
      itens: List<ItemOrcamento>.from(itens),
    );

    final bytes = await PdfService.gerarPdf(orcamentoAtual);
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaPreviewPdf(
          bytes: bytes,
          titulo: 'Orçamento ${orcamentoAtual.nomeCliente}',
        ),
      ),
    );
  }

  Future<void> compartilharPdf() async {
    final orcamentoAtual = widget.orcamento.copyWith(
      nomeCliente: nomeClienteController.text.trim(),
      endereco: enderecoController.text.trim(),
      tecnico: tecnicoController.text.trim(),
      data: dataSelecionada,
      observacoes: observacoesController.text.trim(),
      formaPagamento: formaPagamentoController.text.trim(),
      desconto: descontoAtual,
      itens: List<ItemOrcamento>.from(itens),
    );

    final arquivo = await PdfService.salvarPdfNoDispositivo(orcamentoAtual);
    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: 'Segue o orçamento em PDF.',
      subject: 'Orçamento ${orcamentoAtual.nomeCliente}',
    );
  }

  void selecionarSugestao(ServicoCatalogo servico) {
    setState(() {
      tipoServicoController.text = servico.tipoServico;
      valorUnitarioController.text = servico.valorUnitario == 0
          ? ''
          : servico.valorUnitario.toStringAsFixed(2);
      sugestoes = [];
    });
  }

  void mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editar orçamento nº ${widget.orcamento.numero}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: nomeClienteController,
            decoration: const InputDecoration(labelText: 'Nome do cliente'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: enderecoController,
            decoration: const InputDecoration(labelText: 'Endereço'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: tecnicoController,
            decoration: const InputDecoration(labelText: 'Técnico'),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: selecionarData,
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Data'),
              child: Text(formatarData(dataSelecionada)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: formaPagamentoController,
            decoration: const InputDecoration(labelText: 'Forma de pagamento'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descontoController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Desconto',
              hintText: 'Opcional',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: observacoesController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Observações'),
          ),
          const SizedBox(height: 24),
          const Text(
            'Itens do orçamento',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: tipoServicoController,
            decoration: const InputDecoration(
              labelText: 'Tipo de serviço',
              hintText: 'Digite para receber sugestões',
            ),
          ),
          if (sugestoes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF2B3545)),
              ),
              child: Column(
                children: sugestoes.map((servico) {
                  return ListTile(
                    title: Text(servico.tipoServico),
                    subtitle: Text(formatarMoeda(servico.valorUnitario)),
                    onTap: () => selecionarSugestao(servico),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: valorUnitarioController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor unitário',
              hintText: 'Opcional',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: quantidadeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantidade',
              hintText: 'Opcional',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: adicionarItem,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar item'),
          ),
          const SizedBox(height: 18),
          if (itens.isEmpty)
            const Text('Nenhum item adicionado ainda.')
          else
            SizedBox(
              height: 320,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Tipo de serviço')),
                      DataColumn(label: Text('Preço unitário')),
                      DataColumn(label: Text('Qtd')),
                      DataColumn(label: Text('Valor')),
                      DataColumn(label: Text('Ações')),
                    ],
                    rows: List.generate(itens.length, (index) {
                      final item = itens[index];
                      return DataRow(
                        cells: [
                          DataCell(Text(item.tipoServico)),
                          DataCell(Text(formatarMoeda(item.precoUnitario))),
                          DataCell(
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () => diminuirQuantidade(index),
                                  icon: const Icon(Icons.remove),
                                ),
                                Text(item.quantidade.toString()),
                                IconButton(
                                  onPressed: () => aumentarQuantidade(index),
                                  icon: const Icon(Icons.add),
                                ),
                              ],
                            ),
                          ),
                          DataCell(Text(formatarMoeda(item.valor))),
                          DataCell(
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Editar preço/qtd',
                                  onPressed: () => editarItemRapido(index),
                                  icon: const Icon(Icons.tune),
                                ),
                                IconButton(
                                  tooltip: 'Editar completo',
                                  onPressed: () => editarItemCompleto(index),
                                  icon: const Icon(Icons.edit),
                                ),
                                IconButton(
                                  onPressed: () => excluirItem(index),
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Subtotal: ${formatarMoeda(subtotalAtual)}'),
                const SizedBox(height: 4),
                Text('Desconto: ${formatarMoeda(descontoAtual)}'),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF163A5F),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'Total final: ${formatarMoeda(totalFinalAtual)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: salvarEdicao,
                icon: const Icon(Icons.save),
                label: const Text('Salvar edição'),
              ),
              FilledButton.tonalIcon(
                onPressed: visualizarPdf,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Ver PDF'),
              ),
              FilledButton.tonalIcon(
                onPressed: compartilharPdf,
                icon: const Icon(Icons.share),
                label: const Text('Compartilhar PDF'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
