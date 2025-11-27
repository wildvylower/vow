// File: lib/widgets/tableEditor.dart

import 'package:flutter/material.dart';
// Sesuaikan dengan path yang benar ke model Anda
import 'package:vow_web/models/tableGuidebook.dart';

// Extension untuk kompatibilitas firstOrNull (jika versi Dart Anda mendukungnya,
// jika tidak, gunakan dart:collection, atau cara isNotEmpty ? first : null)
extension IterableExtension<T> on Iterable<T> {
  T? get firstOrNull {
    if (isEmpty) return null;
    return first;
  }
}

// Widget Bantuan Kecil untuk tombol Delete di atas Tabel
class _DeleteButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _DeleteButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.red,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: const Icon(Icons.close, size: 10, color: Colors.white),
        onPressed: onPressed,
        padding: EdgeInsets.all(4),
        constraints: const BoxConstraints(),
        tooltip: 'Delete Row/Column',
      ),
    );
  }
}

class TableEditorWidget extends StatelessWidget {
  final List<TableModel> tables;
  final int? selectedTableIndex;
  final int? selectedCellRow;
  final int? selectedCellCol;
  final double scaleFactor;
  final void Function(int colIndex, double width) onUpdateColumnWidth;
  final void Function(int rowIndex, double height) onUpdateRowHeight;
  final void Function(int rowIndex, int colIndex) onCellTap;
  final VoidCallback onTableDeselect;
  final VoidCallback onAddRow;
  final VoidCallback onAddColumn;
  final VoidCallback onDeleteTable;

  const TableEditorWidget({
    super.key,
    required this.tables,
    required this.selectedTableIndex,
    required this.selectedCellRow,
    required this.selectedCellCol,
    required this.scaleFactor,
    required this.onUpdateColumnWidth,
    required this.onUpdateRowHeight,
    required this.onCellTap,
    required this.onTableDeselect,
    required this.onAddRow,
    required this.onAddColumn,
    required this.onDeleteTable,
  });

  @override
  Widget build(BuildContext context) {
    if (tables.isEmpty) return const SizedBox.shrink();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTableDeselect,
      child: Column(
        children: List.generate(tables.length, (tableIndex) {
          final table = tables[tableIndex];
          final isSelected = selectedTableIndex == tableIndex;

          void selectThisTable() {
            // Panggil onCellTap dengan sel (0,0) untuk memilih tabel di parent state
            onCellTap(0, 0);
          }

          return GestureDetector(
            onTap: selectThisTable,
            child: Container(
              margin: EdgeInsets.only(bottom: 20 * scaleFactor),
              padding: EdgeInsets.symmetric(vertical: 12 * scaleFactor),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Table Header dengan Actions
                  if (isSelected)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.0 * scaleFactor,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  size: 18,
                                ),
                                onPressed: onAddRow,
                                tooltip: 'Add Row',
                                color: const Color(0xffE673B2),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              SizedBox(width: 8 * scaleFactor),
                              IconButton(
                                icon: const Icon(Icons.view_column, size: 18),
                                onPressed: onAddColumn,
                                tooltip: 'Add Column',
                                color: const Color(0xffE673B2),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                              SizedBox(width: 8 * scaleFactor),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                ),
                                onPressed: onDeleteTable,
                                tooltip: 'Delete Table',
                                color: Colors.red,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          ),
                          // Font Size Control diabaikan di sini
                          const SizedBox.shrink(),
                        ],
                      ),
                    ),

                  SizedBox(height: 10 * scaleFactor),

                  // Table Content
                  Table(
                    border: TableBorder.all(
                      color: isSelected ? Colors.black : Colors.grey.shade300,
                      width: isSelected ? 1.5 : 1,
                    ),
                    columnWidths: Map.fromIterable(
                      List.generate(table.columns, (i) => i),
                      key: (i) => i,
                      value: (i) => FixedColumnWidth(table.columnWidths[i]),
                    ),
                    children: List.generate(table.rows, (rowIndex) {
                      return TableRow(
                        decoration: const BoxDecoration(color: Colors.white),
                        children: List.generate(table.columns, (colIndex) {
                          // 1. Cek apakah sel ini ditelan (bukan sel awal dari merge)
                          final mergedCellList = table.mergedCells.where(
                            (m) =>
                                m.contains(rowIndex, colIndex) &&
                                !m.isStart(rowIndex, colIndex),
                          );
                          final mergedCell = mergedCellList.firstOrNull;

                          if (mergedCell != null) {
                            return const SizedBox.shrink(); // Sembunyikan sel yang ditelan
                          }

                          // 2. Cek apakah sel ini adalah sel awal yang digabungkan
                          final startMergedCellList = table.mergedCells.where(
                            (m) => m.isStart(rowIndex, colIndex),
                          );
                          final startMergedCell =
                              startMergedCellList.firstOrNull;

                          final isSelectedCell =
                              selectedCellRow == rowIndex &&
                              selectedCellCol == colIndex;
                          final cellStyle =
                              table.cellStyles[rowIndex][colIndex];

                          return TableCell(
                            verticalAlignment: TableCellVerticalAlignment.fill,

                            // **SOLUSI UNTUK COLSPAN DI FLUTTER TABLE BAWAAN:**
                            // Jika ada ColSpan, kita harus membungkusnya di widget Column.
                            // Karena Table Flutter sangat kaku, kita hanya akan menggunakan ColSpan
                            // untuk memicu lebar agar melebar di baris yang sama (walaupun tidak sempurna).
                            // Untuk kasus ini, kita HANYA akan menerapkan RowSpan secara eksplisit.
                            // ColumnSpan tidak ada di TableCell, jadi kita HAPUS.
                            child: Container(
                              // Hitung tinggi berdasarkan rowSpan (RowSpan akan bekerja dengan benar)
                              height:
                                  table.rowHeights[rowIndex] *
                                  (startMergedCell?.rowSpan ?? 1),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color:
                                      isSelectedCell
                                          ? const Color(0xff6366F1)
                                          : isSelected
                                          ? Colors.black
                                          : Colors.grey.shade300,
                                  width: isSelectedCell ? 2.0 : 1.0,
                                ),
                              ),
                              padding: EdgeInsets.all(8 * scaleFactor),
                              child: Stack(
                                children: [
                                  // Text Field
                                  TextField(
                                    controller:
                                        table.controllers[rowIndex][colIndex],
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: '',
                                    ),
                                    style: TextStyle(
                                      fontSize: table.fontSize,
                                      // Terapkan CellStyles yang sudah ada
                                      fontWeight:
                                          cellStyle.isBold
                                              ? FontWeight.bold
                                              : (rowIndex == 0
                                                  ? FontWeight.bold
                                                  : FontWeight.normal),
                                      fontStyle:
                                          cellStyle.isItalic
                                              ? FontStyle.italic
                                              : FontStyle.normal,
                                      decoration:
                                          cellStyle.isUnderline
                                              ? TextDecoration.underline
                                              : TextDecoration.none,
                                    ),
                                    maxLines: null,
                                    onTap: () => onCellTap(rowIndex, colIndex),
                                  ),

                                  // Column Resize Handle (right edge)
                                  if (isSelected &&
                                      colIndex < table.columns - 1)
                                    Positioned(
                                      right: -4,
                                      top: 0,
                                      bottom: 0,
                                      child: GestureDetector(
                                        onPanUpdate:
                                            (details) => onUpdateColumnWidth(
                                              colIndex,
                                              table.columnWidths[colIndex] +
                                                  details.delta.dx,
                                            ),
                                        child: MouseRegion(
                                          cursor:
                                              SystemMouseCursors.resizeColumn,
                                          child: Container(
                                            width: 8,
                                            color: Colors.transparent,
                                            child: Center(
                                              child: Container(
                                                width: 2,
                                                color: const Color(
                                                  0xffE673B2,
                                                ).withOpacity(0.5),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Row Resize Handle (bottom edge)
                                  if (isSelected && rowIndex < table.rows - 1)
                                    Positioned(
                                      bottom: -4,
                                      left: 0,
                                      right: 0,
                                      child: GestureDetector(
                                        onPanUpdate:
                                            (details) => onUpdateRowHeight(
                                              rowIndex,
                                              table.rowHeights[rowIndex] +
                                                  details.delta.dy,
                                            ),
                                        child: MouseRegion(
                                          cursor: SystemMouseCursors.resizeRow,
                                          child: Container(
                                            height: 8,
                                            color: Colors.transparent,
                                            child: Center(
                                              child: Container(
                                                height: 2,
                                                color: const Color(
                                                  0xffE673B2,
                                                ).withOpacity(0.5),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Delete column button (first row only)
                                  if (isSelected &&
                                      rowIndex == 0 &&
                                      table.columns > 1)
                                    Positioned(
                                      top: -8,
                                      right: -8,
                                      child: _DeleteButton(
                                        onPressed: onAddColumn,
                                      ),
                                    ),

                                  // Delete row button (first column only)
                                  if (isSelected &&
                                      colIndex == 0 &&
                                      table.rows > 1)
                                    Positioned(
                                      left: -8,
                                      top: -8,
                                      child: _DeleteButton(
                                        onPressed: onDeleteTable,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
