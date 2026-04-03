import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/item_orcamento.dart';
import '../models/orcamento.dart';
import '../models/servico_catalogo.dart';
import '../repositories/app_repository.dart';

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  final AppRepository repository = AppRepository();

  final nomeClienteController = TextEditingController();
  final enderecoController = TextEditingController();
  final tecnicoController = TextEditingController();
  final tipoServicoController = TextEditingController();
  final valorUnitarioController = TextEditingController();
  final quantidadeController = TextEditingController(text: '1');
  final observacoesController = TextEditingController();
  final formaPagamentoController = TextEditingController();
  final descontoController = TextEditingController();

  DateTime dataSelecionada = DateTime.now();
  List<ItemOrcamento> itens = [];
  List<ServicoCatalogo> catalogo = [];
  List<ServicoCatalogo> sugestoes = [];
  bool orcamentoEmAndamento = false;
  int numeroAtualOrcamento = 1;
  String? orcamentoIdEmEdicao;
  String tipoDescontoSelecionado = Orcamento.descontoTipoValor;
  String tipoValorItemSelecionado = ItemOrcamento.tipoValorMonetario;

  @override
  void initState() {
    super.initState();
    carregarDados();
    tipoServicoController.addListener(_atualizarSugestoes);
  }

  @override
  void dispose() {
    nomeClienteController.dispose();
    enderecoController.dispose();
    tecnicoController.dispose();
    tipoServicoController.dispose();
    valorUnitarioController.dispose();
    quantidadeController.dispose();
    observacoesController.dispose();
    formaPagamentoController.dispose();
    descontoController.dispose();
    super.dispose();
  }

  Future<void> carregarDados() async {
    final catalogoCarregado = repository.carregarCatalogo();
    final tecnicoPadrao = repository.carregarTecnicoPadrao();
    final proximoNumero = repository.obterProximoNumeroOrcamento();

    if (!mounted) return;

    setState(() {
      catalogo = catalogoCarregado;
      tecnicoController.text = tecnicoPadrao;
      numeroAtualOrcamento = proximoNumero;
    });
  }

  void _atualizarSugestoes() {
    final termo = tipoServicoController.text.trim().toLowerCase();

    if (termo.isEmpty || !camposCabecalhoValidos || !orcamentoEmAndamento) {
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

  double get subtotalBaseAtual => itens
      .where((item) => !item.isPercentual)
      .fold(0, (soma, item) => soma + (item.precoUnitario * item.quantidade));

  double calcularValorItem(ItemOrcamento item) {
    if (item.isPercentual) {
      return subtotalBaseAtual * (item.precoUnitario / 100) * item.quantidade;
    }
    return item.precoUnitario * item.quantidade;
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

  double get descontoCalculadoAtual {
    if (tipoDescontoSelecionado == Orcamento.descontoTipoPercentual) {
      return subtotalAtual * (descontoAtual / 100);
    }
    return descontoAtual;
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
        );
      } else {
        mapa[chave] = item.copyWith(tipoServico: item.tipoServico.trim());
      }
    }

    return mapa.values.toList();
  }

  String formatarMoeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  String formatarData(DateTime data) {
    return DateFormat('dd/MM/yyyy').format(data);
  }

  double get descontoAtual => parseDoubleOpcional(descontoController.text);

  bool get camposCabecalhoValidos {
    return nomeClienteController.text.trim().isNotEmpty &&
        enderecoController.text.trim().isNotEmpty &&
        tecnicoController.text.trim().isNotEmpty;
  }

  bool get podeEditarCabecalho => !orcamentoEmAndamento && itens.isEmpty;

  Future<void> selecionarData() async {
    if (!podeEditarCabecalho) return;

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

  Future<void> salvarTecnicoPadrao() async {
    await repository.salvarTecnicoPadrao(tecnicoController.text.trim());
  }

  void iniciarOrcamento() {
    if (!camposCabecalhoValidos) {
      mostrarMensagem(
        'Preencha nome do cliente, endereço, técnico e data para iniciar o orçamento.',
      );
      return;
    }

    setState(() {
      orcamentoEmAndamento = true;
    });
  }

  Future<void> adicionarItem() async {
    if (!orcamentoEmAndamento) {
      mostrarMensagem('Inicie o orçamento antes de adicionar itens.');
      return;
    }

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
        );
        sugestoes = [];
      });
    } else {
      final item = ItemOrcamento(
        tipoServico: tipo,
        precoUnitario: valor,
        quantidade: quantidade,
        tipoValor: tipoValor,
      );

      setState(() {
        itens.add(item);
        sugestoes = [];
      });
    }

    atualizarOuAdicionarNoCatalogo(tipo, valor, tipoValor);

    await repository.salvarCatalogo(catalogo);

    tipoServicoController.clear();
    valorUnitarioController.clear();
    quantidadeController.text = '1';
    tipoValorItemSelecionado = ItemOrcamento.tipoValorMonetario;
  }

  void removerItem(int index) {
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
    String tipoValorDialogo = item.tipoValor;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFFFF),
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
          backgroundColor: const Color(0xFFFFFFFF),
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
                      decoration: const InputDecoration(
                        labelText: 'Tipo do valor',
                      ),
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

  Future<void> salvarOrcamento() async {
    if (!orcamentoEmAndamento) {
      mostrarMensagem('Inicie o orçamento antes de salvar.');
      return;
    }

    if (!camposCabecalhoValidos || itens.isEmpty) {
      mostrarMensagem(
        'Preencha o cabeçalho e adicione pelo menos um item antes de salvar.',
      );
      return;
    }

    itens = mesclarItensDuplicados(itens);

    final bool editando = orcamentoIdEmEdicao != null;

    final orcamento = Orcamento(
      id:
          orcamentoIdEmEdicao ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      numero: numeroAtualOrcamento,
      nomeCliente: nomeClienteController.text.trim(),
      endereco: enderecoController.text.trim(),
      tecnico: tecnicoController.text.trim(),
      data: dataSelecionada,
      observacoes: observacoesController.text.trim(),
      formaPagamento: formaPagamentoController.text.trim(),
      desconto: descontoAtual,
      descontoTipo: tipoDescontoSelecionado,
      itens: List<ItemOrcamento>.from(itens),
    );

    await repository.salvarOrcamento(orcamento);
    await salvarTecnicoPadrao();

    if (!editando) {
      await repository.avancarNumeroOrcamento();
    }

    cancelarOrcamento(recarregarNumero: true);
    mostrarMensagem(
      editando
          ? 'Orçamento atualizado com sucesso.'
          : 'Orçamento salvo com sucesso.',
    );
  }

  Future<void> confirmarCancelarOrcamento() async {
    if (!orcamentoEmAndamento) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFFFF),
          title: const Text('Cancelar orçamento'),
          content: const Text(
            'Deseja realmente cancelar o orçamento em andamento? Os dados não salvos serão perdidos.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancelar orçamento'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      cancelarOrcamento(recarregarNumero: true);
      mostrarMensagem('Orçamento cancelado.');
    }
  }

  void cancelarOrcamento({bool recarregarNumero = false}) {
    final tecnicoPadrao = repository.carregarTecnicoPadrao();

    setState(() {
      nomeClienteController.clear();
      enderecoController.clear();
      tecnicoController.text = tecnicoPadrao;
      tipoServicoController.clear();
      valorUnitarioController.clear();
      quantidadeController.text = '1';
      observacoesController.clear();
      formaPagamentoController.clear();
      descontoController.clear();
      dataSelecionada = DateTime.now();
      itens = [];
      sugestoes = [];
      orcamentoEmAndamento = false;
      orcamentoIdEmEdicao = null;
      if (recarregarNumero) {
        numeroAtualOrcamento = repository.obterProximoNumeroOrcamento();
      }
    });
  }

  double get subtotalAtual =>
      itens.fold(0, (soma, item) => soma + calcularValorItem(item));

  double get totalFinalAtual {
    final resultado = subtotalAtual - descontoCalculadoAtual;
    return resultado < 0 ? 0 : resultado;
  }

  void mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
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

  @override
  Widget build(BuildContext context) {
    final itensLiberados = orcamentoEmAndamento && camposCabecalhoValidos;

    return Scaffold(
      drawer: const _AppDrawer(),
      appBar: AppBar(
        title: Text(
          orcamentoEmAndamento
              ? 'Orçamento nº $numeroAtualOrcamento'
              : 'Tela principal',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tituloSecao('Cadastro de orçamento'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Número do orçamento: ${numeroAtualOrcamento.toString().padLeft(4, '0')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nomeClienteController,
                    enabled: podeEditarCabecalho,
                    decoration: const InputDecoration(
                      labelText: 'Nome do cliente',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: enderecoController,
                    enabled: podeEditarCabecalho,
                    decoration: const InputDecoration(labelText: 'Endereço'),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tecnicoController,
                    enabled: podeEditarCabecalho,
                    decoration: const InputDecoration(labelText: 'Técnico'),
                    onChanged: (_) {
                      salvarTecnicoPadrao();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: podeEditarCabecalho ? selecionarData : null,
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Data'),
                      child: Text(formatarData(dataSelecionada)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: formaPagamentoController,
                    enabled: orcamentoEmAndamento || podeEditarCabecalho,
                    decoration: const InputDecoration(
                      labelText: 'Forma de pagamento',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: tipoDescontoSelecionado,
                    decoration: const InputDecoration(
                      labelText: 'Tipo do desconto',
                    ),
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
                    onChanged: (orcamentoEmAndamento || podeEditarCabecalho)
                        ? (value) {
                            if (value == null) return;
                            setState(() {
                              tipoDescontoSelecionado = value;
                            });
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descontoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    enabled: orcamentoEmAndamento || podeEditarCabecalho,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: rotuloDesconto,
                      hintText:
                          tipoDescontoSelecionado ==
                              Orcamento.descontoTipoPercentual
                          ? 'Ex.: 10 para 10%'
                          : 'Opcional',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: observacoesController,
                    enabled: orcamentoEmAndamento || podeEditarCabecalho,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Observações'),
                  ),
                  const SizedBox(height: 16),
                  if (!orcamentoEmAndamento)
                    FilledButton.icon(
                      onPressed: camposCabecalhoValidos
                          ? iniciarOrcamento
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Iniciar orçamento'),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC7D2FE),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Orçamento em andamento. Continue adicionando itens ou salve/cancele.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _tituloSecao('Relatório do orçamento'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: tipoServicoController,
                    enabled: itensLiberados,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de serviço',
                      hintText: 'Digite para receber sugestões',
                    ),
                  ),
                  if (sugestoes.isNotEmpty && itensLiberados) ...[
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F7FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFD6DEFF)),
                      ),
                      child: Column(
                        children: sugestoes.map((servico) {
                          return ListTile(
                            title: Text(servico.tipoServico),
                            subtitle: Text(
                              servico.isPercentual
                                  ? '${servico.valorUnitario.toStringAsFixed(2)}%'
                                  : formatarMoeda(servico.valorUnitario),
                            ),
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
                    onChanged: itensLiberados
                        ? (value) {
                            if (value == null) return;
                            setState(() {
                              tipoValorItemSelecionado = value;
                            });
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: valorUnitarioController,
                    enabled: itensLiberados,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: rotuloValorItem,
                      hintText: dicaValorItem,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: quantidadeController,
                    enabled: itensLiberados,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Quantidade',
                      hintText: 'Opcional',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: itensLiberados ? adicionarItem : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar item'),
                  ),
                  const SizedBox(height: 18),
                  if (itens.isEmpty)
                    const Text('Nenhum item adicionado ainda.')
                  else
                    SizedBox(
                      height: 300,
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
                                  DataCell(
                                    Text(formatarValorEntradaItem(item)),
                                  ),
                                  DataCell(
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed: () =>
                                              diminuirQuantidade(index),
                                          icon: const Icon(Icons.remove),
                                        ),
                                        Text(item.quantidade.toString()),
                                        IconButton(
                                          onPressed: () =>
                                              aumentarQuantidade(index),
                                          icon: const Icon(Icons.add),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      formatarMoeda(calcularValorItem(item)),
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      children: [
                                        IconButton(
                                          tooltip: 'Editar preço/qtd',
                                          onPressed: () =>
                                              editarItemRapido(index),
                                          icon: const Icon(Icons.tune),
                                        ),
                                        IconButton(
                                          tooltip: 'Editar completo',
                                          onPressed: () =>
                                              editarItemCompleto(index),
                                          icon: const Icon(Icons.edit),
                                        ),
                                        IconButton(
                                          onPressed: () => removerItem(index),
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
                            color: const Color(0xFFFDE68A),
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
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: orcamentoEmAndamento
                            ? salvarOrcamento
                            : null,
                        icon: const Icon(Icons.save),
                        label: const Text('Salvar orçamento'),
                      ),
                      OutlinedButton.icon(
                        onPressed: orcamentoEmAndamento
                            ? confirmarCancelarOrcamento
                            : null,
                        icon: const Icon(Icons.cancel),
                        label: const Text('Cancelar orçamento'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _tituloSecao('Histórico de tipos de serviços'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: catalogo.isEmpty
                  ? const Text('Nenhum tipo de serviço cadastrado ainda.')
                  : SizedBox(
                      height: 260,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Tipo de serviço')),
                              DataColumn(label: Text('Valor unitário')),
                            ],
                            rows: catalogo.map((servico) {
                              return DataRow(
                                cells: [
                                  DataCell(Text(servico.tipoServico)),
                                  DataCell(
                                    Text(formatarMoeda(servico.valorUnitario)),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tituloSecao(String texto) {
    return Text(
      texto,
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1E293B),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF5F7FF),
      child: ListView(
        children: [
          const DrawerHeader(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Menu',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Tela principal'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/');
            },
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Orçamentos criados'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/orcamentos-criados');
            },
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: const Text('Pesquisar relatórios'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/pesquisa-relatorios');
            },
          ),
          ListTile(
            leading: const Icon(Icons.build),
            title: const Text('Gerenciar tipos de serviço'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/gerenciar-servicos');
            },
          ),
          ListTile(
            leading: const Icon(Icons.business),
            title: const Text('Dados da empresa'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/dados-empresa');
            },
          ),
        ],
      ),
    );
  }
}
