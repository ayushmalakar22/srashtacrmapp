import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../screens/pdf_view_screen.dart';
import '../services/api_service.dart';

/// What the PDF button offers: view it in the app, share the file,
/// or (when [onEmail] is given) email it from the CRM.
Future<void> showPdfOptions(
  BuildContext context, {
  required String endpoint,
  required String id,
  required String fileName, // without .pdf
  String? text,
  VoidCallback? onEmail,
}) async {
  final view = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.visibility_outlined),
            title: const Text('View PDF'),
            onTap: () => Navigator.pop(ctx, true),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('Share PDF'),
            onTap: () => Navigator.pop(ctx, false),
          ),
          if (onEmail != null)
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email PDF'),
              onTap: () {
                Navigator.pop(ctx);
                onEmail();
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (view == null || !context.mounted) return;
  final open = view ? viewDocumentPdf : shareDocumentPdf;
  await open(context,
      endpoint: endpoint, id: id, fileName: fileName, text: text);
}

/// Opens a document PDF (`invoice_pdf` / `estimate_pdf`) inside the app.
Future<void> viewDocumentPdf(
  BuildContext context, {
  required String endpoint,
  required String id,
  required String fileName, // without .pdf
  String? text,
}) async {
  final navigator = Navigator.of(context);
  final file = await _downloadPdfFile(context, endpoint, id, fileName);
  if (file == null || !navigator.mounted) return;
  await navigator.push(MaterialPageRoute(
      builder: (_) => PdfViewScreen(
          path: file.path, title: fileName, shareText: text)));
}

/// Downloads a document PDF and opens the phone's share sheet with the real
/// file attached, so it can go straight to WhatsApp, Gmail, Drive etc.
Future<void> shareDocumentPdf(
  BuildContext context, {
  required String endpoint,
  required String id,
  required String fileName, // without .pdf
  String? text,
}) async {
  final file = await _downloadPdfFile(context, endpoint, id, fileName);
  if (file != null) await sharePdfFile(file.path, fileName, text);
}

Future<void> sharePdfFile(String path, String fileName, String? text) =>
    Share.shareXFiles(
      [XFile(path, mimeType: 'application/pdf')],
      subject: fileName,
      text: text,
    );

/// Saves the PDF to the temp folder; null (with a message shown) on failure.
Future<File?> _downloadPdfFile(BuildContext context, String endpoint,
    String id, String fileName) async {
  final messenger = ScaffoldMessenger.of(context);
  File? toast(String m) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(m)));
    return null;
  }

  toast('Preparing PDF...');
  try {
    final token = await ApiService.getToken();
    final res = await http
        .get(Uri.parse('${ApiService.baseUrl}/$endpoint/$id?token=$token'))
        .timeout(const Duration(seconds: 30));
    final isPdf = res.bodyBytes.length > 4 &&
        String.fromCharCodes(res.bodyBytes.take(4)) == '%PDF';
    if (res.statusCode != 200 || !isPdf) {
      return toast('Could not create the PDF');
    }
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final file = File('${(await getTemporaryDirectory()).path}/$safe.pdf');
    await file.writeAsBytes(res.bodyBytes, flush: true);
    messenger.hideCurrentSnackBar();
    return file;
  } catch (_) {
    return toast('Cannot reach the server. Check Wi-Fi and try again.');
  }
}
