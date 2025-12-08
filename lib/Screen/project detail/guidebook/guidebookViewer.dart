import 'dart:typed_data'; // Untuk Uint8List
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:http/http.dart' as http; // IMPORT HTTP

class GuidebookViewer extends StatefulWidget {
  final String projectId;
  const GuidebookViewer({super.key, required this.projectId});

  @override
  State<GuidebookViewer> createState() => _GuidebookViewerState();
}

class _GuidebookViewerState extends State<GuidebookViewer> {
  final supabase = Supabase.instance.client;

  // ubah Future jadi Bytes
  late Future<Uint8List?> _pdfBytesFuture;

  @override
  void initState() {
    super.initState();
    _pdfBytesFuture = _fetchAndDownloadPdf();
  }

  // FUNGSI BARU: AMBIL URL -> DOWNLOAD -> JADI BYTES
  Future<Uint8List?> _fetchAndDownloadPdf() async {
    try {
      // 1. Ambil URL dari Database
      final response =
          await supabase
              .from('projects')
              .select('guidebook_url')
              .eq('id', widget.projectId)
              .maybeSingle();

      if (response == null || response['guidebook_url'] == null) {
        return null; // Tidak ada data
      }

      String url = response['guidebook_url'] as String;

      // Trik Anti-Cache: Tambahkan timestamp agar browser tidak pakai cache lama
      if (url.contains('?')) {
        url += "&t=${DateTime.now().millisecondsSinceEpoch}";
      } else {
        url += "?t=${DateTime.now().millisecondsSinceEpoch}";
      }

      debugPrint("Downloading PDF form: $url");

      // 2. Download Manual pakai HTTP
      final httpResponse = await http.get(Uri.parse(url));

      if (httpResponse.statusCode == 200) {
        debugPrint(
          "Download Sukses! Ukuran: ${httpResponse.bodyBytes.length} bytes",
        );
        return httpResponse.bodyBytes; // Kembalikan file aslinya
      } else {
        debugPrint("Gagal Download. Status: ${httpResponse.statusCode}");
        throw Exception("HTTP Error: ${httpResponse.statusCode}");
      }
    } catch (e) {
      debugPrint("Error fetching PDF: $e");
      // Lempar error agar tertangkap di UI
      throw Exception(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return SizedBox(
      width: double.infinity,
      height: MediaQuery.of(context).size.height - 100,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          final scaleFactor =
              isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

          return FutureBuilder<Uint8List?>(
            future: _pdfBytesFuture,
            builder: (context, snapshot) {
              // 1. LOADING
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: Color(0xffE673B2)),
                      SizedBox(height: 10),
                      Text("Mendownload Dokumen..."),
                    ],
                  ),
                );
              }

              // 2. ERROR (CORS atau Jaringan)
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 40,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Gagal memuat PDF:\n${snapshot.error}",
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _pdfBytesFuture = _fetchAndDownloadPdf();
                          });
                        },
                        child: const Text("Coba Lagi"),
                      ),
                    ],
                  ),
                );
              }

              final pdfBytes = snapshot.data;

              // 3. KOSONG (URL tidak ada di DB)
              if (pdfBytes == null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        FontAwesomeIcons.filePdf,
                        size: 60 * scaleFactor,
                        color: Colors.grey.shade300,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        "Guidebook Belum Tersedia",
                        style: TextStyle(
                          fontSize: 18 * scaleFactor,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // 4. SUKSES -> TAMPILKAN DARI MEMORY
              return Container(
                width: constraints.maxWidth,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  color: Colors.grey.shade100,
                ),
                // KUNCI SUKSES: Pakai .memory, bukan .network
                child: SfPdfViewer.memory(
                  pdfBytes,
                  pageLayoutMode: PdfPageLayoutMode.single,
                  canShowScrollHead: true,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
