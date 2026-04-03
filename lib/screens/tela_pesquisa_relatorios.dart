import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/orcamento.dart';
import '../repositories/app_repository.dart';
import 'tela_editar_orcamento.dart';

class TelaPesquisaRelatorios extends StatefulWidget {
  const TelaPesquisaRelatorios({super.key});

  @override
  State<TelaPesquisaRelatorios> createState() => _TelaPesquisaRelatoriosState();
}

class _TelaPesquisaRelatoriosState extends State<TelaPesquisaRelatorios> {
  final AppRepository repository = AppRepository();
  final pesquisaController = TextEditingController();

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

  List<Orcamento> get resultados {
    final termo = pesquisaController.text.trim().toLowerCase();
    if (termo.isEmpty) return orcamentos;

    return orcamentos.where((o) {
      final numero = o.numero.toString();
      final nome = o.nomeCliente.toLowerCase();
      final data = formatarData(o.data).toLowerCase();

      return numero.contains(termo) ||
          nome.contains(termo) ||
          data.contains(termo);
    }).toList();
  }

  Future<void> abrirRelatorio(Orcamento orcamento) async {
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
      drawer: const _AppDrawerPesquisa(),
      appBar: AppBar(title: const Text('Pesquisar relatórios')),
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
          if (resultados.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('Nenhum relatório encontrado.')),
            )
          else
            ...resultados.map((orcamento) {
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  onTap: () => abrirRelatorio(orcamento),
                  title: Text(
                    '${orcamento.numero.toString().padLeft(4, '0')} - ${orcamento.nomeCliente}',
                  ),
                  subtitle: Text(
                    '${formatarData(orcamento.data)} • ${formatarMoeda(orcamento.total)}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _AppDrawerPesquisa extends StatelessWidget {
  const _AppDrawerPesquisa();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF111827),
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
            onTap: () => Navigator.pop(context),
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
