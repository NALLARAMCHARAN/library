import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/models.dart';

class QrService {
  /// "BOOK:BK001" -> "BK001". Returns null for anything else.
  static String? parse(String raw) {
    final t = raw.trim();
    if (!t.toUpperCase().startsWith('BOOK:')) return null;
    final c = t.substring(5).trim();
    return c.isEmpty ? null : c.toUpperCase();
  }

  static Future<Uint8List> _png(String data) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: true,
      color: Colors.black,
      emptyColor: Colors.white,
    );
    const total = 720.0, pad = 60.0;
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawRect(const Rect.fromLTWH(0, 0, total, total), Paint()..color = Colors.white);
    canvas.translate(pad, pad);
    painter.paint(canvas, const Size(total - 2 * pad, total - 2 * pad));
    final img = await rec.endRecording().toImage(total.toInt(), total.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  /// Saves the QR PNG into the app's documents folder and returns the file.
  static Future<File> saveQr(Book book) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'qr_codes'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '${book.bookCode}.png'));
    await file.writeAsBytes(await _png(book.qrPayload));
    return file;
  }

  static Future<void> printLabel(Book book) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a6,
      build: (_) => pw.Center(
        child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
          pw.Text('ZPHS Draksharama Library',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(), data: book.qrPayload, width: 170, height: 170),
          pw.SizedBox(height: 8),
          pw.Text(book.bookCode,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          pw.Text(book.title, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 11)),
          if (book.shelfNumber.isNotEmpty)
            pw.Text('Shelf ${book.shelfNumber}', style: const pw.TextStyle(fontSize: 10)),
        ]),
      ),
    ));
    await Printing.layoutPdf(onLayout: (_) async => doc.save(), name: 'QR_${book.bookCode}');
  }
}
