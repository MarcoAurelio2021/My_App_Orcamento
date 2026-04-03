import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/servico_catalogo.dart';
import '../repositories/app_repository.dart';

class TelaGerenciarServicos extends StatefulWidget {
  const TelaGerenciarServicos({super.key});

  @override
  State<TelaGerenciarServicos> createState() => _TelaGerenciarServicosState();
}

class _TelaGerenciarServicosState extends State<TelaGerenciarServicos> {
  final AppRepository repository = AppRepository();
  final nomeController = TextEditingController();
  final valorController = TextEditingController();

  List<ServicoCatalogo> servicos = [];
  ServicoCatalogo? servicoEmEdicao;
  String tipoValorSelecionado = 'valor';

  @override
  void initState() {
    super.initState();
    carregarDados();
  }

  @override
  void dispose() {
    nomeController.dispose();
    valorController.dispose();
    super.dispose();
  }

  void carregarDados() {
    setState(() {
      servicos = repository.carregarCatalogo();
    });
  }

  double parseDouble(String valor) {
    return double.tryParse(valor.replaceAll(',', '.')) ?? 0;
  }

  String formatarMoeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  String formatarValorCatalogo(ServicoCatalogo servico) {
    if (servico.isPercentual) {
      return '${servico.valorUnitario.toStringAsFixed(2)}%';
    }
    return formatarMoeda(servico.valorUnitario);
  }

  Future<void> salvarServico() async {
    final nome = nomeController.text.trim();
    final valor = parseDouble(valorController.text);

    if (nome.isEmpty || valor <= 0) {
      mostrarMensagem('Preencha nome do serviço e valor corretamente.');
      return;
    }

    final lista = repository.carregarCatalogo();

    if (servicoEmEdicao != null) {
      lista.removeWhere(
        (s) =>
            s.tipoServico.toLowerCase() ==
            servicoEmEdicao!.tipoServico.toLowerCase(),
      );
    }

    lista.add(
      ServicoCatalogo(
        tipoServico: nome,
        valorUnitario: valor,
        tipoValor: tipoValorSelecionado,
        criadoEm: servicoEmEdicao?.criadoEm ?? DateTime.now(),
      ),
    );

    await repository.salvarCatalogo(lista);
    limparCampos();
    carregarDados();
    mostrarMensagem(
      servicoEmEdicao == null
          ? 'Serviço criado com sucesso.'
          : 'Serviço atualizado com sucesso.',
    );
  }

  void editarServico(ServicoCatalogo servico) {
    setState(() {
      servicoEmEdicao = servico;
      nomeController.text = servico.tipoServico;
      valorController.text = servico.valorUnitario.toStringAsFixed(2);
      tipoValorSelecionado = servico.tipoValor;
    });
  }

  Future<void> excluirServico(ServicoCatalogo servico) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFFFF),
          title: const Text('Excluir serviço'),
          content: Text('Deseja excluir "${servico.tipoServico}"?'),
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

    await repository.excluirServico(servico.tipoServico);
    carregarDados();
    mostrarMensagem('Serviço excluído.');
  }

  void limparCampos() {
    setState(() {
      nomeController.clear();
      valorController.clear();
      servicoEmEdicao = null;
      tipoValorSelecionado = 'valor';
    });
  }

  void mostrarMensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const _AppDrawerServicos(),
      appBar: AppBar(title: const Text('Gerenciar tipos de serviço')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: nomeController,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de serviço',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: tipoValorSelecionado,
                      decoration: const InputDecoration(
                        labelText: 'Tipo do valor',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'valor',
                          child: Text('Valor fixo'),
                        ),
                        DropdownMenuItem(
                          value: 'percentual',
                          child: Text('Percentual (%)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          tipoValorSelecionado = value;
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
                        labelText: tipoValorSelecionado == 'percentual'
                            ? 'Percentual (%)'
                            : 'Valor unitário',
                        hintText: tipoValorSelecionado == 'percentual'
                            ? 'Ex.: 10 para 10%'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: salvarServico,
                          icon: const Icon(Icons.save),
                          label: Text(
                            servicoEmEdicao == null
                                ? 'Criar serviço'
                                : 'Salvar edição',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: limparCampos,
                          icon: const Icon(Icons.cleaning_services),
                          label: const Text('Limpar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Lista de serviços',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: servicos.isEmpty
                  ? const Center(
                      child: Text('Nenhum tipo de serviço cadastrado ainda.'),
                    )
                  : ListView.builder(
                      itemCount: servicos.length,
                      itemBuilder: (context, index) {
                        final servico = servicos[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            title: Text(servico.tipoServico),
                            subtitle: Text(formatarValorCatalogo(servico)),
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                IconButton(
                                  onPressed: () => editarServico(servico),
                                  icon: const Icon(Icons.edit),
                                ),
                                IconButton(
                                  onPressed: () => excluirServico(servico),
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppDrawerServicos extends StatelessWidget {
  const _AppDrawerServicos();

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
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/orcamentos-criados'),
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
            onTap: () => Navigator.pop(context),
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
