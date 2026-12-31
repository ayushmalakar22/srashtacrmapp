import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import '../utils/pdf_share.dart';

class PdfViewScreen extends StatefulWidget {
  final String path;
  final String title;
  final String? shareText;
  const PdfViewScreen(
      {super.key, required this.path, required this.title, this.shareText});

  @override
  State<PdfViewScreen> createState() => _PdfViewScreenState();
}

class _PdfViewScreenState extends State<PdfViewScreen> {
  late final PdfControllerPinch _controller =
      PdfControllerPinch(document: PdfDocument.openFile(widget.path));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share PDF',
            onPressed: () =>
                sharePdfFile(widget.path, widget.title, widget.shareText),
          ),
        ],
      ),
      body: PdfViewPinch(controller: _controller),
    );
  }
}
