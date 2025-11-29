// lib/widgets/tableEditor.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vow_web/models/tableGuidebook.dart';

// Helper extension (jika belum ada di tempat lain)
extension IterableExtension<T> on Iterable<T> {
  T? get firstOrNull {
    if (isEmpty) return null;
    return first;
  }
}

// Tombol delete kecil (sama seperti sebelumnya)
class _DeleteButton extends StatelessWidget {
  final VoidCallback onPressed;
  final double scaleFactor;
  const _DeleteButton({
    required this.onPressed,
    required this.scaleFactor,
    Key? key,
  }) : super(key: key);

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
        padding: EdgeInsets.all(4 * scaleFactor),
        constraints: const BoxConstraints(),
        tooltip: 'Delete',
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
  final void Function(double size) onFontSizeChange;
  final void Function(int colIndex) onDeleteColumn;
  final void Function(int rowIndex) onDeleteRow;
  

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
    required this.onFontSizeChange,
    required this.onDeleteRow,
    required this.onDeleteColumn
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
          final isSelectedTable = selectedTableIndex == tableIndex;

          return GestureDetector(
            onTap: () {
              // Auto-select (0,0) when clicking table container
              onCellTap(0, 0);
            },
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
                  // === Header Actions ===
                  if (isSelectedTable)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0 * scaleFactor),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline, size: 18),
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
                                icon: const Icon(Icons.delete_outline, size: 18),
                                onPressed: onDeleteTable,
                                tooltip: 'Delete Table',
                                color: Colors.red,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          ),
                          // Font Size Dropdown
                          Row(
                            children: [
                              Text(
                                'Font: ',
                                style: TextStyle(
                                  fontSize: 12 * scaleFactor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xffF0F0F0),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<double>(
                                    value: table.fontSize,
                                    isDense: true,
                                    icon: const Icon(Icons.arrow_drop_down, size: 16),
                                    items: [8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0, 24.0]
                                        .map((size) => DropdownMenuItem(
                                              value: size,
                                              child: Text(
                                                size.toInt().toString(),
                                                style: TextStyle(fontSize: 11 * scaleFactor),
                                              ),
                                            ))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) onFontSizeChange(val);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  SizedBox(height: 10 * scaleFactor),

                  // === Custom Table (Stack-based) ===
                 _CustomTable(
                    table: table,
                    isSelected: isSelectedTable,
                    selectedCellRow: selectedCellRow,
                    selectedCellCol: selectedCellCol,
                    scaleFactor: scaleFactor,
                    onCellTap: onCellTap,
                    onUpdateColumnWidth: onUpdateColumnWidth,
                    onUpdateRowHeight: onUpdateRowHeight,
                    onDeleteColumn: onDeleteColumn, // ✅ BENAR
                    onDeleteRow: onDeleteRow,       // ✅ BENAR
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

// Widget internal: Custom Table dengan Stack
class _CustomTable extends StatelessWidget {
  final TableModel table;
  final bool isSelected;
  final int? selectedCellRow;
  final int? selectedCellCol;
  final double scaleFactor;
  final void Function(int row, int col) onCellTap;
  final void Function(int colIndex, double width) onUpdateColumnWidth;
  final void Function(int rowIndex, double height) onUpdateRowHeight;
  final void Function(int colIndex) onDeleteColumn;
  final void Function(int rowIndex) onDeleteRow;

  const _CustomTable({
    required this.table,
    required this.isSelected,
    required this.selectedCellRow,
    required this.selectedCellCol,
    required this.scaleFactor,
    required this.onCellTap,
    required this.onUpdateColumnWidth,
    required this.onUpdateRowHeight,
    required this.onDeleteColumn,
    required this.onDeleteRow,
  });

  @override
  Widget build(BuildContext context) {
    final totalWidth = table.columnWidths.reduce((a, b) => a + b);
    final totalHeight = table.rowHeights.reduce((a, b) => a + b);

    return SizedBox(
      width: totalWidth,
      height: totalHeight,
      child: Stack(
        children: List.generate(table.rows, (rowIndex) {
          return List.generate(table.columns, (colIndex) {
            // Skip if covered by another merged cell
            final isCovered = table.mergedCells.any((m) =>
                m.contains(rowIndex, colIndex) && !m.isStart(rowIndex, colIndex));
            if (isCovered) return const SizedBox.shrink();

            // Get merge info
            final mergedCell = table.mergedCells.firstWhere(
              (m) => m.isStart(rowIndex, colIndex),
              orElse: () => MergedCell(
                startRow: rowIndex,
                startCol: colIndex,
                rowSpan: 1,
                colSpan: 1,
              ),
            );

            // Position & size
            final x = table.columnWidths.take(colIndex).reduce((a, b) => a + b);
            final y = table.rowHeights.take(rowIndex).reduce((a, b) => a + b);
            final width = table.columnWidths.skip(colIndex).take(mergedCell.colSpan).reduce((a, b) => a + b);
            final height = table.rowHeights.skip(rowIndex).take(mergedCell.rowSpan).reduce((a, b) => a + b);

            final cellStyle = table.cellStyles[rowIndex][colIndex];
            final isSelectedCell = selectedCellRow == rowIndex && selectedCellCol == colIndex;

            return Positioned(
              left: x,
              top: y,
              width: width,
              height: height,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelectedCell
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
                      controller: table.controllers[rowIndex][colIndex],
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: '',
                      ),
                      style: TextStyle(
                        fontSize: table.fontSize,
                        fontWeight: cellStyle.isBold
                            ? FontWeight.bold
                            : (rowIndex == 0 ? FontWeight.bold : FontWeight.normal),
                        fontStyle: cellStyle.isItalic ? FontStyle.italic : FontStyle.normal,
                        decoration: cellStyle.isUnderline ? TextDecoration.underline : TextDecoration.none,
                      ),
                      maxLines: null,
                      onTap: () => onCellTap(rowIndex, colIndex),
                    ),

                    // Column Resize Handle
                    if (isSelected && colIndex < table.columns - 1)
                      Positioned(
                        right: -4,
                        top: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onPanUpdate: (details) => onUpdateColumnWidth(
                            colIndex,
                            (table.columnWidths[colIndex] + details.delta.dx).clamp(50, 500),
                          ),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeColumn,
                            child: Container(
                              width: 8,
                              color: Colors.transparent,
                              child: Center(
                                child: Container(
                                  width: 2,
                                  color: const Color(0xffE673B2).withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Row Resize Handle
                    if (isSelected && rowIndex < table.rows - 1)
                      Positioned(
                        bottom: -4,
                        left: 0,
                        right: 0,
                        child: GestureDetector(
                          onPanUpdate: (details) => onUpdateRowHeight(
                            rowIndex,
                            (table.rowHeights[rowIndex] + details.delta.dy).clamp(30, 200),
                          ),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.resizeRow,
                            child: Container(
                              height: 8,
                              color: Colors.transparent,
                              child: Center(
                                child: Container(
                                  height: 2,
                                  color: const Color(0xffE673B2).withOpacity(0.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Delete Column Button (first row only)
                    if (isSelected && rowIndex == 0 && table.columns > 1)
                      Positioned(
                        top: -8,
                        right: -8,
                        child: _DeleteButton(
                          onPressed: () => onDeleteColumn(colIndex),
                          scaleFactor: scaleFactor,
                        ),
                      ),

                    // Delete Row Button (first column only)
                    if (isSelected && colIndex == 0 && table.rows > 1)
                      Positioned(
                        left: -8,
                        top: -8,
                        child: _DeleteButton(
                          onPressed: () => onDeleteRow(rowIndex),
                          scaleFactor: scaleFactor,
                        ),
                      ),
                  ],
                ),
              ),
            );
          });
        }).expand((list) => list).toList(),
      ),
    );
  }
}