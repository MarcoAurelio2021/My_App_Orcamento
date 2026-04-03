import 'package:flutter/material.dart';

import '../models/dados_empresa.dart';
import '../repositories/app_repository.dart';

class TelaDadosEmpresa extends StatefulWidget {
  const TelaDadosEmpresa({super.key});

  @override
  State<TelaDadosEmpresa> createState() => _TelaDadosEmpresaState();
}

class _TelaDadosEmpresaState extends State<TelaDadosEmpresa> {
  final AppRepository repository = AppRepository();

  late final TextEditingController nomeEmpresaController;
  late final TextEditingController cnpjController;
  late final TextEditingController telefoneController;
  late final TextEditingController emailController;
  late final TextEditingController enderecoController;

  @override
  void initState() {
    super.initState();
    final dados = repository.carregarDadosEmpresa();
    nomeEmpresaController = TextEditingController(text: dados.nomeEmpresa);
    cnpjController = TextEditingController(text: dados.cnpj);
    telefoneController = TextEditingController(text: dados.telefone);
    emailController = TextEditingController(text: dados.email);
    enderecoController = TextEditingController(text: dados.endereco);
  }

  @override
  void dispose() {
    nomeEmpresaController.dispose();
    cnpjController.dispose();
    telefoneController.dispose();
    emailController.dispose();
    enderecoController.dispose();
    super.dispose();
  }

  Future<void> salvar() async {
    final dados = DadosEmpresa(
      nomeEmpresa: nomeEmpresaController.text.trim(),
      cnpj: cnpjController.text.trim(),
      telefone: telefoneController.text.trim(),
      email: emailController.text.trim(),
      endereco: enderecoController.text.trim(),
    );

    await repository.salvarDadosEmpresa(dados);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dados da empresa salvos com sucesso.')),
    );
  }

  Future<void> limpar() async {
    nomeEmpresaController.clear();
    cnpjController.clear();
    telefoneController.clear();
    emailController.clear();
    enderecoController.clear();
    await repository.salvarDadosEmpresa(const DadosEmpresa());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dados da empresa removidos.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const _AppDrawerDadosEmpresa(),
      appBar: AppBar(title: const Text('Dados da empresa')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Esses dados serão usados apenas quando você escolher gerar ou compartilhar o PDF com os dados da empresa.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nomeEmpresaController,
                    decoration: const InputDecoration(
                      labelText: 'Nome da empresa',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: cnpjController,
                    decoration: const InputDecoration(labelText: 'CNPJ'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telefoneController,
                    decoration: const InputDecoration(labelText: 'Telefone'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: enderecoController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Endereço da empresa',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: salvar,
                        icon: const Icon(Icons.save),
                        label: const Text('Salvar dados'),
                      ),
                      OutlinedButton.icon(
                        onPressed: limpar,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Limpar dados'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppDrawerDadosEmpresa extends StatelessWidget {
  const _AppDrawerDadosEmpresa();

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
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
