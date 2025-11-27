import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // Pastikan import ini ada
import 'package:vow_web/widgets/excel_editor.dart'; // Import editor baru

class DocumentsPage extends StatefulWidget {
  final String projectId;
  const DocumentsPage({super.key, required this.projectId});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _fetchDocuments();
  }

  // --- FETCH DATA (Table + Uploads) ---
  Future<void> _fetchDocuments() async {
    setState(() => _isLoading = true);
    final supabase = Supabase.instance.client;

    try {
      // 1. Fetch Excel Sheets
      final tables = await supabase
          .from('guidebook_tables')
          .select('id, title, created_at, updated_at')
          .eq('project_id', widget.projectId);

      // 2. Fetch Uploaded Files (PDF/Img)
      final files = await supabase
          .from('project_documents')
          .select('id, document_name, created_at, document_type')
          .eq('project_id', widget.projectId);

      List<Map<String, dynamic>> combined = [];

      for (var t in tables) {
        combined.add({
          'id': t['id'],
          'title': t['title'],
          'type': 'excel',
          'updated': t['updated_at'] ?? t['created_at'],
          'icon': FontAwesomeIcons.table,
          'color': Colors.green,
        });
      }

      for (var f in files) {
        combined.add({
          'id': f['id'],
          'title': f['document_name'],
          'type': 'file',
          'updated': f['created_at'],
          'icon': FontAwesomeIcons.filePdf,
          'color': Colors.redAccent,
        });
      }

      // Sort by Newest
      combined.sort(
        (a, b) => DateTime.parse(
          b['updated'],
        ).compareTo(DateTime.parse(a['updated'])),
      );

      if (mounted) {
        setState(() {
          _items = combined;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- ACTIONS ---

  Future<void> _openExcel(Map<String, dynamic> item) async {
    // Fetch detail JSON dulu
    final data =
        await Supabase.instance.client
            .from('guidebook_tables')
            .select('table_data')
            .eq('id', item['id'])
            .single();

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => ExcelEditor(
              projectId: widget.projectId,
              fileId: item['id'],
              initialTitle: item['title'],
              initialData: data['table_data'], // Load data existing
              onSave: (_) => _fetchDocuments(),
            ),
      ),
    );
  }

  Future<void> _createExcel() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => ExcelEditor(
              projectId: widget.projectId,
              onSave: (_) => _fetchDocuments(),
            ),
      ),
    );
  }

  Future<void> _deleteItem(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Delete File"),
            content: Text(
              "Are you sure you want to delete '${item['title']}'?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text(
                  "Delete",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (confirm == true) {
      try {
        if (item['type'] == 'excel') {
          await Supabase.instance.client
              .from('guidebook_tables')
              .delete()
              .eq('id', item['id']);
        } else {
          await Supabase.instance.client
              .from('project_documents')
              .delete()
              .eq('id', item['id']);
          // TODO: Tambahkan logic hapus file fisik dari Storage Bucket
        }
        _fetchDocuments();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("File deleted")));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  Future<void> _renameItem(Map<String, dynamic> item) async {
    final controller = TextEditingController(text: item['title']);
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text("Rename File"),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: "New Name"),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text("Cancel"),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text("Rename"),
              ),
            ],
          ),
    );

    if (confirm == true && controller.text.isNotEmpty) {
      try {
        String table =
            item['type'] == 'excel' ? 'guidebook_tables' : 'project_documents';
        String field = item['type'] == 'excel' ? 'title' : 'document_name';

        await Supabase.instance.client
            .from(table)
            .update({field: controller.text})
            .eq('id', item['id']);
        _fetchDocuments();
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Halaman ini akan dirender di dalam Expanded -> Column (VendorNavigator)
    // Jadi kita gunakan Column langsung agar rapi.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: Title & Add Button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Project Documents",
              style: GoogleFonts.montserrat(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            // Tombol New (Dropdown)
            PopupMenuButton<String>(
              offset: const Offset(0, 40),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffE673B2),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.pink.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text(
                      "New",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              onSelected: (val) {
                if (val == 'excel') _createExcel();
                if (val == 'upload') {
                  /* TODO: Implement Upload File */
                }
              },
              itemBuilder:
                  (ctx) => [
                    const PopupMenuItem(
                      value: 'excel',
                      child: Row(
                        children: [
                          Icon(Icons.table_chart, color: Colors.green),
                          SizedBox(width: 10),
                          Text("New Spreadsheet"),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'upload',
                      child: Row(
                        children: [
                          Icon(Icons.upload_file, color: Colors.blue),
                          SizedBox(width: 10),
                          Text("Upload File"),
                        ],
                      ),
                    ),
                  ],
            ),
          ],
        ),
        const SizedBox(height: 20),

        // GRID VIEW (Google Drive Style)
        Expanded(
          child:
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.folder_open,
                          size: 60,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "No documents yet",
                          style: TextStyle(color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  )
                  : LayoutBuilder(
                    builder: (context, constraints) {
                      // Responsif Grid
                      int crossAxisCount = (constraints.maxWidth / 200)
                          .floor()
                          .clamp(2, 6);
                      return GridView.builder(
                        padding: const EdgeInsets.only(bottom: 20),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                          childAspectRatio: 1.1, // Rasio Kotak
                        ),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          return _buildFileCard(_items[index]);
                        },
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildFileCard(Map<String, dynamic> item) {
    return GestureDetector(
      onTap: () {
        if (item['type'] == 'excel') {
          _openExcel(item);
        } else {
          // Handle file viewer for PDF/Image
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Area (Icon + Context Menu)
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color:
                      item['type'] == 'excel'
                          ? const Color(0xffE8F5E9)
                          : const Color(0xffE3F2FD), // Hijau muda / Biru muda
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(item['icon'], size: 40, color: item['color']),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          size: 18,
                          color: Colors.black54,
                        ),
                        onSelected: (val) {
                          if (val == 'rename') _renameItem(item);
                          if (val == 'delete') _deleteItem(item);
                        },
                        itemBuilder:
                            (ctx) => [
                              const PopupMenuItem(
                                value: 'rename',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 16),
                                    SizedBox(width: 8),
                                    Text("Rename"),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete,
                                      size: 16,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      "Delete",
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Area (Title & Info)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        item['type'] == 'excel' ? "Spreadsheet" : "File",
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                      const Spacer(),
                      Text(
                        DateFormat(
                          'dd/MM/yy',
                        ).format(DateTime.parse(item['updated'])),
                        style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
