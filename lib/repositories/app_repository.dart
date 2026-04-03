import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/dados_empresa.dart';
import '../models/orcamento.dart';
import '../models/servico_catalogo.dart';

class AppBoxKeys {
  static const String boxName = 'app_orcamentos_box';
  static const String orcamentos = 'orcamentos';
  static const String catalogo = 'catalogo';
  static const String tecnicoPadrao = 'tecnico_padrao';
  static const String proximoNumeroOrcamento = 'proximo_numero_orcamento';
  static const String dadosEmpresa = 'dados_empresa';
}

class AppRepository {
  Box get _box => Hive.box(AppBoxKeys.boxName);

  List<Orcamento> carregarOrcamentos() {
    final raw = (_box.get(AppBoxKeys.orcamentos) as List?) ?? [];
    return raw
        .map((e) => Orcamento.fromMap(Map<String, dynamic>.from(jsonDecode(e))))
        .toList()
      ..sort((a, b) => b.data.compareTo(a.data));
  }

  Future<void> salvarOrcamentos(List<Orcamento> dados) async {
    final convertido = dados.map((e) => jsonEncode(e.toMap())).toList();
    await _box.put(AppBoxKeys.orcamentos, convertido);
  }

  Future<void> salvarOrcamento(Orcamento orcamento) async {
    final lista = carregarOrcamentos();
    final index = lista.indexWhere((o) => o.id == orcamento.id);

    if (index >= 0) {
      lista[index] = orcamento;
    } else {
      lista.add(orcamento);
    }

    await salvarOrcamentos(lista);
  }

  Future<void> excluirOrcamento(String id) async {
    final lista = carregarOrcamentos();
    lista.removeWhere((o) => o.id == id);
    await salvarOrcamentos(lista);
  }

  int obterProximoNumeroOrcamento() {
    return (_box.get(AppBoxKeys.proximoNumeroOrcamento) as int?) ?? 1;
  }

  Future<void> avancarNumeroOrcamento() async {
    final atual = obterProximoNumeroOrcamento();
    await _box.put(AppBoxKeys.proximoNumeroOrcamento, atual + 1);
  }

  List<ServicoCatalogo> carregarCatalogo() {
    final raw = (_box.get(AppBoxKeys.catalogo) as List?) ?? [];
    return raw
        .map(
          (e) =>
              ServicoCatalogo.fromMap(Map<String, dynamic>.from(jsonDecode(e))),
        )
        .toList()
      ..sort(
        (a, b) =>
            a.tipoServico.toLowerCase().compareTo(b.tipoServico.toLowerCase()),
      );
  }

  Future<void> salvarCatalogo(List<ServicoCatalogo> dados) async {
    final convertido = dados.map((e) => jsonEncode(e.toMap())).toList();
    await _box.put(AppBoxKeys.catalogo, convertido);
  }

  Future<void> excluirServico(String tipoServico) async {
    final lista = carregarCatalogo();
    lista.removeWhere(
      (s) => s.tipoServico.toLowerCase() == tipoServico.toLowerCase(),
    );
    await salvarCatalogo(lista);
  }

  String carregarTecnicoPadrao() {
    return (_box.get(AppBoxKeys.tecnicoPadrao) as String?) ?? '';
  }

  Future<void> salvarTecnicoPadrao(String nome) async {
    await _box.put(AppBoxKeys.tecnicoPadrao, nome);
  }

  DadosEmpresa carregarDadosEmpresa() {
    final raw = _box.get(AppBoxKeys.dadosEmpresa);
    if (raw is String && raw.isNotEmpty) {
      return DadosEmpresa.fromMap(Map<String, dynamic>.from(jsonDecode(raw)));
    }
    return const DadosEmpresa();
  }

  Future<void> salvarDadosEmpresa(DadosEmpresa dados) async {
    await _box.put(AppBoxKeys.dadosEmpresa, jsonEncode(dados.toMap()));
  }
}
