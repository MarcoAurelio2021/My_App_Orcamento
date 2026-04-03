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

  String tipoDescontoSelecionado = Orcamento.descontoTipoValor;
  String tipoValorItemSelecionado = ItemOrcamento.tipoValorMonetario;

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
    tipoDescontoSelecionado = widget.orcamento.descontoTipo;

    itens = widget.orcamento.itens.map((item) => item.copyWith()).toList();
    itens = mesclarItensDuplicados(itens);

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

  String normalizarTipoServico(String valor) {
    return valor.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  double parseDoubleOpcional(String valor) {
    final texto = valor.trim();
    if (texto.isEmpty) return 0;

    final numero = double.tryParse(texto.replaceAll(',', '.')) ?? 0;
    return numero < 0 ? 0 : numero;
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

  String get rotuloValorItem {
    return tipoValorItemSelecionado == ItemOrcamento.tipoValorPercentual
        ? 'Percentual (%)'
        : 'Valor unitário';
  }

  String get dicaValorItem {
    return tipoValorItemSelecionado == ItemOrcamento.tipoValorPercentual
        ? 'Ex.: 10 para 10%'
        : 'Opcional';
  }

  String get rotuloDesconto {
    return tipoDescontoSelecionado == Orcamento.descontoTipoPercentual
        ? 'Desconto (%)'
        : 'Desconto';
  }

  double get descontoAtual => parseDoubleOpcional(descontoController.text);

  double get subtotalBaseAtual {
    return itens
        .where((item) => !item.isPercentual)
        .fold(
          0.0,
          (soma, item) => soma + (item.precoUnitario * item.quantidade),
        );
  }

  double calcularValorItem(ItemOrcamento item) {
    if (item.isPercentual) {
      return subtotalBaseAtual * (item.precoUnitario / 100) * item.quantidade;
    }
    return item.precoUnitario * item.quantidade;
  }

  double get subtotalAtual {
    return itens.fold(0.0, (soma, item) => soma + calcularValorItem(item));
  }

  double get descontoCalculadoAtual {
    if (tipoDescontoSelecionado == Orcamento.descontoTipoPercentual) {
      return subtotalAtual * (descontoAtual / 100);
    }
    return descontoAtual;
  }

  double get totalFinalAtual {
    final resultado = subtotalAtual - descontoCalculadoAtual;
    return resultado < 0 ? 0 : resultado;
  }

  String formatarValorEntradaItem(ItemOrcamento item) {
    if (item.isPercentual) {
      return '${item.precoUnitario.toStringAsFixed(2)}%';
    }
    return formatarMoeda(item.precoUnitario);
  }

  String formatarResumoDesconto() {
    if (tipoDescontoSelecionado == Orcamento.descontoTipoPercentual) {
      return '${descontoAtual.toStringAsFixed(2)}%';
    }
    return formatarMoeda(descontoAtual);
  }

  String formatarValorSugestao(ServicoCatalogo servico) {
    if (servico.isPercentual) {
      return '${servico.valorUnitario.toStringAsFixed(2)}%';
    }
    return formatarMoeda(servico.valorUnitario);
  }

  void atualizarOuAdicionarNoCatalogo(
    String tipo,
    double valor,
    String tipoValor,
  ) {
    final chave = normalizarTipoServico(tipo);

    final indexCatalogo = catalogo.indexWhere(
      (s) => normalizarTipoServico(s.tipoServico) == chave,
    );

    if (indexCatalogo >= 0) {
      final atual = catalogo[indexCatalogo];
      catalogo[indexCatalogo] = atual.copyWith(
        tipoServico: tipo.trim(),
        valorUnitario: valor > 0 ? valor : atual.valorUnitario,
        tipoValor: tipoValor,
      );
    } else {
      catalogo.add(
        ServicoCatalogo(
          tipoServico: tipo.trim(),
          valorUnitario: valor,
          tipoValor: tipoValor,
          criadoEm: DateTime.now(),
        ),
      );
    }

    catalogo.sort(
      (a, b) =>
          a.tipoServico.toLowerCase().compareTo(b.tipoServico.toLowerCase()),
    );
  }

  List<ItemOrcamento> mesclarItensDuplicados(List<ItemOrcamento> origem) {
    final mapa = <String, ItemOrcamento>{};

    for (final item in origem) {
      final chave = normalizarTipoServico(item.tipoServico);

      if (mapa.containsKey(chave)) {
        final existente = mapa[chave]!;
        mapa[chave] = existente.copyWith(
          quantidade: existente.quantidade + item.quantidade,
          precoUnitario: item.precoUnitario > 0
              ? item.precoUnitario
              : existente.precoUnitario,
          tipoValor: item.tipoValor,
          tipoServico: item.tipoServico.trim(),
        );
      } else {
        mapa[chave] = item.copyWith(tipoServico: item.tipoServico.trim());
      }
    }

    return mapa.values.toList();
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
    final tipoValor = tipoValorItemSelecionado;

    if (tipo.isEmpty) {
      mostrarMensagem('Preencha pelo menos o tipo de serviço.');
      return;
    }

    final tipoNormalizado = normalizarTipoServico(tipo);

    final indexExistente = itens.indexWhere(
      (item) => normalizarTipoServico(item.tipoServico) == tipoNormalizado,
    );

    if (indexExistente >= 0) {
      final itemExistente = itens[indexExistente];

      setState(() {
        itens[indexExistente] = itemExistente.copyWith(
          quantidade: itemExistente.quantidade + quantidade,
          precoUnitario: valor > 0 ? valor : itemExistente.precoUnitario,
          tipoValor: tipoValor,
          tipoServico: tipo,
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
            tipoValor: tipoValor,
          ),
        );
        sugestoes = [];
      });
    }

    atualizarOuAdicionarNoCatalogo(tipo, valor, tipoValor);
    await repository.salvarCatalogo(catalogo);

    tipoServicoController.clear();
    valorUnitarioController.clear();
    quantidadeController.text = '1';

    setState(() {
      tipoValorItemSelecionado = ItemOrcamento.tipoValorMonetario;
    });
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
                decoration: InputDecoration(
                  labelText: item.isPercentual
                      ? 'Percentual (%)'
                      : 'Valor unitário',
                  hintText: item.isPercentual ? 'Ex.: 10 para 10%' : 'Opcional',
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
          tipoValor: item.tipoValor,
        );
      });

      atualizarOuAdicionarNoCatalogo(
        item.tipoServico,
        novoValor,
        item.tipoValor,
      );
      await repository.salvarCatalogo(catalogo);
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

    String tipoValorDialogo = item.tipoValor;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1F29),
          title: const Text('Editar item completo'),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: tipoController,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de serviço',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: tipoValorDialogo,
                      decoration: const InputDecoration(
                        labelText: 'Tipo do valor',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: ItemOrcamento.tipoValorMonetario,
                          child: Text('Valor fixo'),
                        ),
                        DropdownMenuItem(
                          value: ItemOrcamento.tipoValorPercentual,
                          child: Text('Percentual (%)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setStateDialog(() {
                          tipoValorDialogo = value;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: valorController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText:
                            tipoValorDialogo ==
                                ItemOrcamento.tipoValorPercentual
                            ? 'Percentual (%)'
                            : 'Valor unitário',
                        hintText:
                            tipoValorDialogo ==
                                ItemOrcamento.tipoValorPercentual
                            ? 'Ex.: 10 para 10%'
                            : 'Opcional',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: quantidadeDialogController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade',
                      ),
                    ),
                  ],
                ),
              );
            },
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
        final atualizados = List<ItemOrcamento>.from(itens);
        atualizados[index] = ItemOrcamento(
          tipoServico: novoTipo,
          precoUnitario: novoValor,
          quantidade: novaQuantidade,
          tipoValor: tipoValorDialogo,
        );
        itens = mesclarItensDuplicados(atualizados);
      });

      atualizarOuAdicionarNoCatalogo(novoTipo, novoValor, tipoValorDialogo);
      await repository.salvarCatalogo(catalogo);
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
    if (nomeClienteController.text.trim().isEmpty ||
        enderecoController.text.trim().isEmpty ||
        tecnicoController.text.trim().isEmpty) {
      mostrarMensagem('Preencha nome do cliente, endereço e técnico.');
      return;
    }

    if (itens.isEmpty) {
      mostrarMensagem('Adicione pelo menos um item antes de salvar.');
      return;
    }

    final itensTratados = mesclarItensDuplicados(itens);

    final atualizado = widget.orcamento.copyWith(
      nomeCliente: nomeClienteController.text.trim(),
      endereco: enderecoController.text.trim(),
      tecnico: tecnicoController.text.trim(),
      data: dataSelecionada,
      observacoes: observacoesController.text.trim(),
      formaPagamento: formaPagamentoController.text.trim(),
      desconto: descontoAtual,
      descontoTipo: tipoDescontoSelecionado,
      itens: itensTratados.map((item) => item.copyWith()).toList(),
    );

    await repository.salvarOrcamento(atualizado);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Orçamento atualizado com sucesso.')),
    );
  }

  Orcamento get _orcamentoAtual => widget.orcamento.copyWith(
    nomeCliente: nomeClienteController.text.trim(),
    endereco: enderecoController.text.trim(),
    tecnico: tecnicoController.text.trim(),
    data: dataSelecionada,
    observacoes: observacoesController.text.trim(),
    formaPagamento: formaPagamentoController.text.trim(),
    desconto: descontoAtual,
    descontoTipo: tipoDescontoSelecionado,
    itens: itens.map((item) => item.copyWith()).toList(),
  );

  Future<void> _abrirPreviewPdf(bool mostrarDadosEmpresa) async {
    final orcamentoAtual = _orcamentoAtual;
    final dadosEmpresa = repository.carregarDadosEmpresa();

    if (mostrarDadosEmpresa && !dadosEmpresa.temAlgumDado) {
      mostrarMensagem('Cadastre os dados da empresa para usar essa opção.');
      return;
    }

    final bytes = await PdfService.gerarPdf(
      orcamentoAtual,
      mostrarDadosEmpresa: mostrarDadosEmpresa,
      dadosEmpresa: dadosEmpresa,
    );

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaPreviewPdf(
          bytes: bytes,
          titulo: mostrarDadosEmpresa
              ? 'PDF com dados da empresa'
              : 'PDF sem dados da empresa',
        ),
      ),
    );
  }

  Future<void> _compartilharPdf(bool mostrarDadosEmpresa) async {
    final orcamentoAtual = _orcamentoAtual;
    final dadosEmpresa = repository.carregarDadosEmpresa();

    if (mostrarDadosEmpresa && !dadosEmpresa.temAlgumDado) {
      mostrarMensagem('Cadastre os dados da empresa para usar essa opção.');
      return;
    }

    final arquivo = await PdfService.salvarPdfNoDispositivo(
      orcamentoAtual,
      mostrarDadosEmpresa: mostrarDadosEmpresa,
      dadosEmpresa: dadosEmpresa,
    );

    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: mostrarDadosEmpresa
          ? 'Segue o orçamento em PDF com os dados da empresa.'
          : 'Segue o orçamento em PDF.',
      subject: 'Orçamento ${orcamentoAtual.nomeCliente}',
    );
  }

  Future<void> _mostrarOpcoesVisualizarPdf() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1F29),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ver PDF',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _abrirPreviewPdf(false);
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Sem dados da empresa'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(context);
                      _abrirPreviewPdf(true);
                    },
                    icon: const Icon(Icons.business),
                    label: const Text('Com dados da empresa'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _mostrarOpcoesCompartilharPdf() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1F29),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Compartilhar PDF',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _compartilharPdf(false);
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('Sem dados da empresa'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.pop(context);
                      _compartilharPdf(true);
                    },
                    icon: const Icon(Icons.business),
                    label: const Text('Com dados da empresa'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void selecionarSugestao(ServicoCatalogo servico) {
    setState(() {
      tipoServicoController.text = servico.tipoServico;
      valorUnitarioController.text = servico.valorUnitario == 0
          ? ''
          : servico.valorUnitario.toStringAsFixed(2);
      tipoValorItemSelecionado = servico.tipoValor;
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
          DropdownButtonFormField<String>(
            value: tipoDescontoSelecionado,
            decoration: const InputDecoration(labelText: 'Tipo do desconto'),
            items: const [
              DropdownMenuItem(
                value: Orcamento.descontoTipoValor,
                child: Text('Valor fixo'),
              ),
              DropdownMenuItem(
                value: Orcamento.descontoTipoPercentual,
                child: Text('Percentual (%)'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                tipoDescontoSelecionado = value;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descontoController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: rotuloDesconto,
              hintText:
                  tipoDescontoSelecionado == Orcamento.descontoTipoPercentual
                  ? 'Ex.: 10 para 10%'
                  : 'Opcional',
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
                    subtitle: Text(formatarValorSugestao(servico)),
                    onTap: () => selecionarSugestao(servico),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: tipoValorItemSelecionado,
            decoration: const InputDecoration(
              labelText: 'Tipo do valor do item',
            ),
            items: const [
              DropdownMenuItem(
                value: ItemOrcamento.tipoValorMonetario,
                child: Text('Valor fixo'),
              ),
              DropdownMenuItem(
                value: ItemOrcamento.tipoValorPercentual,
                child: Text('Percentual (%)'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                tipoValorItemSelecionado = value;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: valorUnitarioController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: rotuloValorItem,
              hintText: dicaValorItem,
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
                      DataColumn(label: Text('Valor/percentual')),
                      DataColumn(label: Text('Qtd')),
                      DataColumn(label: Text('Valor')),
                      DataColumn(label: Text('Ações')),
                    ],
                    rows: List.generate(itens.length, (index) {
                      final item = itens[index];

                      return DataRow(
                        cells: [
                          DataCell(Text(item.tipoServico)),
                          DataCell(Text(formatarValorEntradaItem(item))),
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
                          DataCell(
                            Text(formatarMoeda(calcularValorItem(item))),
                          ),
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
                Text(
                  'Desconto aplicado: ${formatarMoeda(descontoCalculadoAtual)} (${formatarResumoDesconto()})',
                ),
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
                onPressed: _mostrarOpcoesVisualizarPdf,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Ver PDF'),
              ),
              FilledButton.tonalIcon(
                onPressed: _mostrarOpcoesCompartilharPdf,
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
