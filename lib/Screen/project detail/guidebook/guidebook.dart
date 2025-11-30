import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:html_editor_enhanced/html_editor.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:http/http.dart' as http;

// --- IMPORT PDF GENERATOR ---
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:universal_html/html.dart' as html;

// --- MODELS ---
class GuidePageModel {
  String id;
  String title;
  String htmlContent;
  String? backgroundUrl;
  double backgroundOpacity;

  GuidePageModel({
    required this.id,
    required this.title,
    this.htmlContent = "",
    this.backgroundUrl,
    this.backgroundOpacity = 0.5,
  });
  
  // JSON Converters (Penting utk Save/Load Draft)
  factory GuidePageModel.fromJson(Map<String, dynamic> json) {
    return GuidePageModel(
      id: json['id'] ?? DateTime.now().toString(),
      title: json['title'] ?? "Untitled",
      htmlContent: json['html_content'] ?? "",
      backgroundUrl: json['background_url'],
      backgroundOpacity: (json['background_opacity'] is num)
          ? (json['background_opacity'] as num).toDouble()
          : 0.5,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'html_content': htmlContent,
        'background_url': backgroundUrl,
        'background_opacity': backgroundOpacity,
      };
}

class UploadedImageModel {
  final String name;
  final String url;
  UploadedImageModel({required this.name, required this.url});
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UploadedImageModel && other.url == url;
  @override
  int get hashCode => url.hashCode;
}

// --- MAIN WIDGET ---
class GuidebookEdit extends StatefulWidget {
  final String projectId;
  const GuidebookEdit({super.key, required this.projectId});

  @override
  State<GuidebookEdit> createState() => GuidebookEditState();
}

class GuidebookEditState extends State<GuidebookEdit> {
  final HtmlEditorController _controller = HtmlEditorController();
  final ScrollController _pageScrollController = ScrollController();

  // Data State
  List<GuidePageModel> _pages = [];
  int _currentPageIndex = 0;
  bool _isLoading = true;
  bool _isSaving = false;

  // --- DATA PROYEK ---
  String _projectName = "Wedding Guidebook";
  String _brideName = "...";
  String _groomName = "...";
  String _brideParents = "...";
  String _groomParents = "...";
  String _formattedDate = "Belum ditentukan";
  String _ceremonyVenue = "...";
  String _receptionVenue = "...";
  String _ceremonyTime = "...";
  String _receptionTime = "...";
  String _phone = "...";
  String _email = "...";

  List<Map<String, dynamic>> _vendorList = [];
  List<Map<String, dynamic>> _memberList = [];

  // Font & Editor State
  String _currentFont = 'Arial';
  String _currentFontSize = '3';
  bool _isEditorVisible = true;

  // --- CSS EDITOR (TAMPILAN EDIT) ---
  final String _antiFreezeCss = """
    <style>
      ::-webkit-scrollbar { display: none; width: 0px; background: transparent; }
      html, body { 
        overflow: hidden !important; 
        height: auto !important; 
        margin: 0px; 
        padding: 40px !important; 
        font-family: 'Arial', sans-serif; 
        background-color: transparent !important; 
      }
      .note-editable { 
        overflow: hidden !important; 
        height: auto !important; 
        min-height: 900px !important; 
        cursor: text !important; 
        outline: none !important; 
        padding-bottom: 50px !important; 
      }
      img { 
        -webkit-user-drag: none; 
        user-drag: none; 
        pointer-events: auto; 
        cursor: pointer; 
        max-width: 100%; 
      }
      .note-statusbar, .note-resizebar { display: none !important; }
      .note-editor { border: none !important; box-shadow: none !important; }
      
      h1 { text-align: center; color: #E673B2; margin-top: 0; }
      h2 { text-align: center; color: #333; }
      h3 { text-align: center; color: #666; }
      p { text-align: center; margin: 5px 0; }
      
      /* TABLE STYLE DI EDITOR */
      table { 
        width: 100% !important; 
        border-collapse: collapse; 
        margin-top: 10px; 
        background-color: rgba(255,255,255,0.9); 
        table-layout: fixed; 
      }
      th, td { 
        border: 1px solid #ccc; 
        padding: 8px; 
        word-wrap: break-word; 
        text-align: left; 
        vertical-align: top; 
      }
      th { 
        background-color: #FFF2F7; 
        color: #333; 
        font-weight: bold; 
        text-align: center; 
      }
    </style>
  """;

  double _zoomLevel = 1.0;
  final double _a4Width = 794.0;
  final double _a4Height = 1123.0;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void dispose() {
    _pageScrollController.dispose();
    super.dispose();
  }

  // --- FETCH DATA ---
  Future<void> _initializeData() async {
    try {
      await initializeDateFormatting('id_ID', null);

      // 1. Fetch Project
      final projectData = await Supabase.instance.client
          .from('projects')
          .select('*')
          .eq('id', widget.projectId)
          .maybeSingle();

      if (projectData != null) {
        setState(() {
          _projectName = projectData['project_name'] ?? "Wedding Guidebook";
          _groomName = projectData['groom_name'] ?? "Groom";
          _brideName = projectData['bride_name'] ?? "Bride";
          _groomParents = projectData['groom_parents'] ?? "...";
          _brideParents = projectData['bride_parents'] ?? "...";
          _ceremonyVenue = projectData['ceremony_venue'] ?? "...";
          _receptionVenue = projectData['reception_venue'] ?? "...";
          _ceremonyTime = projectData['ceremony_time'] ?? "...";
          _receptionTime = projectData['reception_time'] ?? "...";
          _phone = projectData['client_phone'] ?? "...";
          _email = projectData['client_email'] ?? "...";

          if (projectData['event_date'] != null) {
            try {
              DateTime dt = DateTime.parse(projectData['event_date']);
              _formattedDate =
                  DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(dt);
            } catch (e) {
              _formattedDate = projectData['event_date'];
            }
          }
        });

        // Load Draft if exists
        if (projectData['guidebook_content'] != null) {
          final List<dynamic> jsonList = projectData['guidebook_content'];
          if (jsonList.isNotEmpty) {
            setState(() {
              _pages = jsonList.map((e) => GuidePageModel.fromJson(e)).toList();
              _isLoading = false;
            });
            Future.delayed(const Duration(seconds: 1), () {
              _reloadEditorContent(_pages[0]);
            });
            return;
          }
        }
      }

      // 2. Fetch Vendors
      final vendors = await Supabase.instance.client
          .from('project_vendors')
          .select('*, vendors(*)')
          .eq('project_id', widget.projectId);

      if (vendors != null) {
        _vendorList = List<Map<String, dynamic>>.from(vendors);
      }

      // 3. Fetch Members
      final members = await Supabase.instance.client
          .from('project_members')
          .select('*, team_members(*)')
          .eq('project_id', widget.projectId);

      if (members != null) {
        _memberList = List<Map<String, dynamic>>.from(members);
      }

      _generateDefaultPages();
    } catch (e) {
      debugPrint("Error fetching data: $e");
      _generateDefaultPages();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _generateDefaultPages() {
    StringBuffer vendorRows = StringBuffer();
    if (_vendorList.isEmpty) {
      vendorRows.write(
          "<tr><td colspan='3' style='text-align:center;'>Belum ada data vendor</td></tr>");
    } else {
      for (var v in _vendorList) {
        final d = v['vendors'] ?? {};
        String cat = (d['vendor_category'] ?? d['category'] ?? '-');
        String nam = (d['vendor_name'] ?? d['name'] ?? '-');
        String con = (d['phone'] ?? d['contact'] ?? '-');
        vendorRows.write(
            "<tr><td>$cat</td><td>$nam</td><td>$con</td></tr>");
      }
    }

    StringBuffer teamRows = StringBuffer();
    if (_memberList.isEmpty) {
      teamRows.write(
          "<tr><td colspan='2' style='text-align:center;'>Belum ada data petugas</td></tr>");
    } else {
      for (var m in _memberList) {
        final d = m['team_members'] ?? m;
        String rol = (d['member_role'] ?? d['role'] ?? '-');
        String nam = (d['member_name'] ?? d['name'] ?? '-');
        teamRows.write("<tr><td>$rol</td><td>$nam</td></tr>");
      }
    }

    _pages = [
      GuidePageModel(
        id: '1',
        title: "1. Sampul",
        htmlContent: """
          <div style="height: 900px; display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center;">
            <h2 style="font-size: 32px; margin-bottom: 10px;">$_groomName & $_brideName</h2>
            <hr style="width: 50%; border: 1px solid #E673B2; margin: 20px auto;">
            <h3 style="font-size: 24px; color: #666;">WEDDING GUIDEBOOK</h3>
          </div>
        """
      ),
      GuidePageModel(
        id: '2',
        title: "2. Overview",
        htmlContent: """
          <div style="text-align: center; padding-top: 20px;">
            <h2 style="color: #E673B2; font-size: 28px; margin-bottom: 30px;">THE WEDDING OF</h2>
            <h3 style="font-size: 24px; margin-bottom: 5px;">$_groomName</h3>
            <p>Putra dari $_groomParents</p>
            <h2 style="font-size: 36px;">&</h2>
            <h3 style="font-size: 24px; margin-bottom: 5px;">$_brideName</h3>
            <p>Putri dari $_brideParents</p>
            <h3 style="color: #333; margin-bottom: 20px;">$_formattedDate</h3>
            <hr style="width: 60%; border-top: 1px dashed #ccc; margin: 40px auto;">
            <p> Pemberkatan </p><br>
            <p>Pukul : $_ceremonyTime</p><br>
            <p>Tempat : $_ceremonyVenue</p><br>
            <p> Resepsi </p><br>
            <p>Pukul : $_receptionTime</p><br>
            <p> Tempat :$_receptionVenue </p><br>
          </div>
        """
      ),
      GuidePageModel(
        id: '3',
        title: "3. Data",
        htmlContent: """
          <div>
            <h2 style="font-size: 28px; margin-bottom: 30px;">DATA LENGKAP</h2>
            <h3 style="font-size: 24px;">Mempelai Pria</h3>
            <p>Nama: $_groomName</p>
            <p>Orang Tua Mempelai Pria: $_groomParents</p><br>
            <h3>Mempelai Wanita</h3>
            <p>Nama: $_brideName</p>
            <p>Orang Tua Mempelai Wanita: $_brideParents</p><br>
            <h3>Kontak</h3>
            <p>HP: $_phone</p>
            <p>Email: $_email</p>
          </div>
        """
      ),
      GuidePageModel(
        id: '4',
        title: "4. Vendor",
        htmlContent: """
          <h2 style="text-align: center; color: #E673B2;">DAFTAR VENDOR</h2><br>
          <table border="1">
            <thead><tr><th width="30%">KATEGORI</th><th width="40%">NAMA</th><th width="30%">KONTAK</th></tr></thead>
            <tbody>$vendorRows</tbody>
          </table>
        """
      ),
      GuidePageModel(
        id: '5',
        title: "5. Petugas",
        htmlContent: """
          <h2 style="text-align: center; color: #E673B2;">DAFTAR PETUGAS</h2><br>
          <table border="1">
            <thead><tr><th width="40%">TUGAS</th><th width="60%">NAMA</th></tr></thead>
            <tbody>$teamRows</tbody>
          </table>
        """
      ),
    ];
  }

  // --- FITUR DIRECT DOWNLOAD PDF (STYLED VERSION) ---
  Future<void> _generateAndDownloadPdf() async {
    setState(() => _isSaving = true);
    try {
      // 1. Simpan halaman aktif
      String currentText = await _controller.getText();
      _pages[_currentPageIndex].htmlContent = currentText;

      // Auto Save Draft ke DB
      _saveProjectToDb(silent: true);

      final pdf = pw.Document();

      // Style & Font
      final pinkColor = PdfColor.fromHex("E673B2");
      final lightPink = PdfColor.fromHex("FFF2F7");
      final greyColor = PdfColors.grey700;
      final borderGrey = PdfColors.grey400;

      final fontRegular = await PdfGoogleFonts.openSansRegular();
      final fontBold = await PdfGoogleFonts.openSansBold();

      // Helper: Clean Text
      String cleanTextContent(String rawHtml) {
        String noCss = rawHtml
            .replaceAll(_antiFreezeCss, "")
            .replaceAll(RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '');
        String withNewLines = noCss
            .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
            .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
            .replaceAll(RegExp(r'</div>', caseSensitive: false), '\n');
        String plainText = withNewLines.replaceAll(RegExp(r'<[^>]*>'), '');
        return plainText.replaceAll('&nbsp;', ' ').trim();
      }

      // Helper: Download Image
      Future<pw.ImageProvider?> fetchImage(String? url) async {
        if (url == null || url.isEmpty) return null;
        try {
          final response = await http.get(Uri.parse(url));
          if (response.statusCode == 200)
            return pw.MemoryImage(response.bodyBytes);
        } catch (e) {
          return null;
        }
        return null;
      }

      // 3. LOOPING PAGE
      for (var page in _pages) {
        final bgImage = await fetchImage(page.backgroundUrl);

        pw.PageTheme pageTheme = pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          buildBackground: (ctx) => bgImage != null
              ? pw.FullPage(
                  ignoreMargins: true,
                  child: pw.Opacity(
                      opacity: page.backgroundOpacity,
                      child: pw.Image(bgImage, fit: pw.BoxFit.cover)))
              : pw.Container(),
        );

        // --- HALAMAN 1: SAMPUL ---
        if (page.id == '1') {
          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) => pw.Center(
                      child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          children: [
                        pw.Text(_projectName,
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 40,
                                color: pinkColor)),
                        pw.SizedBox(height: 20),
                        pw.Text("$_groomName & $_brideName",
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(
                                font: fontBold, fontSize: 28)),
                        pw.Divider(
                            color: pinkColor,
                            thickness: 2,
                            indent: 50,
                            endIndent: 50),
                        pw.SizedBox(height: 20),
                        pw.Text("WEDDING GUIDEBOOK",
                            style: pw.TextStyle(
                                font: fontRegular,
                                fontSize: 18,
                                color: PdfColors.grey)),
                        pw.SizedBox(height: 30),
                        pw.Text(_formattedDate,
                            style: pw.TextStyle(
                                font: fontBold, fontSize: 16)),
                      ]))));
        }
        // --- HALAMAN 2: OVERVIEW ---
        else if (page.id == '2') {
          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) => pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text("THE WEDDING OF",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 24,
                                color: pinkColor)),
                        pw.SizedBox(height: 20),
                        pw.Text(_groomName,
                            style: pw.TextStyle(
                                font: fontBold, fontSize: 18)),
                        pw.Text("Putra dari $_groomParents",
                            style: pw.TextStyle(
                                font: fontRegular,
                                fontSize: 12,
                                color: greyColor)),
                        pw.SizedBox(height: 10),
                        pw.Text("&",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 24,
                                color: pinkColor)),
                        pw.SizedBox(height: 10),
                        pw.Text(_brideName,
                            style: pw.TextStyle(
                                font: fontBold, fontSize: 18)),
                        pw.Text("Putri dari $_brideParents",
                            style: pw.TextStyle(
                                font: fontRegular,
                                fontSize: 12,
                                color: greyColor)),
                        pw.Divider(indent: 50, endIndent: 50),
                        pw.SizedBox(height: 20),
                        pw.Text("WAKTU & TEMPAT",
                            style: pw.TextStyle(
                                font: fontBold, fontSize: 16)),
                        pw.SizedBox(height: 10),
                        pw.Text(
                            "Akad: $_ceremonyTime\n$_ceremonyVenue",
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: fontRegular)),
                        pw.SizedBox(height: 10),
                        pw.Text(
                            "Resepsi: $_receptionTime\n$_receptionVenue",
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(font: fontRegular)),
                      ])));
        }
        // --- HALAMAN 3: DATA ---
        else if (page.id == '3') {
          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) => pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text("DATA LENGKAP",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 24,
                                color: pinkColor)),
                        pw.SizedBox(height: 30),
                        pw.Text("Mempelai Pria",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 16,
                                color: pinkColor)),
                        pw.Text("Nama: $_groomName",
                            style: pw.TextStyle(font: fontRegular)),
                        pw.Text("Ortu: $_groomParents",
                            style: pw.TextStyle(font: fontRegular)),
                        pw.SizedBox(height: 20),
                        pw.Text("Mempelai Wanita",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 16,
                                color: pinkColor)),
                        pw.Text("Nama: $_brideName",
                            style: pw.TextStyle(font: fontRegular)),
                        pw.Text("Ortu: $_brideParents",
                            style: pw.TextStyle(font: fontRegular)),
                        pw.SizedBox(height: 20),
                        pw.Text("Kontak",
                            style: pw.TextStyle(
                                font: fontBold,
                                fontSize: 16,
                                color: pinkColor)),
                        pw.Text("HP: $_phone",
                            style: pw.TextStyle(font: fontRegular)),
                        pw.Text("Email: $_email",
                            style: pw.TextStyle(font: fontRegular)),
                      ])));
        }
        // --- HALAMAN 4: VENDOR ---
        else if (page.id == '4') {
          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) {
                final List<List<String>> data = _vendorList.map((v) {
                  final d = v['vendors'] ?? {};
                  return [
                    (d['vendor_category'] ?? '-').toString(),
                    (d['vendor_name'] ?? '-').toString(),
                    (d['phone'] ?? '-').toString(),
                  ];
                }).toList();
                return pw.Column(children: [
                  pw.Text("DAFTAR VENDOR",
                      style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 24,
                          color: pinkColor)),
                  pw.SizedBox(height: 20),
                  pw.TableHelper.fromTextArray(
                      headers: ["KATEGORI", "NAMA", "KONTAK"],
                      data: data.isEmpty ? [["-", "-", "-"]] : data,
                      headerStyle: pw.TextStyle(
                          font: fontBold, color: PdfColors.grey800),
                      headerDecoration: pw.BoxDecoration(color: lightPink),
                      border: pw.TableBorder.all(
                          color: borderGrey, width: 0.5),
                      cellPadding: const pw.EdgeInsets.all(8),
                      cellAlignments: {
                        0: pw.Alignment.centerLeft,
                        1: pw.Alignment.centerLeft,
                        2: pw.Alignment.centerLeft
                      })
                ]);
              }));
        }
        // --- HALAMAN 5: TEAM ---
        else if (page.id == '5') {
          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) {
                final List<List<String>> data = _memberList.map((m) {
                  final d = m['team_members'] ?? m;
                  return [
                    (d['member_role'] ?? '-').toString(),
                    (d['member_name'] ?? '-').toString()
                  ];
                }).toList();
                return pw.Column(children: [
                  pw.Text("SUSUNAN PETUGAS",
                      style: pw.TextStyle(
                          font: fontBold,
                          fontSize: 24,
                          color: pinkColor)),
                  pw.SizedBox(height: 20),
                  pw.TableHelper.fromTextArray(
                      headers: ["TUGAS", "NAMA"],
                      data: data.isEmpty ? [["-", "-"]] : data,
                      headerStyle: pw.TextStyle(
                          font: fontBold, color: PdfColors.grey800),
                      headerDecoration: pw.BoxDecoration(color: lightPink),
                      border: pw.TableBorder.all(color: borderGrey),
                      cellPadding: const pw.EdgeInsets.all(8),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(1),
                        1: const pw.FlexColumnWidth(2)
                      })
                ]);
              }));
        }
        // --- HALAMAN CUSTOM (GENERIC) ---
        else {
          // Deteksi Center
          bool isCenter = page.htmlContent.contains('text-align: center') ||
              page.htmlContent.contains('align="center"');
          // Bersihkan Teks
          final plainText = cleanTextContent(page.htmlContent);

          pdf.addPage(pw.Page(
              pageTheme: pageTheme,
              build: (ctx) => pw.Column(
                    crossAxisAlignment: isCenter
                        ? pw.CrossAxisAlignment.center
                        : pw.CrossAxisAlignment.start,
                    children: [
                      pw.Header(
                          level: 1,
                          child: pw.Text(page.title,
                              textAlign: isCenter
                                  ? pw.TextAlign.center
                                  : pw.TextAlign.left,
                              style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 20,
                                  color: pinkColor))),
                      pw.SizedBox(height: 15),
                      pw.Text(plainText,
                          textAlign: isCenter
                              ? pw.TextAlign.center
                              : pw.TextAlign.left,
                          style: pw.TextStyle(
                              font: fontRegular,
                              fontSize: 12,
                              lineSpacing: 4)),
                    ],
                  )));
        }
      }

      // 4. DOWNLOAD
      final Uint8List pdfBytes = await pdf.save();
      final blob = html.Blob([pdfBytes], 'application/pdf');
      final url = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: url)
        ..setAttribute("download", "Guidebook_${widget.projectId}.pdf")
        ..click();
      html.Url.revokeObjectUrl(url);

      // 5. UPLOAD
      final fileName = "guidebook_${widget.projectId}.pdf";
      await Supabase.instance.client.storage
          .from('guidebook')
          .uploadBinary("${widget.projectId}/$fileName", pdfBytes,
              fileOptions: const FileOptions(
                  contentType: 'application/pdf', upsert: true));
      
      final String pdfUrl = Supabase.instance.client.storage
          .from('guidebook')
          .getPublicUrl("${widget.projectId}/$fileName");
          
      await Supabase.instance.client
          .from('projects')
          .update({'guidebook_url': pdfUrl}).eq('id', widget.projectId);

      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("PDF Berhasil Didownload!")));
    } catch (e) {
      debugPrint("PDF Error: $e");
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Gagal: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // --- SAVE KE DB ---
  Future<void> _saveProjectToDb({bool silent = false}) async {
    try {
      String currentText = await _controller.getText();
      _pages[_currentPageIndex].htmlContent = currentText;

      final List<Map<String, dynamic>> dataToSave =
          _pages.map((page) => page.toJson()).toList();

      await Supabase.instance.client
          .from('projects')
          .update({'guidebook_content': dataToSave}).eq(
              'id', widget.projectId);

      if (!silent && mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Draft Berhasil Disimpan ke Cloud!")));
    } catch (e) {
      debugPrint("Save Draft Error: $e");
    }
  }

  // --- HELPERS ---
  Future<void> _changePage(int newIndex) async {
    if (newIndex == _currentPageIndex) return;
    String txt = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = txt;
    setState(() {
      _currentPageIndex = newIndex;
      _isEditorVisible = false;
    });
    await Future.delayed(const Duration(milliseconds: 100));
    setState(() {
      _isEditorVisible = true;
    });
    _reloadEditorContent(_pages[newIndex]);
    Future.delayed(const Duration(milliseconds: 300), () {
      _controller.setFocus();
    });
  }

  void _addNewPage() async {
    String txt = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = txt;
    setState(() {
      _pages.add(GuidePageModel(
          id: DateTime.now().toString(),
          title: "Halaman ${_pages.length + 1}"));
      _currentPageIndex = _pages.length - 1;
      _controller.setText(_antiFreezeCss + "<p><br></p>");
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      _controller.setFocus();
    });
  }

  void _reloadEditorContent(GuidePageModel page) {
    String bgCss = "";
    if (page.backgroundUrl != null) {
      bgCss =
          """<style id="page-bg">body::before { content: ""; position: fixed; top: 0; left: 0; right: 0; bottom: 0; z-index: -1; background-image: url('${page.backgroundUrl}'); background-size: cover; background-position: center; opacity: ${page.backgroundOpacity}; }</style>""";
    }
    String clean = page.htmlContent
        .replaceAll(RegExp(r'<style id="page-bg">.*?</style>', dotAll: true), '');
    Future.delayed(const Duration(milliseconds: 50), () {
      _controller.setText(_antiFreezeCss + bgCss + clean);
    });
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image != null) {
      try {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Uploading...")));
        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final filePath =
            '${widget.projectId}/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        String contentType = image.mimeType ?? 'image/$fileExt';
        await Supabase.instance.client.storage
            .from('image guidebook')
            .uploadBinary(filePath, bytes,
                fileOptions: FileOptions(contentType: contentType));
        final String imageUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);
        _insertHtmlImage(imageUrl);
        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _insertHtmlImage(String url) {
    _controller.insertHtml(
        '<img src="$url" draggable="false" style="max-width: 100%; cursor: pointer;" /><br/>');
  }

  Future<void> _pickPageBackground() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      try {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Setting background...")));
        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final filePath =
            '${widget.projectId}/bg_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        await Supabase.instance.client.storage
            .from('image guidebook')
            .uploadBinary(filePath, bytes,
                fileOptions: FileOptions(
                    contentType: image.mimeType ?? 'image/$fileExt'));
        final String bgUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);
        setState(() {
          _pages[_currentPageIndex].backgroundUrl = bgUrl;
        });
        _refreshCurrentPageContent();
        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _refreshCurrentPageContent() async {
    String currentText = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = currentText;
    _reloadEditorContent(_pages[_currentPageIndex]);
  }

  void _updateOpacity(double val) {
    setState(() {
      _pages[_currentPageIndex].backgroundOpacity = val;
    });
  }

  void _applyOpacityChange(double val) {
    _refreshCurrentPageContent();
  }

  void _removePageBackground() async {
    setState(() {
      _pages[_currentPageIndex].backgroundUrl = null;
    });
    _refreshCurrentPageContent();
  }

  Future<void> _insertTable() async {
    int? rows;
    int? cols;
    String txt = await _controller.getText();
    setState(() {
      _pages[_currentPageIndex].htmlContent = txt;
      _isEditorVisible = false;
    });
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final r = TextEditingController(text: '3');
        final c = TextEditingController(text: '3');
        return AlertDialog(
          title: const Text("Insert Table"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: r,
                decoration: const InputDecoration(labelText: "Rows"),
                autofocus: true,
              ),
              TextField(
                controller: c,
                decoration: const InputDecoration(labelText: "Cols"),
              )
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel")),
            ElevatedButton(
                onPressed: () {
                  rows = int.tryParse(r.text);
                  cols = int.tryParse(c.text);
                  Navigator.pop(ctx);
                },
                child: const Text("Insert"))
          ],
        );
      },
    );
    if (rows != null) {
      StringBuffer sb = StringBuffer();
      sb.write(
          '<p><br></p><table border="1" style="width: 100%; border-collapse: collapse;">');
      for (int i = 0; i < rows!; i++) {
        sb.write('<tr>');
        for (int j = 0; j < cols!; j++) {
          if (i == 0)
            sb.write(
                '<th style="background-color: #FFF2F7; padding: 10px; border: 1px solid #E673B2;">Header</th>');
          else
            sb.write(
                '<td style="padding: 10px; border: 1px solid #E673B2;">Data</td>');
        }
        sb.write('</tr>');
      }
      sb.write('</table><p><br></p>');
      _pages[_currentPageIndex].htmlContent = txt + sb.toString();
    }
    setState(() {
      _isEditorVisible = true;
    });
  }

  void _zoomIn() => setState(() => _zoomLevel = (_zoomLevel + 0.1).clamp(0.5, 2.0));
  void _zoomOut() => setState(() => _zoomLevel = (_zoomLevel - 0.1).clamp(0.5, 2.0));
  void _resetZoom() => setState(() => _zoomLevel = 1.0);
  void _execCmd(String cmd, [String? arg]) => _controller.execCommand(cmd, argument: arg);

  void _changeFont(String? font) {
    if (font != null) {
      setState(() => _currentFont = font);
      _execCmd('fontName', font);
    }
  }

  void _changeFontSize(String? size) {
    if (size != null) {
      setState(() => _currentFontSize = size);
      _execCmd('fontSize', size);
    }
  }

  void _scrollToBottomIfNeeded() {
    if (_pageScrollController.hasClients) {
      if (_pageScrollController.position.maxScrollExtent -
              _pageScrollController.offset <
          200) {
        _pageScrollController.animateTo(
            _pageScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isMobile = false;
    try {
      isMobile = ResponsiveBreakpoints.of(context).isMobile;
    } catch (e) {
      isMobile = MediaQuery.of(context).size.width < 800;
    }
    return LayoutBuilder(builder: (context, constraints) {
      final scaleFactor =
          isMobile ? 1.0 : (constraints.maxWidth / 1400).clamp(0.8, 1.0);
      if (isMobile) {
        return const Material(child: Center(child: Text("Desktop Only")));
      }
      return Scaffold(
        backgroundColor: const Color(0xffF0F2F5),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Stack(children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // KIRI
                    Container(
                      width: 280 * scaleFactor,
                      color: Colors.white,
                      child: Column(
                        children: [
                          Container(
                            padding: EdgeInsets.all(16 * scaleFactor),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: Color(0xffD9D9D9)),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  "Guidebook Pages",
                                  style: TextStyle(
                                      fontSize: 16 * scaleFactor,
                                      fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _addNewPage,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text("Tambah Halaman"),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xffE673B2),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8))),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ReorderableListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _pages.length,
                              buildDefaultDragHandles: false,
                              onReorder: (oldIndex, newIndex) {
                                setState(() {
                                  if (newIndex > oldIndex) newIndex -= 1;
                                  final item = _pages.removeAt(oldIndex);
                                  _pages.insert(newIndex, item);
                                  if (_currentPageIndex == oldIndex) {
                                    _currentPageIndex = newIndex;
                                  }
                                });
                              },
                              itemBuilder: (context, index) {
                                bool isActive = _currentPageIndex == index;
                                return Container(
                                  key: ValueKey(_pages[index].id),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? const Color(0xffFFF2F7)
                                        : Colors.white,
                                    border: isActive
                                        ? Border.all(
                                            color: const Color(0xffE673B2),
                                            width: 2)
                                        : null,
                                    borderRadius: BorderRadius.circular(8),
                                    boxShadow: isActive
                                        ? [
                                            const BoxShadow(
                                                color: Colors.black12,
                                                blurRadius: 4,
                                                offset: Offset(0, 2))
                                          ]
                                        : [],
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 10),
                                    leading: ReorderableDragStartListener(
                                        index: index,
                                        child: const Icon(Icons.drag_indicator,
                                            color: Colors.grey)),
                                    title: Text(_pages[index].title,
                                        style: TextStyle(
                                            fontWeight: isActive
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                            fontSize: 13 * scaleFactor)),
                                    onTap: () => _changePage(index),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.close,
                                          size: 16, color: Colors.red),
                                      onPressed: () {
                                        if (_pages.length > 1) {
                                          setState(() {
                                            _pages.removeAt(index);
                                            if (_currentPageIndex >=
                                                _pages.length) {
                                              _currentPageIndex =
                                                  _pages.length - 1;
                                            }
                                            _changePage(_currentPageIndex);
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        ],
                      ),
                    ),

                    // TENGAH
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            height: 50,
                            margin: const EdgeInsets.all(10),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                const BoxShadow(
                                    color: Colors.black12, blurRadius: 5)
                              ],
                            ),
                            child: Row(
                              children: [
                                Text("Editing: ${_pages[_currentPageIndex].title}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xffE673B2))),
                                const Spacer(),
                                IconButton(
                                    icon: const Icon(Icons.remove, size: 16),
                                    onPressed: _zoomOut),
                                Text("${(_zoomLevel * 100).toInt()}%",
                                    style: const TextStyle(fontSize: 12)),
                                IconButton(
                                    icon: const Icon(Icons.add, size: 16),
                                    onPressed: _zoomIn),
                                const VerticalDivider(
                                    indent: 10, endIndent: 10),
                                TextButton(
                                  onPressed: _resetZoom,
                                  child: const Text("Reset",
                                      style: TextStyle(fontSize: 12)),
                                )
                              ],
                            ),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              controller: _pageScrollController,
                              padding: const EdgeInsets.only(bottom: 200),
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: Transform.scale(
                                  scale: _zoomLevel,
                                  alignment: Alignment.topCenter,
                                  child: Container(
                                    width: _a4Width,
                                    constraints: BoxConstraints(
                                        minHeight: _a4Height),
                                    margin: const EdgeInsets.all(10),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                            color: Colors.black12,
                                            blurRadius: 10)
                                      ],
                                    ),
                                    child: Listener(
                                      onPointerSignal: (event) {
                                        if (event is PointerScrollEvent) {
                                          final newOffset =
                                              _pageScrollController.offset +
                                                  event.scrollDelta.dy;
                                          if (newOffset >=
                                                  _pageScrollController.position
                                                      .minScrollExtent &&
                                              newOffset <=
                                                  _pageScrollController.position
                                                      .maxScrollExtent) {
                                            _pageScrollController
                                                .jumpTo(newOffset);
                                          }
                                        }
                                      },
                                      child: _isEditorVisible
                                          ? HtmlEditor(
                                              controller: _controller,
                                              htmlEditorOptions:
                                                  HtmlEditorOptions(
                                                hint: "",
                                                shouldEnsureVisible: true,
                                                initialText: _antiFreezeCss +
                                                    _pages[_currentPageIndex]
                                                        .htmlContent,
                                                autoAdjustHeight: true,
                                                adjustHeightForKeyboard: false,
                                              ),
                                              callbacks: Callbacks(
                                                  onChangeContent: (content) =>
                                                      _scrollToBottomIfNeeded()),
                                              htmlToolbarOptions:
                                                  const HtmlToolbarOptions(
                                                      toolbarPosition:
                                                          ToolbarPosition
                                                              .custom),
                                              otherOptions: const OtherOptions(
                                                  height: 800),
                                            )
                                          : Container(
                                              height: 800,
                                              alignment: Alignment.center,
                                              child: const Text("Loading...",
                                                  style: TextStyle(
                                                      color: Colors.grey))),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // KANAN
                    Container(
                      width: 300 * scaleFactor,
                      decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                              left: BorderSide(color: Color(0xffD9D9D9)))),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(16 * scaleFactor),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeader("Page Background", scaleFactor),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _pickPageBackground,
                                    icon: const Icon(Icons.wallpaper, size: 16),
                                    label: const Text("Set Background"),
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor: Colors.black87,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                        side: const BorderSide(
                                            color: Colors.grey)),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                IconButton(
                                    onPressed: _removePageBackground,
                                    icon: const Icon(Icons.delete_outline,
                                        color: Color(0xffDE6060)),
                                    tooltip: "Hapus Background")
                              ],
                            ),
                            if (_pages[_currentPageIndex].backgroundUrl !=
                                null) ...[
                              const SizedBox(height: 10),
                              Text(
                                  "Opacity: ${(_pages[_currentPageIndex].backgroundOpacity * 100).toInt()}%",
                                  style: const TextStyle(fontSize: 12)),
                              Slider(
                                value: _pages[_currentPageIndex]
                                    .backgroundOpacity,
                                min: 0.0,
                                max: 1.0,
                                activeColor: const Color(0xffE673B2),
                                onChanged: _updateOpacity,
                                onChangeEnd: _applyOpacityChange,
                              )
                            ],
                            const Divider(height: 30),
                            _buildHeader("Font Style", scaleFactor),
                            Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(4)),
                                child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                        value: _currentFont,
                                        isDense: true,
                                        isExpanded: true,
                                        items: [
                                          'Arial',
                                          'Courier New',
                                          'Georgia',
                                          'Times New Roman',
                                          'Verdana',
                                          'Sans-Serif'
                                        ].map((f) => DropdownMenuItem(
                                            value: f, child: Text(f))).toList(),
                                        onChanged: _changeFont))),
                            Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                    border: Border.all(
                                        color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(4)),
                                child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                        value: _currentFontSize,
                                        isDense: true,
                                        isExpanded: true,
                                        items: [
                                          ['1', 'Tiny'],
                                          ['2', 'Small'],
                                          ['3', 'Normal'],
                                          ['4', 'Medium'],
                                          ['5', 'Large'],
                                          ['6', 'Huge'],
                                          ['7', 'Max']
                                        ].map((e) => DropdownMenuItem(
                                            value: e[0], child: Text(e[1]))).toList(),
                                        onChanged: _changeFontSize))),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              _toolBtn(Icons.format_bold,
                                  () => _execCmd('bold')),
                              _toolBtn(Icons.format_italic,
                                  () => _execCmd('italic')),
                              _toolBtn(Icons.format_underline,
                                  () => _execCmd('underline')),
                              _toolBtn(Icons.strikethrough_s,
                                  () => _execCmd('strikeThrough')),
                              _toolBtn(Icons.format_align_left,
                                  () => _execCmd('justifyLeft')),
                              _toolBtn(Icons.format_align_center,
                                  () => _execCmd('justifyCenter')),
                              _toolBtn(Icons.format_align_right,
                                  () => _execCmd('justifyRight')),
                              _toolBtn(Icons.format_list_bulleted,
                                  () => _execCmd('insertUnorderedList'))
                            ]),
                            const Divider(height: 30),
                            _buildHeader("Image Property", scaleFactor),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _pickImage,
                                icon: const Icon(Icons.add_photo_alternate,
                                    size: 16),
                                label: const Text("Insert Image"),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xffF0F0F0),
                                    foregroundColor: Colors.black87,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    side: BorderSide(
                                        color: Colors.grey.shade300)),
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text("*Klik gambar untuk resize",
                                style: TextStyle(
                                    fontSize: 10, color: Colors.grey)),
                            const Divider(height: 30),
                            _buildHeader("Table Property", scaleFactor),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _insertTable,
                                icon: const Icon(Icons.table_chart, size: 16),
                                label: const Text("Insert Table"),
                                style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    backgroundColor: const Color(0xff917492),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16)),
                              ),
                            ),
                            const Divider(height: 30),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : _generateAndDownloadPdf, // BUTTON DOWNLOAD PDF
                                icon: const Icon(Icons.download),
                                label: _isSaving
                                    ? const SizedBox(
                                        height: 16,
                                        width: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white))
                                    : const Text("Download & Save PDF"),
                                style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    backgroundColor: const Color(0xffE673B2),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16)),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: 
                              ElevatedButton(onPressed:  _saveProjectToDb,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xffF0F0F0),
                                    foregroundColor: Colors.black87,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                    side: BorderSide(
                                        color: Colors.grey.shade300)
                              ), 
                              child: Text("Save Project"))
                             
                                
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_isSaving)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 16),
                          Text("Generating PDF...",
                              style:
                                  TextStyle(color: Colors.white, fontSize: 16))
                        ],
                      ),
                    ),
                  )
              ],
            ));
      },
    );
  }

  Widget _buildHeader(String text, double scale) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text,
          style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 14 * scale)));
  Widget _toolBtn(IconData icon, Function() onTap) => Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(4)),
      child: InkWell(
        onTap: onTap,
        child: Icon(icon, size: 18, color: Colors.black87),
      ));
}