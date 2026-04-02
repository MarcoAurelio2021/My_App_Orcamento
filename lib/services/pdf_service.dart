import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/orcamento.dart';

class PdfService {
  static String moeda(double valor) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(valor);
  }

  static String data(DateTime valor) {
    return DateFormat('dd/MM/yyyy').format(valor);
  }

  static Future<Uint8List> gerarPdf(Orcamento orcamento) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Text(
            'ORÇAMENTO Nº ${orcamento.numero}',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey600),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Nome do cliente: ${orcamento.nomeCliente}'),
                pw.Text('Endereço: ${orcamento.endereco}'),
                pw.Text('Data: ${data(orcamento.data)}'),
                pw.Text('Técnico: ${orcamento.tecnico}'),
                pw.Text(
                  'Forma de pagamento: ${orcamento.formaPagamento.isEmpty ? "Não informada" : orcamento.formaPagamento}',
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: PdfColors.grey500),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            headers: const [
              'Tipo de serviço',
              'Preço unitário',
              'Quantidade',
              'Valor',
            ],
            data: orcamento.itens
                .map(
                  (item) => [
                    item.tipoServico,
                    moeda(item.precoUnitario),
                    item.quantidade.toString(),
                    moeda(item.valor),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 18),
          if (orcamento.observacoes.trim().isNotEmpty) ...[
            pw.Text(
              'Observações:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(orcamento.observacoes),
            pw.SizedBox(height: 18),
          ],
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Subtotal: ${moeda(orcamento.subtotal)}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Desconto: ${moeda(orcamento.desconto)}',
                  style: const pw.TextStyle(fontSize: 12),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Total final: ${moeda(orcamento.total)}',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<File> salvarPdfNoDispositivo(Orcamento orcamento) async {
    final bytes = await gerarPdf(orcamento);
    final dir = await getApplicationDocumentsDirectory();
    final nomeArquivo =
        'orcamento_${orcamento.numero}_${orcamento.nomeCliente.replaceAll(' ', '_')}.pdf';
    final arquivo = File('${dir.path}/$nomeArquivo');
    return arquivo.writeAsBytes(bytes, flush: true);
  }
}
