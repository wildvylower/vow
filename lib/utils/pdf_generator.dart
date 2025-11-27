import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class PdfInvoiceApi {
  static final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'IDR ',
    decimalDigits: 0,
  );
  static final dateFormat = DateFormat('dd MMMM yyyy');

  static Future<void> generate(Map<String, dynamic> invoice) async {
    final pdf = pw.Document();

    // Load Font (Optional: Menggunakan font standar Helvetica yang mirip Arial)
    // Jika ingin font spesifik, bisa load from asset.

    // --- PERHITUNGAN DATA ---
    final double subtotal = (invoice['subtotal'] ?? 0).toDouble();
    final double discountPercent = (invoice['discount'] ?? 0).toDouble();
    final double taxPercent = (invoice['tax_rate'] ?? 0).toDouble();

    // Hitung nominal (jika belum ada di DB, hitung on-the-fly)
    final double discountAmount = subtotal * (discountPercent / 100);
    final double taxable = subtotal - discountAmount;
    final double taxAmount = taxable * (taxPercent / 100);
    final double total = taxable + taxAmount;

    // --- HALAMAN PDF ---
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40), // Margin standar dokumen
        build: (pw.Context context) {
          return [
            // 1. HEADER
            _buildHeader(invoice),
            pw.SizedBox(height: 30),

            // 2. TITLE & NO
            _buildTitle(invoice),
            pw.SizedBox(height: 20),

            // 3. TABLE
            _buildInvoiceTable(invoice, subtotal),
            pw.SizedBox(height: 20),

            // 4. BOTTOM SECTION (Payment Info & Totals)
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Kiri: Info Bank & Pesan
                pw.Expanded(flex: 6, child: _buildPaymentInfo()),
                pw.SizedBox(width: 20),
                // Kanan: Angka Total
                pw.Expanded(
                  flex: 4,
                  child: _buildTotalSection(
                    subtotal: subtotal,
                    discountAmount: discountAmount,
                    taxAmount: taxAmount,
                    total: total,
                  ),
                ),
              ],
            ),

            pw.Spacer(),

            // 5. FOOTER
            _buildFooter(),
          ];
        },
      ),
    );

    // --- PRINT / SAVE ---
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Invoice_${invoice['invoice_number'] ?? 'Draft'}.pdf',
    );
  }

  // --- WIDGET BUILDERS ---

  static pw.Widget _buildHeader(Map<String, dynamic> invoice) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // KIRI: Invoice To
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'INVOICE TO:',
              style: pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey700,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              (invoice['projects']?['client_name'] ?? 'CLIENT NAME')
                  .toString()
                  .toUpperCase(),
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              invoice['projects']?['client_email'] ?? '',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),

        // KANAN: Nama Perusahaan (VOW)
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            // Anda bisa ganti ini dengan pw.Image jika sudah load logo
            pw.Text(
              'VOW ORGANIZER',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.pink400,
              ),
            ),
            pw.Text(
              'Wedding Management',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              'Magelang, Jawa Tengah',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildTitle(Map<String, dynamic> invoice) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'INVOICE',
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            _buildLabelValue('INVOICE NO', invoice['invoice_number'] ?? '-'),
            pw.SizedBox(width: 40),
            _buildLabelValue('DATE', _formatDate(invoice['issue_date'])),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildLabelValue(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 9,
            color: PdfColors.grey700,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text(value, style: const pw.TextStyle(fontSize: 11)),
      ],
    );
  }

  static pw.Widget _buildInvoiceTable(
    Map<String, dynamic> invoice,
    double subtotal,
  ) {
    final headers = ['Item', 'Description', 'Total'];

    // Data baris
    final data = [
      [
        invoice['item_name'] ?? 'Item',
        // Deskripsi bisa multiline, kita trim agar rapi
        (invoice['item_description'] ?? '').toString().trim(),
        currencyFormat.format(subtotal),
      ],
    ];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      border: null, // Tanpa border vertikal keras
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
      headerDecoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey, width: 1),
          top: pw.BorderSide(color: PdfColors.grey, width: 1),
        ),
      ),
      rowDecoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      cellHeight: 40,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.topRight, // Harga di rata kanan atas
      },
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 5),
    );
  }

  static pw.Widget _buildPaymentInfo() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          "Please make payment to:",
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
        pw.SizedBox(height: 5),
        pw.Text("Bank: BCA", style: const pw.TextStyle(fontSize: 10)),
        pw.Text(
          "Account Name: VOW ORGANIZER",
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.Text(
          "Account No: 123 456 7890",
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          "Note: Please include invoice number in transfer news.",
          style: pw.TextStyle(
            fontSize: 9,
            fontStyle: pw.FontStyle.italic,
            color: PdfColors.grey600,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildTotalSection({
    required double subtotal,
    required double discountAmount,
    required double taxAmount,
    required double total,
  }) {
    return pw.Column(
      children: [
        _buildSummaryRow("Sub-Total", currencyFormat.format(subtotal)),
        if (discountAmount > 0)
          _buildSummaryRow(
            "Discount",
            "- ${currencyFormat.format(discountAmount)}",
            color: PdfColors.red,
          ),
        if (taxAmount > 0)
          _buildSummaryRow("Tax", currencyFormat.format(taxAmount)),
        pw.Divider(),
        _buildSummaryRow(
          "Total",
          currencyFormat.format(total),
          isBold: true,
          fontSize: 14,
        ),
      ],
    );
  }

  static pw.Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 10,
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : null,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          "THANK YOU",
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey800,
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Container(
          height: 1,
          color: PdfColors.pink400,
          width: 100,
        ), // Garis dekorasi
      ],
    );
  }

  static String _formatDate(String? dateStr) {
    if (dateStr == null) return '-';
    try {
      return dateFormat.format(DateTime.parse(dateStr));
    } catch (e) {
      return dateStr;
    }
  }
}
