import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/item_orcamento.dart';
import '../models/orcamento.dart';
import '../repositories/app_repository.dart';
import '../services/pdf_service.dart';
import 'tela_editar_orcamento.dart';
import 'tela_preview_pdf.dart';

class TelaOrcamentosCriados extends StatefulWidget {
  const TelaOrcamentosCriados({super.key});

  @override
  State<TelaOrcamentosCriados> createState() => _TelaOrcamentosCriadosState();
}

class _TelaOrcamentosCriadosState extends State<TelaOrcamentosCriados> {
  final AppRepository repository = AppRepository();
  final TextEditingController pesquisaController = TextEditingController();

  List<Orcamento> orcamentos = [];

  @override
  void initState() {
    super.initState();
    carregarDados();
  }

  @override
  void dispose() {
    pesquisaController.dispose();
    super.dispose();
  }

  void carregarDados() {
    setState(() {
      orcamentos = repository.carregarOrcamentos();
    });
  }

  String formatarData(DateTime data) {
    return DateFormat('dd/MM/yyyy').format(data);
  }

  String formatarMoeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  String formatarValorEntradaItem(ItemOrcamento item) {
    if (item.isPercentual) {
      return '${item.precoUnitario.toStringAsFixed(2)}%';
    }
    return formatarMoeda(item.precoUnitario);
  }

  String formatarResumoDesconto(Orcamento orcamento) {
    if (orcamento.descontoTipo == Orcamento.descontoTipoPercentual) {
      return '${orcamento.desconto.toStringAsFixed(2)}%';
    }
    return formatarMoeda(orcamento.desconto);
  }

  List<Orcamento> get orcamentosFiltrados {
    final termo = pesquisaController.text.trim().toLowerCase();

    if (termo.isEmpty) return orcamentos;

    return orcamentos.where((orcamento) {
      final numero = orcamento.numero.toString();
      final cliente = orcamento.nomeCliente.toLowerCase();
      final data = formatarData(orcamento.data).toLowerCase();

      return numero.contains(termo) ||
          cliente.contains(termo) ||
          data.contains(termo);
    }).toList();
  }

  Future<void> excluirOrcamento(String id) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFFFF),
          title: const Text('Excluir orçamento'),
          content: const Text('Deseja realmente excluir este orçamento?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) return;

    await repository.excluirOrcamento(id);
    carregarDados();

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Orçamento excluído.')));
  }

  Future<void> _abrirPreviewPdf(
    Orcamento orcamento,
    bool mostrarDadosEmpresa,
  ) async {
    final dadosEmpresa = repository.carregarDadosEmpresa();

    if (mostrarDadosEmpresa && !dadosEmpresa.temAlgumDado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastre os dados da empresa para usar essa opção.'),
        ),
      );
      return;
    }

    final bytes = await PdfService.gerarPdf(
      orcamento,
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

  Future<void> _compartilharPdf(
    Orcamento orcamento,
    bool mostrarDadosEmpresa,
  ) async {
    final dadosEmpresa = repository.carregarDadosEmpresa();

    if (mostrarDadosEmpresa && !dadosEmpresa.temAlgumDado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastre os dados da empresa para usar essa opção.'),
        ),
      );
      return;
    }

    final arquivo = await PdfService.salvarPdfNoDispositivo(
      orcamento,
      mostrarDadosEmpresa: mostrarDadosEmpresa,
      dadosEmpresa: dadosEmpresa,
    );

    await Share.shareXFiles(
      [XFile(arquivo.path)],
      text: mostrarDadosEmpresa
          ? 'Segue o orçamento em PDF com os dados da empresa.'
          : 'Segue o orçamento em PDF.',
      subject: 'Orçamento ${orcamento.nomeCliente}',
    );
  }

  Future<void> visualizarPdf(Orcamento orcamento) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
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
                      _abrirPreviewPdf(orcamento, false);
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
                      _abrirPreviewPdf(orcamento, true);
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

  Future<void> compartilharPdf(Orcamento orcamento) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFFFFF),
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
                      _compartilharPdf(orcamento, false);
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
                      _compartilharPdf(orcamento, true);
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

  void compartilharTexto(Orcamento orcamento) {
    final buffer = StringBuffer();

    buffer.writeln('*ORÇAMENTO Nº ${orcamento.numero}*');
    buffer.writeln('Cliente: ${orcamento.nomeCliente}');
    buffer.writeln('Endereço: ${orcamento.endereco}');
    buffer.writeln('Data: ${formatarData(orcamento.data)}');
    buffer.writeln('Técnico: ${orcamento.tecnico}');
    buffer.writeln(
      'Forma de pagamento: ${orcamento.formaPagamento.isEmpty ? "Não informada" : orcamento.formaPagamento}',
    );
    buffer.writeln(
      'Desconto: ${formatarMoeda(orcamento.descontoCalculado)} (${formatarResumoDesconto(orcamento)})',
    );

    if (orcamento.observacoes.trim().isNotEmpty) {
      buffer.writeln('Observações: ${orcamento.observacoes}');
    }

    buffer.writeln();

    for (final item in orcamento.itens) {
      buffer.writeln(
        '- ${item.tipoServico} | ${formatarValorEntradaItem(item)} | ${item.quantidade} | ${formatarMoeda(orcamento.calcularValorItem(item))}',
      );
    }

    buffer.writeln();
    buffer.writeln('Subtotal: ${formatarMoeda(orcamento.subtotal)}');
    buffer.writeln('Total final: ${formatarMoeda(orcamento.total)}');

    Share.share(buffer.toString());
  }

  Future<void> editarOrcamento(Orcamento orcamento) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaEditarOrcamento(orcamento: orcamento),
      ),
    );

    carregarDados();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const _AppDrawerCriados(),
      appBar: AppBar(title: const Text('Orçamentos criados')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: pesquisaController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Pesquisar por número, cliente ou data',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (orcamentosFiltrados.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('Nenhum orçamento encontrado.')),
            )
          else
            ...orcamentosFiltrados.map((orcamento) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  title: Text(
                    '${orcamento.numero.toString().padLeft(4, '0')} - ${orcamento.nomeCliente}',
                  ),
                  subtitle: Text(
                    '${formatarData(orcamento.data)} • ${formatarMoeda(orcamento.total)}',
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Endereço: ${orcamento.endereco}'),
                          Text('Técnico: ${orcamento.tecnico}'),
                          Text('Data: ${formatarData(orcamento.data)}'),
                          Text(
                            'Forma de pagamento: ${orcamento.formaPagamento.isEmpty ? "Não informada" : orcamento.formaPagamento}',
                          ),
                          Text(
                            'Desconto: ${formatarMoeda(orcamento.descontoCalculado)} (${formatarResumoDesconto(orcamento)})',
                          ),
                          if (orcamento.observacoes.trim().isNotEmpty)
                            Text('Observações: ${orcamento.observacoes}'),
                          const SizedBox(height: 12),
                          if (orcamento.itens.isEmpty)
                            const Text('Nenhum item neste orçamento.')
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columns: const [
                                  DataColumn(label: Text('Tipo de serviço')),
                                  DataColumn(label: Text('Valor/percentual')),
                                  DataColumn(label: Text('Qtd')),
                                  DataColumn(label: Text('Valor')),
                                ],
                                rows: orcamento.itens.map((item) {
                                  return DataRow(
                                    cells: [
                                      DataCell(Text(item.tipoServico)),
                                      DataCell(
                                        Text(formatarValorEntradaItem(item)),
                                      ),
                                      DataCell(
                                        Text(item.quantidade.toString()),
                                      ),
                                      DataCell(
                                        Text(
                                          formatarMoeda(
                                            orcamento.calcularValorItem(item),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Subtotal: ${formatarMoeda(orcamento.subtotal)}',
                                ),
                                Text(
                                  'Desconto: ${formatarMoeda(orcamento.descontoCalculado)} (${formatarResumoDesconto(orcamento)})',
                                ),
                                Text(
                                  'Total final: ${formatarMoeda(orcamento.total)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () => editarOrcamento(orcamento),
                                icon: const Icon(Icons.edit),
                                label: const Text('Editar'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => visualizarPdf(orcamento),
                                icon: const Icon(Icons.picture_as_pdf),
                                label: const Text('Ver PDF'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => compartilharPdf(orcamento),
                                icon: const Icon(Icons.share),
                                label: const Text('Compartilhar PDF'),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => compartilharTexto(orcamento),
                                icon: const Icon(Icons.message),
                                label: const Text('Compartilhar texto'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => excluirOrcamento(orcamento.id),
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                label: const Text('Excluir'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AppDrawerCriados extends StatelessWidget {
  const _AppDrawerCriados();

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
            onTap: () => Navigator.pushReplacementNamed(context, '/'),
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Orçamentos criados'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.search),
            title: const Text('Pesquisar relatórios'),
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/pesquisa-relatorios'),
          ),
          ListTile(
            leading: const Icon(Icons.build),
            title: const Text('Gerenciar tipos de serviço'),
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/gerenciar-servicos'),
          ),
          ListTile(
            leading: const Icon(Icons.business),
            title: const Text('Dados da empresa'),
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/dados-empresa'),
          ),
        ],
      ),
    );
  }
}
