import 'dart:async';
import 'dart:convert';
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

// --- IMPORT KHUSUS WEB & JS ---
import 'package:universal_html/html.dart' as html;
import 'package:js/js_util.dart' as js_util;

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

  // JSON Serialization
  factory GuidePageModel.fromJson(Map<String, dynamic> json) {
    return GuidePageModel(
      id: json['id'] ?? DateTime.now().toString(),
      title: json['title'] ?? "Untitled",
      htmlContent: json['html_content'] ?? "",
      backgroundUrl: json['background_url'],
      backgroundOpacity:
          (json['background_opacity'] is num)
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
      identical(this, other) || other is UploadedImageModel && other.url == url;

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

  // --- LOGIC DATABASE: STREAM SUBSCRIPTIONS ---
  StreamSubscription? _projectSubscription; // Untuk data pengantin
  StreamSubscription? _vendorSubscription; // Untuk data vendor
  StreamSubscription? _memberSubscription; // Untuk data petugas

  // Data State
  List<GuidePageModel> _pages = [];
  int _currentPageIndex = 0;
  bool _isLoading = true;
  bool _isSaving = false;

  String? _editingPageId;
  final TextEditingController _titleController = TextEditingController();
  final FocusNode _titleFocusNode = FocusNode();

  // Data Proyek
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

  // Image & Font State
  List<UploadedImageModel> _uploadedImages = [];
  UploadedImageModel? _selectedImage;
  String _currentFont = 'Arial';
  String _currentFontSize = '3';

  // Editor Logic
  bool _isEditorVisible = true;

  // CSS Editor (Original)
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
        /* Pastikan text wrapping aktif di editor */
        word-wrap: break-word;
        overflow-wrap: break-word;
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
      
      table { 
        width: 100% !important; 
        border-collapse: collapse; 
        margin-top: 10px; 
        background-color: rgba(255,255,255,0.9); 
        table-layout: fixed; 
      }
      th, td { 
        border: 1px solid #E673B2; 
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

  // CSS PDF (Original)
  final String _pdfCss = """
    <style>
      @import url('https://fonts.googleapis.com/css2?family=Arial&display=swap');
      body { margin: 0; padding: 0; font-family: 'Arial', sans-serif; -webkit-print-color-adjust: exact; }
      
      /* Global Wrapping Fix */
      * {
        word-wrap: break-word;
        overflow-wrap: break-word;
        white-space: normal;
      }

      /* Container Halaman A4 */
      .pdf-page {
        position: relative;
        width: 210mm; 
        min-height: 296mm; 
        padding: 20mm; 
        box-sizing: border-box; 
        page-break-after: always; 
        overflow: hidden;
        background-color: white;
      }
      
      /* Background */
      .page-bg {
        position: absolute; top: 0; left: 0; right: 0; bottom: 0; z-index: 0;
        background-size: cover; background-position: center; background-repeat: no-repeat;
      }
      
      /* Konten */
      .page-content { 
        position: relative; 
        z-index: 1; 
        width: 100%; /* Pastikan konten tidak melebar */
      }

      /* Style Elemen SAMA PERSIS Editor */
      h1 { text-align: center; color: #E673B2; margin-top: 0; font-size: 32px; }
      h2 { text-align: center; color: #333; font-size: 24px; }
      h3 { text-align: center; color: #666; font-size: 18px; }
      p { text-align: center; margin: 5px 0; font-size: 14px; }
      
      table { width: 100% !important; border-collapse: collapse; margin-top: 20px; background-color: rgba(255,255,255,0.9); margin-bottom: 30px !important;}
      th, td { border: 1px solid #E673B2; padding: 10px; text-align: left; font-size: 14px; vertical-align: top; word-wrap: break-word; }
      th { background-color: #FFF2F7 !important; color: #333; font-weight: bold; text-align: center; }
      img { max-width: 100%; }
    </style>
  """;

  double _zoomLevel = 1.0;
  final double _a4Width = 794.0;
  final double _a4Height = 1123.0;

  @override
  void initState() {
    super.initState();
    _initializeData().then((_) {
      // --- AKTIFKAN LISTENER DATABASE SETELAH DATA AWAL SIAP ---
      _setupRealtimeListeners();
    });
  }

  @override
  void dispose() {
    // --- MATIKAN LISTENER AGAR TIDAK ERROR ---
    _projectSubscription?.cancel();
    _vendorSubscription?.cancel();
    _memberSubscription?.cancel();
    _pageScrollController.dispose();
    super.dispose();
  }

  // --- LOGIC DATABASE: SETUP REALTIME UPDATE ---
  void _setupRealtimeListeners() {
    // 1. Listen Tabel PROJECT (Untuk Data Pengantin, Tanggal, dll)
    _projectSubscription = Supabase.instance.client
        .from('projects')
        .stream(primaryKey: ['id'])
        .eq('id', widget.projectId)
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty && mounted) {
            final projectData = data.first;
            setState(() {
              // A. Update Variabel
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
                  _formattedDate = DateFormat(
                    'EEEE, d MMMM yyyy',
                    'id_ID',
                  ).format(dt);
                } catch (e) {
                  _formattedDate = projectData['event_date'];
                }
              }

              // B. Update Halaman 1 (Sampul) jika ditemukan
              int sampulIndex = _pages.indexWhere((p) => p.id == '1');
              if (sampulIndex != -1) {
                _pages[sampulIndex].htmlContent = """
              <div style="height: 900px; display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center;">
                <h2 style="font-size: 32px; margin-bottom: 10px;">$_groomName & $_brideName</h2>
                <hr style="width: 50%; border: 1px solid #E673B2; margin: 20px auto;">
                <h3 style="font-size: 24px; color: #666;">WEDDING GUIDEBOOK</h3>
              </div>
            """;
                // Jika sedang membuka halaman ini, refresh editor
                if (_currentPageIndex == sampulIndex)
                  _reloadEditorContent(_pages[sampulIndex]);
              }

              // C. Update Halaman 2 (Overview) jika ditemukan
              int overviewIndex = _pages.indexWhere((p) => p.id == '2');
              if (overviewIndex != -1) {
                _pages[overviewIndex].htmlContent = """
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
            """;
                if (_currentPageIndex == overviewIndex)
                  _reloadEditorContent(_pages[overviewIndex]);
              }

              // D. Update Halaman 3 (Data) jika ditemukan
              int dataIndex = _pages.indexWhere((p) => p.id == '3');
              if (dataIndex != -1) {
                _pages[dataIndex].htmlContent = """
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
            """;
                if (_currentPageIndex == dataIndex)
                  _reloadEditorContent(_pages[dataIndex]);
              }
            });
          }
        });

    // 2. Listen Tabel VENDOR
    _vendorSubscription = Supabase.instance.client
        .from('project_vendors')
        .stream(primaryKey: ['id'])
        .eq('project_id', widget.projectId)
        .listen((List<Map<String, dynamic>> data) async {
          // Ambil data lengkap (join) karena stream default tdk include join
          final fullData = await Supabase.instance.client
              .from('project_vendors')
              .select('*, vendors(*)')
              .eq('project_id', widget.projectId);

          final List<Map<String, dynamic>> newData =
              List<Map<String, dynamic>>.from(fullData);

          if (mounted) {
            setState(() {
              _vendorList = newData;
              // Cari halaman Vendor (Biasanya ID '4')
              int vendorPageIndex = _pages.indexWhere((p) => p.id == '4');
              if (vendorPageIndex != -1) {
                _pages[vendorPageIndex].htmlContent = _buildVendorTableHtml(
                  _vendorList,
                );
                if (_currentPageIndex == vendorPageIndex)
                  _reloadEditorContent(_pages[vendorPageIndex]);
              }
            });
          }
        });

    // 3. Listen Tabel PETUGAS (MEMBERS)
    _memberSubscription = Supabase.instance.client
        .from('project_members')
        .stream(primaryKey: ['id'])
        .eq('project_id', widget.projectId)
        .listen((List<Map<String, dynamic>> data) async {
          final fullData = await Supabase.instance.client
              .from('project_members')
              .select('*, team_members(*)')
              .eq('project_id', widget.projectId);

          final List<Map<String, dynamic>> newData =
              List<Map<String, dynamic>>.from(fullData);

          if (mounted) {
            setState(() {
              _memberList = newData;
              // Cari halaman Petugas (Biasanya ID '5')
              int memberPageIndex = _pages.indexWhere((p) => p.id == '5');
              if (memberPageIndex != -1) {
                _pages[memberPageIndex].htmlContent = _buildMemberTableHtml(
                  _memberList,
                );
                if (_currentPageIndex == memberPageIndex)
                  _reloadEditorContent(_pages[memberPageIndex]);
              }
            });
          }
        });
  }

  // --- LOGIC DATABASE: HELPER GENERATOR TABEL ---
  String _buildVendorTableHtml(List<Map<String, dynamic>> vendors) {
    StringBuffer rows = StringBuffer();
    if (vendors.isEmpty) {
      rows.write(
        "<tr><td colspan='3' style='text-align:center;'>Belum ada data vendor</td></tr>",
      );
    } else {
      for (var v in vendors) {
        final d = v['vendors'] ?? {};
        String cat = (d['vendor_category'] ?? d['category'] ?? '-');
        String nam = (d['vendor_name'] ?? d['name'] ?? '-');
        String con = (d['phone'] ?? d['contact'] ?? '-');
        rows.write("<tr><td>$cat</td><td>$nam</td><td>$con</td></tr>");
      }
    }
    return """
      <h2 style="text-align: center; color: #E673B2;">DAFTAR VENDOR</h2><br>
      <table border="1" style="width: 100%; border-collapse: collapse;">
        <thead><tr><th style="background-color: #FFF2F7; padding: 10px;">KATEGORI</th><th width="40%">NAMA</th><th width="30%">KONTAK</th></tr></thead>
        <tbody>$rows</tbody>
      </table>
      <p><br></p>
    """;
  }

  String _buildMemberTableHtml(List<Map<String, dynamic>> members) {
    StringBuffer rows = StringBuffer();
    if (members.isEmpty) {
      rows.write(
        "<tr><td colspan='2' style='text-align:center;'>Belum ada data petugas</td></tr>",
      );
    } else {
      for (var m in members) {
        final d = m['team_members'] ?? m;
        String rol = (d['member_role'] ?? d['role'] ?? '-');
        String nam = (d['member_name'] ?? d['name'] ?? '-');
        rows.write("<tr><td>$rol</td><td>$nam</td></tr>");
      }
    }
    return """
      <h2 style="text-align: center; color: #E673B2;">DAFTAR PETUGAS</h2><br>
      <table border="1" style="width: 100%; border-collapse: collapse;">
        <thead><tr><th style="background-color: #FFF2F7; padding: 10px;">TUGAS</th><th width="60%">NAMA</th></tr></thead>
        <tbody>$rows</tbody>
      </table>
      <p><br></p>
    """;
  }

  Future<void> _initializeData() async {
    try {
      await initializeDateFormatting('id_ID', null);

      // 1. Fetch Project
      final projectData =
          await Supabase.instance.client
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
              _formattedDate = DateFormat(
                'EEEE, d MMMM yyyy',
                'id_ID',
              ).format(dt);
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
        """,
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
        """,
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
        """,
      ),
      GuidePageModel(
        id: '4',
        title: "4. Vendor",
        // Gunakan helper function di sini
        htmlContent: _buildVendorTableHtml(_vendorList),
      ),
      GuidePageModel(
        id: '5',
        title: "5. Petugas",
        // Gunakan helper function di sini
        htmlContent: _buildMemberTableHtml(_memberList),
      ),
    ];
  }

  void _startEditingTitle(GuidePageModel page) {
    setState(() {
      _editingPageId = page.id;
      _titleController.text = page.title;
    });
    Future.delayed(const Duration(milliseconds: 100), () {
      _titleFocusNode.requestFocus();
    });
  }

  void _saveTitle() {
    if (_editingPageId != null) {
      int idx = _pages.indexWhere((p) => p.id == _editingPageId);
      if (idx != -1) {
        setState(() {
          _pages[idx].title = _titleController.text;
          _editingPageId = null;
        });
        _saveProjectToDb(silent: true); // Auto save
      }
    }
  }

  // --- FITUR UTAMA: DOWNLOAD PDF VIA JS (WYSIWYG) ---
  Future<void> _downloadPdfJs() async {
    setState(() => _isSaving = true);
    try {
      String currentText = await _controller.getText();
      _pages[_currentPageIndex].htmlContent = currentText;
      await _saveProjectToDb(silent: true);

      StringBuffer fullHtml = StringBuffer();
      fullHtml.write("<html><head>$_pdfCss</head><body>");
      fullHtml.write("<div id='pdf-root'>");

      for (var page in _pages) {
        String cleanContent = page.htmlContent
            .replaceAll(_antiFreezeCss, "")
            .replaceAll(RegExp(r'<style.*?>.*?</style>', dotAll: true), '');

        fullHtml.write('<div class="pdf-page">');

        if (page.backgroundUrl != null && page.backgroundUrl!.isNotEmpty) {
          fullHtml.write(
            '<div class="page-bg" style="background-image: url(\'${page.backgroundUrl}\'); opacity: ${page.backgroundOpacity};"></div>',
          );
        }

        // --- CONTENT WRAPPER ---
        fullHtml.write('<div class="page-content">$cleanContent</div>');
        fullHtml.write('</div>');
      }
      fullHtml.write("</div></body></html>");

      final element =
          html.DivElement()
            ..id = 'print-container'
            ..style.position = 'absolute'
            ..style.top = '-10000px'
            ..style.left = '0'
            // --- FIX PENTING: PAKSA LEBAR CONTAINER A4 (210mm) ---
            // Ini agar html2pdf tidak merender melebar ke samping (browser width)
            ..style.width = '210mm'
            ..innerHtml = fullHtml.toString();

      html.document.body!.append(element);

      js_util.callMethod(html.window, 'downloadPdfFromHtml', [
        fullHtml.toString(),
        'Guidebook_${widget.projectId}.pdf',
      ]);

      Future.delayed(const Duration(seconds: 3), () {
        element.remove();
        if (mounted) {
          setState(() => _isSaving = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("PDF Downloaded!")));
        }
      });
    } catch (e) {
      setState(() => _isSaving = false);
      debugPrint("JS Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Gagal Download: $e")));
      }
    }
  }

  // --- SAVE KE DB (TEXT ONLY) ---
  Future<void> _saveProjectToDb({bool silent = false}) async {
    try {
      String currentText = await _controller.getText();
      _pages[_currentPageIndex].htmlContent = currentText;

      // Convert ke JSON
      final List<Map<String, dynamic>> dataToSave =
          _pages.map((page) => page.toJson()).toList();

      await Supabase.instance.client
          .from('projects')
          .update({'guidebook_content': dataToSave})
          .eq('id', widget.projectId);

      if (!silent && mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Project Berhasil Disimpan ke Database!"),
          ),
        );
    } catch (e) {
      debugPrint("Save Draft Error: $e");
      if (!silent && mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Gagal menyimpan draft: $e")));
    }
  }

  // --- HELPER NAVIGASI & EDITOR ---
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
    String currentText = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = currentText;

    setState(() {
      var newPage = GuidePageModel(
        id: DateTime.now().toString(),
        title: "Halaman ${_pages.length + 1}",
      );
      _pages.add(newPage);
      _currentPageIndex = _pages.length - 1;
      _controller.setText(_antiFreezeCss + "<p><br></p>");
      _startEditingTitle(newPage);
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
    String clean = page.htmlContent.replaceAll(
      RegExp(r'<style id="page-bg">.*?</style>', dotAll: true),
      '',
    );
    Future.delayed(const Duration(milliseconds: 50), () {
      _controller.setText(_antiFreezeCss + bgCss + clean);
    });
  }

  // --- IMAGE & BG UTILS ---
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (image != null) {
      try {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Uploading...")));
        }
        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final fileName =
            'img_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = '${widget.projectId}/$fileName';
        String contentType = image.mimeType ?? 'image/$fileExt';

        await Supabase.instance.client.storage
            .from('image guidebook')
            .uploadBinary(
              filePath,
              bytes,
              fileOptions: FileOptions(contentType: contentType),
            );

        final String imageUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);

        // Langsung Insert tanpa dropdown
        _insertHtmlImage(imageUrl);

        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
        }
      }
    }
  }

  void _insertHtmlImage(String url) {
    _controller.insertHtml(
      '<img src="$url" draggable="false" style="max-width: 100%; cursor: pointer;" /><br/>',
    );
  }

  Future<void> _pickPageBackground() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      try {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Setting background...")),
          );
        }
        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final fileName = 'bg_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = '${widget.projectId}/$fileName';

        await Supabase.instance.client.storage
            .from('image guidebook')
            .uploadBinary(
              filePath,
              bytes,
              fileOptions: FileOptions(
                contentType: image.mimeType ?? 'image/$fileExt',
              ),
            );

        final String bgUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);

        setState(() {
          _pages[_currentPageIndex].backgroundUrl = bgUrl;
        });

        String currentContent = await _controller.getText();
        _pages[_currentPageIndex].htmlContent = currentContent;
        _reloadEditorContent(_pages[_currentPageIndex]);

        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      } catch (e) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _updateOpacity(double val) {
    setState(() {
      _pages[_currentPageIndex].backgroundOpacity = val;
    });
  }

  void _applyOpacityChange(double val) async {
    String txt = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = txt;
    _reloadEditorContent(_pages[_currentPageIndex]);
  }

  void _removePageBackground() async {
    setState(() {
      _pages[_currentPageIndex].backgroundUrl = null;
    });
    String txt = await _controller.getText();
    _pages[_currentPageIndex].htmlContent = txt;
    _reloadEditorContent(_pages[_currentPageIndex]);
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
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 40,
            vertical: 24,
          ),
          child: Container(
            width: 350,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    "Insert Table",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  "NUMBER OF ROWS",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 5),
                TextFormField(
                  controller: r,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: "3",
                    filled: true,
                    fillColor: const Color(0xffEFE8F3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "NUMBER OF COLUMNS",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 5),
                TextFormField(
                  controller: c,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: "3",
                    filled: true,
                    fillColor: const Color(0xffEFE8F3),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        foregroundColor: const Color(0xff5E5757),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: Text(
                        "CANCEL",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        rows = int.tryParse(r.text);
                        cols = int.tryParse(c.text);
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffE673B2),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: Text(
                        "INSERT",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (rows != null) {
      StringBuffer sb = StringBuffer();
      sb.write('<p><br></p>');
      sb.write(
        '<p><br></p><table border="1" style="width: 100%; border-collapse: collapse;">',
      );
      for (int i = 0; i < rows!; i++) {
        sb.write('<tr>');
        for (int j = 0; j < cols!; j++) {
          if (i == 0) {
            sb.write(
              '<th style="background-color: #FFF2F7; padding: 10px;">Header</th>',
            );
          } else {
            sb.write('<td style="padding: 10px;">Data</td>');
          }
        }
        sb.write('</tr>');
      }
      sb.write('</table><p><br></p>');
      sb.write('<p><br></p>');
      _pages[_currentPageIndex].htmlContent = txt + sb.toString();
    }
    setState(() {
      _isEditorVisible = true;
    });
  }

  void _zoomIn() =>
      setState(() => _zoomLevel = (_zoomLevel + 0.1).clamp(0.5, 2.0));
  void _zoomOut() =>
      setState(() => _zoomLevel = (_zoomLevel - 0.1).clamp(0.5, 2.0));
  void _resetZoom() => setState(() => _zoomLevel = 1.0);
  void _execCmd(String cmd, [String? arg]) =>
      _controller.execCommand(cmd, argument: arg);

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
          curve: Curves.easeOut,
        );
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaleFactor =
            isMobile ? 1.0 : (constraints.maxWidth / 1400).clamp(0.8, 1.0);
        if (isMobile) {
          return const Material(child: Center(child: Text("Desktop Only")));
        }

        return Scaffold(
          backgroundColor: const Color(0xffF0F2F5),
          body:
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Stack(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. KIRI: PAGE LIST
                          Container(
                            width: 280 * scaleFactor,
                            color: Colors.white,
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(16 * scaleFactor),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: Color(0xffD9D9D9),
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        "Guidebook Pages",
                                        style: TextStyle(
                                          fontSize: 16 * scaleFactor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton.icon(
                                        onPressed: _addNewPage,
                                        icon: const Icon(Icons.add, size: 16),
                                        label: const Text("Tambah Halaman"),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xffE673B2,
                                          ),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 16,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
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
                                      bool isActive =
                                          _currentPageIndex == index;
                                      return Container(
                                        key: ValueKey(_pages[index].id),
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              isActive
                                                  ? const Color(0xffFFF2F7)
                                                  : Colors.white,
                                          border:
                                              isActive
                                                  ? Border.all(
                                                    color: const Color(
                                                      0xffE673B2,
                                                    ),
                                                    width: 2,
                                                  )
                                                  : null,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          boxShadow:
                                              isActive
                                                  ? [
                                                    const BoxShadow(
                                                      color: Colors.black12,
                                                      blurRadius: 4,
                                                      offset: Offset(0, 2),
                                                    ),
                                                  ]
                                                  : [],
                                        ),
                                        child: ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 10,
                                              ),
                                          leading: ReorderableDragStartListener(
                                            index: index,
                                            child: const Icon(
                                              Icons.drag_indicator,
                                              color: Colors.grey,
                                            ),
                                          ),

                                          title:
                                              _editingPageId == _pages[index].id
                                                  ? TextField(
                                                    controller:
                                                        _titleController,
                                                    focusNode: _titleFocusNode,
                                                    // Simpan pas Enter atau click luar
                                                    onSubmitted:
                                                        (_) => _saveTitle(),
                                                    onTapOutside:
                                                        (_) => _saveTitle(),
                                                    decoration:
                                                        const InputDecoration(
                                                          isDense: true,
                                                          border:
                                                              InputBorder.none,
                                                          contentPadding:
                                                              EdgeInsets.zero,
                                                        ),
                                                    style: TextStyle(
                                                      fontSize:
                                                          13 * scaleFactor,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  )
                                                  : InkWell(
                                                    onTap:
                                                        () =>
                                                            _changePage(index),
                                                    // Double klik untuk rename
                                                    onDoubleTap:
                                                        () =>
                                                            _startEditingTitle(
                                                              _pages[index],
                                                            ),
                                                    child: Text(
                                                      _pages[index].title,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            isActive
                                                                ? FontWeight
                                                                    .bold
                                                                : FontWeight
                                                                    .normal,
                                                        fontSize:
                                                            13 * scaleFactor,
                                                      ),
                                                    ),
                                                  ),

                                          // Ganti tombol silang dengan tombol centang saat edit
                                          trailing: IconButton(
                                            icon: const Icon(
                                              Icons.close,
                                              size: 16,
                                              color: Colors.red,
                                            ),
                                            onPressed: () {
                                              if (_pages.length > 1) {
                                                setState(() {
                                                  _pages.removeAt(index);
                                                  if (_currentPageIndex >=
                                                      _pages.length) {
                                                    _currentPageIndex =
                                                        _pages.length - 1;
                                                  }
                                                  _changePage(
                                                    _currentPageIndex,
                                                  );
                                                });
                                              }
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // 2. TENGAH: EDITOR
                          Expanded(
                            child: Column(
                              children: [
                                Container(
                                  height: 50,
                                  margin: const EdgeInsets.all(10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(25),
                                    boxShadow: [
                                      const BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        "Editing: ${_pages[_currentPageIndex].title}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xffE673B2),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.remove,
                                          size: 16,
                                        ),
                                        onPressed: _zoomOut,
                                      ),
                                      Text(
                                        "${(_zoomLevel * 100).toInt()}%",
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add, size: 16),
                                        onPressed: _zoomIn,
                                      ),
                                      const VerticalDivider(
                                        indent: 10,
                                        endIndent: 10,
                                      ),
                                      TextButton(
                                        onPressed: _resetZoom,
                                        child: const Text(
                                          "Reset",
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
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
                                            minHeight: _a4Height,
                                          ),
                                          margin: const EdgeInsets.all(10),
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black12,
                                                blurRadius: 10,
                                              ),
                                            ],
                                          ),
                                          child: Listener(
                                            onPointerSignal: (event) {
                                              if (event is PointerScrollEvent) {
                                                final newOffset =
                                                    _pageScrollController
                                                        .offset +
                                                    event.scrollDelta.dy;
                                                if (newOffset >=
                                                        _pageScrollController
                                                            .position
                                                            .minScrollExtent &&
                                                    newOffset <=
                                                        _pageScrollController
                                                            .position
                                                            .maxScrollExtent) {
                                                  _pageScrollController.jumpTo(
                                                    newOffset,
                                                  );
                                                }
                                              }
                                            },
                                            child:
                                                _isEditorVisible
                                                    ? HtmlEditor(
                                                      controller: _controller,
                                                      htmlEditorOptions:
                                                          HtmlEditorOptions(
                                                            hint: "",
                                                            shouldEnsureVisible:
                                                                false,
                                                            initialText:
                                                                _antiFreezeCss +
                                                                _pages[_currentPageIndex]
                                                                    .htmlContent,
                                                            autoAdjustHeight:
                                                                true,
                                                            adjustHeightForKeyboard:
                                                                false,
                                                          ),
                                                      callbacks: Callbacks(
                                                        onChangeContent: (
                                                          content,
                                                        ) {
                                                          // DISINI PERUBAHANNYA:
                                                          // Fungsi _scrollToBottomIfNeeded() dihapus agar tidak scroll otomatis saat mengetik
                                                        },
                                                      ),
                                                      htmlToolbarOptions:
                                                          const HtmlToolbarOptions(
                                                            toolbarPosition:
                                                                ToolbarPosition
                                                                    .custom,
                                                          ),
                                                      otherOptions:
                                                          const OtherOptions(
                                                            height: 800,
                                                          ),
                                                    )
                                                    : Container(
                                                      height: 800,
                                                      alignment:
                                                          Alignment.center,
                                                      child: const Text(
                                                        "Loading...",
                                                        style: TextStyle(
                                                          color: Colors.grey,
                                                        ),
                                                      ),
                                                    ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // 3. KANAN: TOOLBAR
                          Container(
                            width: 300 * scaleFactor,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              border: Border(
                                left: BorderSide(color: Color(0xffD9D9D9)),
                              ),
                            ),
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
                                          icon: const Icon(
                                            Icons.wallpaper,
                                            size: 16,
                                          ),
                                          label: const Text("Set Background"),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xffF0F0F0,
                                            ),
                                            foregroundColor: Colors.black87,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 16,
                                            ),
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            side: BorderSide(
                                              color: Colors.grey.shade300,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),

                                      IconButton(
                                        onPressed: _removePageBackground,
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                        tooltip: "Hapus Background",
                                      ),
                                    ],
                                  ),
                                  if (_pages[_currentPageIndex].backgroundUrl !=
                                      null) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      "Opacity: ${(_pages[_currentPageIndex].backgroundOpacity * 100).toInt()}%",
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Slider(
                                      value:
                                          _pages[_currentPageIndex]
                                              .backgroundOpacity,
                                      min: 0.0,
                                      max: 1.0,
                                      activeColor: const Color(0xffE673B2),
                                      onChanged: _updateOpacity,
                                      onChangeEnd: _applyOpacityChange,
                                    ),
                                  ],
                                  const Divider(height: 30),
                                  _buildHeader("Font Style", scaleFactor),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _currentFont,
                                        isDense: true,
                                        isExpanded: true,
                                        items:
                                            [
                                                  'Arial',
                                                  'Courier New',
                                                  'Georgia',
                                                  'Times New Roman',
                                                  'Verdana',
                                                  'Sans-Serif',
                                                ]
                                                .map(
                                                  (f) => DropdownMenuItem(
                                                    value: f,
                                                    child: Text(f),
                                                  ),
                                                )
                                                .toList(),
                                        onChanged: _changeFont,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _currentFontSize,
                                        isDense: true,
                                        isExpanded: true,
                                        items:
                                            [
                                                  ['1', 'Tiny'],
                                                  ['2', 'Small'],
                                                  ['3', 'Normal'],
                                                  ['4', 'Medium'],
                                                  ['5', 'Large'],
                                                  ['6', 'Huge'],
                                                  ['7', 'Max'],
                                                ]
                                                .map(
                                                  (e) => DropdownMenuItem(
                                                    value: e[0],
                                                    child: Text(e[1]),
                                                  ),
                                                )
                                                .toList(),
                                        onChanged: _changeFontSize,
                                      ),
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _toolBtn(
                                        Icons.format_bold,
                                        () => _execCmd('bold'),
                                      ),
                                      _toolBtn(
                                        Icons.format_italic,
                                        () => _execCmd('italic'),
                                      ),
                                      _toolBtn(
                                        Icons.format_underline,
                                        () => _execCmd('underline'),
                                      ),
                                      _toolBtn(
                                        Icons.strikethrough_s,
                                        () => _execCmd('strikeThrough'),
                                      ),
                                      _toolBtn(
                                        Icons.format_align_left,
                                        () => _execCmd('justifyLeft'),
                                      ),
                                      _toolBtn(
                                        Icons.format_align_center,
                                        () => _execCmd('justifyCenter'),
                                      ),
                                      _toolBtn(
                                        Icons.format_align_right,
                                        () => _execCmd('justifyRight'),
                                      ),
                                      _toolBtn(
                                        Icons.format_list_bulleted,
                                        () => _execCmd('insertUnorderedList'),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 30),
                                  _buildHeader("Image Property", scaleFactor),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: _pickImage,
                                      icon: const Icon(
                                        Icons.add_photo_alternate,
                                        size: 16,
                                      ),
                                      label: const Text("Insert Image"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xffF0F0F0,
                                        ),
                                        foregroundColor: Colors.black87,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  const Text(
                                    "*Klik gambar untuk resize",
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const Divider(height: 30),
                                  _buildHeader("Table Property", scaleFactor),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: _insertTable,
                                      icon: const Icon(
                                        Icons.table_chart,
                                        size: 16,
                                      ),
                                      label: const Text("Insert Table"),
                                      style: ElevatedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xff917492,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Divider(height: 30),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed:
                                          _isSaving
                                              ? null
                                              : _downloadPdfJs, // BUTTON DOWNLOAD PDF
                                      icon: const Icon(Icons.download),
                                      label:
                                          _isSaving
                                              ? const SizedBox(
                                                height: 16,
                                                width: 16,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                              : const Text("Download PDF"),
                                      style: ElevatedButton.styleFrom(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        backgroundColor: const Color(
                                          0xffE673B2,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: _saveProjectToDb,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xffF0F0F0,
                                        ),
                                        foregroundColor: Colors.black87,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Text("Save Project"),
                                    ),
                                  ),

                                  // --- TOMBOL BACK ---
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        // Ini akan bekerja karena kita sudah pakai Navigator.push di halaman sebelumnya
                                        Navigator.pop(context);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xffF0F0F0,
                                        ), // Abu muda
                                        foregroundColor:
                                            Colors.black87, // Teks hitam
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        side: BorderSide(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      child: const Text("Back"),
                                    ),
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
                                Text(
                                  "Generating PDF...",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
        );
      },
    );
  }

  Widget _buildHeader(String text, double scale) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14 * scale),
    ),
  );
  Widget _toolBtn(IconData icon, Function() onTap) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      border: Border.all(color: Colors.grey.shade300),
      borderRadius: BorderRadius.circular(4),
    ),
    child: InkWell(
      onTap: onTap,
      child: Icon(icon, size: 18, color: Colors.black87),
    ),
  );
}
