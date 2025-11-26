
import 'package:flutter/material.dart';

class CellStyle {
  bool isBold;
  bool isItalic;
  bool isUnderline;
  
  CellStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
  });
  
  CellStyle copyWith({bool? isBold, bool? isItalic, bool? isUnderline}) {
    return CellStyle(
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
    );
  }
}

class MergedCell {
  int startRow, startCol, rowSpan, colSpan;
  
  MergedCell({
    required this.startRow,
    required this.startCol,
    this.rowSpan = 1,
    this.colSpan = 1,
  });
  
  bool isStart(int r, int c) => r == startRow && c == startCol;
  bool contains(int r, int c) => 
      r >= startRow && r < startRow + rowSpan &&
      c >= startCol && c < startCol + colSpan;
}

class TableModel {
  String id;
  List<List<TextEditingController>> controllers;
  List<double> columnWidths; // Width untuk setiap column
  List<double> rowHeights; // Height untuk setiap row
  List<List<CellStyle>> cellStyles; // Add ini
  List<MergedCell> mergedCells; // Add ini
  double fontSize; // Font size untuk table
  int rows;
  int columns;

  TableModel({
    required this.id,
    required this.rows,
    required this.columns,
  }) : controllers = List.generate(
          rows,
          (i) => List.generate(columns, (j) => TextEditingController()),
        ),
        columnWidths = List.generate(columns, (i) => 150.0),
        rowHeights = List.generate(rows, (i) => 45.0),
        cellStyles = List.generate(
          rows,
          (i) => List.generate(columns, (j) => CellStyle()),
        ),
        mergedCells = [],
        fontSize = 12.0;

  void dispose() {
    for (var row in controllers) {
      for (var controller in row) {
        controller.dispose();
      }
    }
  }
}