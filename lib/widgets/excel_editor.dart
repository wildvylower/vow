// lib/screens/excelEditor.dart

import 'dart:typed_data';

import 'package:excel/excel.dart' as excel_pkg;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pluto_grid/pluto_grid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class ExcelEditor extends StatefulWidget {
  final String projectId;
  final String? fileId;
  final String? initialTitle;
  final Map<String, dynamic>? initialData;
  final Function(bool success) onSave;

  const ExcelEditor({
    super.key,
    required this.projectId,
    this.fileId,
    this.initialTitle,
    this.initialData,
    required this.onSave,
  });

  @override
  State<ExcelEditor> createState() => _ExcelEditorState();
}

class _ExcelEditorState extends State<ExcelEditor> {
  final TextEditingController _titleController = TextEditingController();
  late PlutoGridStateManager stateManager;

  // Key untuk menjaga agar Grid tidak tereset saat setState
  Key _gridKey = UniqueKey();

  List<PlutoColumn> columns = [];
  List<PlutoRow> rows = [];

  // Menyimpan style sel: Key = "RowKey_Field", Value = { 'b': true, 'i': true }
  Map<String, Map<String, dynamic>> _cellStyles = {};

  bool _isSaving = false;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialTitle ?? "Untitled Spreadsheet";
    _initData();
  }

  void _initData() {
    if (widget.initialData != null && widget.initialData!['columns'] != null) {
      // 1. LOAD EXISTING DATA
      var colData = List<Map<String, dynamic>>.from(
        widget.initialData!['columns'],
      );
      var rowData = List<Map<String, dynamic>>.from(
        widget.initialData!['rows'],
      );

      // Load Styles jika ada
      if (widget.initialData!['styles'] != null) {
        _cellStyles = Map<String, Map<String, dynamic>>.from(
          widget.initialData!['styles'],
        );
      }

      columns = colData
          .map((c) => _buildColumn(
                title: c['title'],
                field: c['field'],
                width: (c['width'] as num).toDouble(),
              ))
          .toList();

      rows = rowData.map((r) {
        Map<String, PlutoCell> cells = {};
        (r['cells'] as Map).forEach((key, value) {
          cells[key] = PlutoCell(value: value);
        });
        return PlutoRow(cells: cells);
      }).toList();
    } else {
      // 2. CREATE NEW SHEET (Default 10 Kolom x 50 Baris)
      columns = List.generate(
        10,
        (index) => _buildColumn(
          title: _getColumnLabel(index),
          field: 'col_$index',
          width: 100,
        ),
      );

      rows = List.generate(50, (index) {
        Map<String, PlutoCell> cells = {};
        for (var col in columns) {
          cells[col.field] = PlutoCell(value: '');
        }
        return PlutoRow(cells: cells);
      });
    }

    setState(() => _isLoaded = true);
  }

  // Builder Column dengan Custom Renderer untuk Style
  PlutoColumn _buildColumn({
    required String title,
    required String field,
    required double width,
  }) {
    return PlutoColumn(
      title: title,
      field: field,
      type: PlutoColumnType.text(),
      width: width,
      enableRowDrag: true,
      enableRowChecked: true,
      enableContextMenu: true,
      enableDropToResize: true,
      renderer: (rendererContext) {
        // Ambil style berdasarkan Row Key + Field
        final rowKey = rendererContext.row.key.toString();
        final field = rendererContext.column.field;
        final styleKey = "${rowKey}_$field";
        final style = _cellStyles[styleKey] ?? {};

        final bool isBold = style['b'] == true;
        final bool isItalic = style['i'] == true;

        return Text(
          rendererContext.cell.value.toString(),
          style: GoogleFonts.openSans(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
            fontSize: 13,
            color: Colors.black,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }

  String _getColumnLabel(int index) {
    const letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    if (index < 26) return letters[index];
    return letters[(index ~/ 26) - 1] + letters[index % 26];
  }

  // --- IMPORT EXCEL ---
  Future<void> _importExcel() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        withData: true,
      );

      if (result != null) {
        // Show Loading
        setState(() => _isLoaded = false);

        var bytes = result.files.single.bytes!;
        // Panggil library Excel dengan prefix excel_pkg
        var excel = excel_pkg.Excel.decodeBytes(bytes);

        // Ambil sheet pertama
        var table = excel.tables[excel.tables.keys.first];

        if (table != null) {
          List<PlutoColumn> newCols = [];
          List<PlutoRow> newRows = [];

          int maxCol = table.maxColumns;

          // Buat Columns (Ambil header dari baris pertama jika ada, atau default A,B,C)
          for (int i = 0; i < maxCol; i++) {
            var headerVal = table.rows.isNotEmpty
                ? table.rows[0][i]?.value?.toString()
                : null;
            newCols.add(
              _buildColumn(
                title: headerVal ?? _getColumnLabel(i),
                field: 'col_$i',
                width: 120, // Default width
              ),
            );
          }

          // Buat Rows (Mulai dari baris ke-2 / index 1 karena index 0 dipakai header)
          for (int i = 1; i < table.rows.length; i++) {
            Map<String, PlutoCell> cells = {};
            var rowData = table.rows[i];

            for (int j = 0; j < maxCol; j++) {
              var cellVal = j < rowData.length ? rowData[j]?.value : '';
              cells['col_$j'] = PlutoCell(value: cellVal?.toString() ?? '');
            }
            newRows.add(PlutoRow(cells: cells));
          }

          // Update UI State & GANTI KEY AGAR GRID RESET TOTAL
          setState(() {
            columns = newCols;
            rows = newRows;
            _cellStyles.clear();
            _isLoaded = true;
            _gridKey = UniqueKey(); // <--- PENTING: Force Rebuild Grid Baru
          });
        }
      }
    } catch (e) {
      setState(() => _isLoaded = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Import Failed: $e")),
      );
    }
  }

  // --- ACTIONS ---

  void _toggleTextStyle(String type) {
    if (stateManager.currentCell == null) return;

    final cell = stateManager.currentCell!;
    final rowKey = stateManager.currentRow!.key.toString();
    final field = stateManager.currentColumn!.field;
    final styleKey = "${rowKey}_$field";

    // Update variable map style
    final currentStyle = Map<String, dynamic>.from(_cellStyles[styleKey] ?? {});

    if (type == 'bold') {
      currentStyle['b'] = !(currentStyle['b'] ?? false);
    } else if (type == 'italic') {
      currentStyle['i'] = !(currentStyle['i'] ?? false);
    }

    _cellStyles[styleKey] = currentStyle;

    // PENTING: Jangan pakai setState(), cukup notifyListeners agar Grid refresh tampilannya saja.
    stateManager.notifyListeners();
  }

  Future<void> _saveToDB() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter file name")),
      );
      return;
    }
    setState(() => _isSaving = true);

    try {
      // Strategi Save: Simpan style berdasarkan koordinat [rowIdx, colField] untuk persistensi sederhana
      Map<String, Map<String, dynamic>> persistentStyles = {};
      int rowIdx = 0;
      for (var row in stateManager.rows) {
        for (var col in stateManager.columns) {
          final tempKey = "${row.key}_${col.field}";
          if (_cellStyles.containsKey(tempKey)) {
            // Simpan dengan key "rowIndex_field" agar bisa direstore
            persistentStyles["${rowIdx}_${col.field}"] = _cellStyles[tempKey]!;
          }
        }
        rowIdx++;
      }

      final dataToSave = {
        'columns': stateManager.columns
            .map((c) => {
                  'title': c.title,
                  'field': c.field,
                  'width': c.width,
                })
            .toList(),
        'rows': stateManager.rows
            .map((r) => {
                  'cells': r.cells.map(
                    (key, cell) => MapEntry(key, cell.value),
                  ),
                })
            .toList(),
        'styles': persistentStyles, // Simpan Styles
      };

      String? tableId;

      if (widget.fileId != null) {
        // UPDATE existing
        await Supabase.instance.client
            .from('guidebook_tables')
            .update({
              'title': _titleController.text,
              'table_data': dataToSave,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', widget.fileId!);
        tableId = widget.fileId!;
      } else {
        // INSERT new → ambil ID dari response
        final response = await Supabase.instance.client
            .from('guidebook_tables')
            .insert({
              'project_id': widget.projectId,
              'title': _titleController.text,
              'table_data': dataToSave,
            })
            .select('id')
            .single(); // Ambil satu record yang baru dibuat

        tableId = (response as Map<String, dynamic>)['id']?.toString();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Saved successfully!")),
        );

        // Kembalikan hasil ke pemanggil
        Navigator.pop(context, {
          'tableId': tableId,
          'title': _titleController.text,
        });
      }

      widget.onSave(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
      widget.onSave(false);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _addColumn() {
    int index = stateManager.columns.length;
    String field = 'col_${DateTime.now().millisecondsSinceEpoch}';
    stateManager.insertColumns(index, [
      _buildColumn(
        title: _getColumnLabel(index),
        field: field,
        width: 100,
      ),
    ]);
  }

  void _addRow() {
    stateManager.insertRows(stateManager.rows.length, [
      stateManager.getNewRow(),
    ]);
  }

  void _autoFit() {
    for (var col in stateManager.columns) {
      stateManager.autoFitColumn(context, col);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Row(
          children: [
            const Icon(Icons.table_chart, color: Color(0xff1D6F42), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: "Untitled Spreadsheet",
                  border: InputBorder.none,
                ),
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Tombol Import Excel
          IconButton(
            onPressed: _importExcel,
            icon: const Icon(Icons.upload_file, color: Colors.blueGrey),
            tooltip: "Import Excel File",
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveToDB,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save, size: 18, color: Colors.white),
              label: const Text("Save", style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1D6F42),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // TOOLBAR
          Container(
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xffF3F3F3),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                _toolbarBtn(Icons.add_box_outlined, "Column", _addColumn),
                _toolbarBtn(Icons.playlist_add, "Row", _addRow),
                const VerticalDivider(indent: 10, endIndent: 10),
                _toolbarBtn(
                  Icons.delete_outline,
                  "Delete",
                  () {
                    if (stateManager.currentColumn != null) {
                      stateManager.removeColumns([stateManager.currentColumn!]);
                    } else if (stateManager.currentRow != null) {
                      stateManager.removeRows([stateManager.currentRow!]);
                    }
                  },
                  color: Colors.red,
                ),
                const VerticalDivider(indent: 10, endIndent: 10),
                // BOLD Button
                _toolbarBtn(
                  Icons.format_bold,
                  "Bold",
                  () => _toggleTextStyle('bold'),
                ),
                // ITALIC Button
                _toolbarBtn(
                  Icons.format_italic,
                  "Italic",
                  () => _toggleTextStyle('italic'),
                ),
                const VerticalDivider(indent: 10, endIndent: 10),
                _toolbarBtn(Icons.auto_fix_high, "Auto Fit", _autoFit),
              ],
            ),
          ),

          // GRID
          Expanded(
            child: PlutoGrid(
              key: _gridKey,
              columns: columns,
              rows: rows,
              onLoaded: (PlutoGridOnLoadedEvent event) {
                stateManager = event.stateManager;
                stateManager.setShowColumnFilter(true);
                stateManager.setSelectingMode(PlutoGridSelectingMode.cell);

                // RESTORE STYLES (Jika ada data lama)
                if (widget.initialData != null &&
                    widget.initialData!['styles'] != null) {
                  // Mapping dari 'rowIndex_field' (di JSON) ke 'newRowKey_field' (di memori)
                  Map<String, dynamic> savedStyles =
                      widget.initialData!['styles'];
                  int index = 0;
                  for (var row in stateManager.rows) {
                    for (var col in stateManager.columns) {
                      String saveKey = "${index}_${col.field}";
                      if (savedStyles.containsKey(saveKey)) {
                        String currentKey = "${row.key}_${col.field}";
                        _cellStyles[currentKey] = Map<String, dynamic>.from(
                          savedStyles[saveKey],
                        );
                      }
                    }
                    index++;
                  }
                  // Refresh grid agar style muncul
                  stateManager.notifyListeners();
                }
              },
              configuration: const PlutoGridConfiguration(
                columnSize: PlutoGridColumnSizeConfig(
                  autoSizeMode: PlutoAutoSizeMode.none,
                ),
                style: PlutoGridStyleConfig(
                  gridBorderColor: Color(0xffE0E0E0),
                  gridBackgroundColor: Colors.white,
                  rowColor: Colors.white,
                  columnTextStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontSize: 13,
                  ),
                  columnHeight: 30,
                  cellTextStyle: const TextStyle(
                    fontSize: 13,
                    color: Colors.black,
                  ),
                  rowHeight: 30,
                  enableGridBorderShadow: false,
                  borderColor: Color(0xffD0D7DE),
                  activatedBorderColor: Color(0xff217346),
                  activatedColor: Color(0x33217346),
                  checkedColor: Color(0x33217346),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbarBtn(
    IconData icon,
    String label,
    VoidCallback onTap, {
    Color color = Colors.black87,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: color)),
          ],
        ),
      ),
    );
  }
}