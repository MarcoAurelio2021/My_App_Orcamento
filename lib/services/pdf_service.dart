import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/orcamento.dart';

class EmpresaPdfConfig {
  final String nomeEmpresa;
  final String cnpj;
  final String? telefone;
  final String? email;
  final String? endereco;

  const EmpresaPdfConfig({
    required this.nomeEmpresa,
    required this.cnpj,
    this.telefone,
    this.email,
    this.endereco,
  });

  bool get temAlgumDado =>
      nomeEmpresa.trim().isNotEmpty ||
      cnpj.trim().isNotEmpty ||
      (telefone?.trim().isNotEmpty ?? false) ||
      (email?.trim().isNotEmpty ?? false) ||
      (endereco?.trim().isNotEmpty ?? false);
}

class PdfService {
  static String moeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  static String data(DateTime valor) {
    return DateFormat('dd/MM/yyyy').format(valor);
  }

  static String _textoOuPadrao(
    String valor, {
    String padrao = 'Não informado',
  }) {
    final texto = valor.trim();
    return texto.isEmpty ? padrao : texto;
  }

  static String _formatarEntradaItem(dynamic item) {
    if (item.isPercentual) {
      return '${item.precoUnitario.toStringAsFixed(2)}%';
    }
    return moeda(item.precoUnitario);
  }

  static String _formatarDescontoResumo(Orcamento orcamento) {
    if (orcamento.descontoTipo == Orcamento.descontoTipoPercentual) {
      return '${orcamento.desconto.toStringAsFixed(2)}%';
    }
    return moeda(orcamento.desconto);
  }

  static pw.Widget _tituloSecao(String titulo) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blueGrey800,
        ),
      ),
    );
  }

  static pw.Widget _linhaInfo(String label, String valor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 110,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey800,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              valor,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _card({
    required List<pw.Widget> children,
    PdfColor borderColor = PdfColors.grey300,
    PdfColor backgroundColor = PdfColors.white,
    double padding = 14,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: pw.EdgeInsets.all(padding),
      decoration: pw.BoxDecoration(
        color: backgroundColor,
        border: pw.Border.all(color: borderColor, width: 0.8),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  static Future<Uint8List> gerarPdf(
    Orcamento orcamento, {
    bool mostrarDadosEmpresa = false,
    EmpresaPdfConfig? empresa,
  }) async {
    final doc = pw.Document();

    final subtotal = orcamento.subtotal;
    final descontoCalculado = orcamento.descontoCalculado;
    final total = orcamento.total;

    final mostrarBlocoEmpresa =
        mostrarDadosEmpresa && empresa != null && empresa.temAlgumDado;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        build: (context) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.only(bottom: 14),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.blueGrey200, width: 1),
                ),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'ORÇAMENTO',
                        style: pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.blueGrey900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Emitido em ${data(orcamento.data)}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blueGrey50,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                    ),
                    child: pw.Text(
                      'Documento de orçamento',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.blueGrey800,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 16),

            if (mostrarBlocoEmpresa) ...[
              _card(
                backgroundColor: PdfColors.blueGrey50,
                borderColor: PdfColors.blueGrey100,
                children: [
                  _tituloSecao('DADOS DA EMPRESA'),
                  _linhaInfo('Empresa', _textoOuPadrao(empresa.nomeEmpresa)),
                  _linhaInfo('CNPJ', _textoOuPadrao(empresa.cnpj)),
                  if ((empresa.telefone ?? '').trim().isNotEmpty)
                    _linhaInfo('Telefone', empresa.telefone!.trim()),
                  if ((empresa.email ?? '').trim().isNotEmpty)
                    _linhaInfo('E-mail', empresa.email!.trim()),
                  if ((empresa.endereco ?? '').trim().isNotEmpty)
                    _linhaInfo('Endereço', empresa.endereco!.trim()),
                ],
              ),
              pw.SizedBox(height: 14),
            ],

            _card(
              children: [
                _tituloSecao('DADOS DO CLIENTE'),
                _linhaInfo('Cliente', _textoOuPadrao(orcamento.nomeCliente)),
                _linhaInfo('Endereço', _textoOuPadrao(orcamento.endereco)),
                _linhaInfo('Técnico', _textoOuPadrao(orcamento.tecnico)),
                _linhaInfo(
                  'Pagamento',
                  _textoOuPadrao(orcamento.formaPagamento),
                ),
              ],
            ),

            pw.SizedBox(height: 14),

            _card(
              children: [
                _tituloSecao('ITENS DO ORÇAMENTO'),
                pw.TableHelper.fromTextArray(
                  border: null,
                  cellAlignment: pw.Alignment.centerLeft,
                  headerDecoration: pw.BoxDecoration(
                    color: PdfColors.blueGrey800,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  headerStyle: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.black,
                  ),
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  rowDecoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(
                        color: PdfColors.grey300,
                        width: 0.5,
                      ),
                    ),
                  ),
                  headers: const [
                    'Tipo de serviço',
                    'Valor/Percentual',
                    'Qtd',
                    'Valor total',
                  ],
                  data: orcamento.itens.map((item) {
                    return [
                      item.tipoServico,
                      _formatarEntradaItem(item),
                      item.quantidade.toString(),
                      moeda(orcamento.calcularValorItem(item)),
                    ];
                  }).toList(),
                ),
              ],
            ),

            if (orcamento.observacoes.trim().isNotEmpty) ...[
              pw.SizedBox(height: 14),
              _card(
                children: [
                  _tituloSecao('OBSERVAÇÕES'),
                  pw.Text(
                    orcamento.observacoes.trim(),
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.black,
                    ),
                  ),
                ],
              ),
            ],

            pw.SizedBox(height: 16),

            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 220,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blueGrey50,
                  border: pw.Border.all(
                    color: PdfColors.blueGrey100,
                    width: 0.8,
                  ),
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(10),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Subtotal',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                        pw.Text(
                          moeda(subtotal),
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Desconto',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                        pw.Text(
                          '${moeda(descontoCalculado)} (${_formatarDescontoResumo(orcamento)})',
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 10),
                      child: pw.Divider(color: PdfColors.blueGrey200),
                    ),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'TOTAL FINAL',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey900,
                          ),
                        ),
                        pw.Text(
                          moeda(total),
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  static Future<File> salvarPdfNoDispositivo(
    Orcamento orcamento, {
    bool mostrarDadosEmpresa = false,
    EmpresaPdfConfig? empresa,
  }) async {
    final bytes = await gerarPdf(
      orcamento,
      mostrarDadosEmpresa: mostrarDadosEmpresa,
      empresa: empresa,
    );

    final dir = await getApplicationDocumentsDirectory();
    final nomeArquivo =
        'orcamento_${orcamento.nomeCliente.replaceAll(' ', '_')}.pdf';
    final arquivo = File('${dir.path}/$nomeArquivo');

    return arquivo.writeAsBytes(bytes, flush: true);
  }
}
