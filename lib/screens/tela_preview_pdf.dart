import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

class TelaPreviewPdf extends StatelessWidget {
  final Uint8List bytes;
  final String titulo;

  const TelaPreviewPdf({super.key, required this.bytes, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: PdfPreview(
        build: (format) async => bytes,
        canChangePageFormat: false,
        canChangeOrientation: false,
        allowPrinting: true,
        allowSharing: true,
      ),
    );
  }
}
