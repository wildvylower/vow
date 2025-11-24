import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// Currency formatter for Rupiah
final currencyFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

// Dropdown options for status
final List<CustomTableDropDownModel> paymentStatus = [
  CustomTableDropDownModel(label: "DP"),
  CustomTableDropDownModel(label: "Paid"),
  CustomTableDropDownModel(label: "Pending"),
];

// Helper function untuk normalize status dari Supabase
String normalizeStatusFromSupabase(dynamic status) {
  if (status == null) return "Pending";

  String statusStr = status.toString().toLowerCase().trim();

  // Map lowercase ke proper case
  switch (statusStr) {
    case 'dp':
      return 'DP';
    case 'paid':
      return 'Paid';
    case 'pending':
      return 'Pending';
    default:
      return 'Pending'; // Default fallback
  }
}

// Helper function untuk convert ke CustomTableDropDownModel
CustomTableDropDownModel getPaymentStatusModel(dynamic status) {
  final normalizedStatus = normalizeStatusFromSupabase(status);

  // Find matching dropdown option
  try {
    return paymentStatus.firstWhere(
      (opt) => opt.label == normalizedStatus,
      orElse: () => paymentStatus[2], // Default ke "Pending"
    );
  } catch (e) {
    print('Error finding status model: $e');
    return paymentStatus[2]; // Default ke "Pending"
  }
}

// Function to define table columns
ColumnWidgetModel getColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "name",
      label: "Item Name",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "category",
      label: "Category",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "estimatedCost",
      label: "Estimated Cost",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "actualCost",
      label: "Actual Cost",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "difference",
      label: "Difference",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "paymentStatus",
      label: "Payment Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      slug: "more",
      label: '',
      orderNumber: 7,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: 20,
    ),
  ];

  return ColumnWidgetModel(
    columnsList: columnList,
    backgroundColor: Color(0xffF799BB),
    headerBorder: true,
    headerBorderColor: Colors.black,
    style: GoogleFonts.montserrat(color: Colors.white, fontSize: 12),
  );
}

List<Map<String, dynamic>> dummyList = [
  {
    "item": "Venue",
    "category": "Venue",
    "estimatedCost": 5000000,
    "actualCost": 4500000,
    "paymentStatus": "DP",
  },
  {
    "item": "Catering",
    "category": "Catering",
    "estimatedCost": 10000000,
    "actualCost": 11000000,
    "paymentStatus": "Paid",
  },
  {
    "item": "Decoration",
    "category": "Decoration",
    "estimatedCost": 3000000,
    "actualCost": 2800000,
    "paymentStatus": "Pending",
  },
];

int calculateDifference(int estimatedCost, int actualCost) {
  return estimatedCost - actualCost;
}

// FUNGSI UTAMA - Dengan parameter budgetData
List<RowWidgetModel> getBudgetTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? budgetData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic> item, String newStatus)?
  onStatusChange, // <--- BARU
}) {
  final columnWidgetModel = getColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];
  final dataToUse = budgetData ?? dummyList;

  for (var item in dataToUse) {
    final estimatedCost = (item['estimatedCost'] as num).toInt();
    final actualCost = (item['actualCost'] as num).toInt();
    final difference = calculateDifference(estimatedCost, actualCost);
    final selectedPaymentOption = getPaymentStatusModel(item['paymentStatus']);

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // ... (Kolom 0-4 Sama persis seperti sebelumnya: Name, Category, Cost, Diff) ...
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['item'],
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['category'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: currencyFormatter.format(estimatedCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: currencyFormatter.format(actualCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: currencyFormatter.format(difference),
            style: GoogleFonts.montserrat(
              color: difference >= 0 ? Color(0xffE673B2) : Color(0xffA40000),
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),

          // Payment Status (Index 5) - UPDATED LOGIC
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: selectedPaymentOption,
            dropDownOptionsList: paymentStatus,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            onDropDownValueChange: (newValue, rowField) {
              if (newValue != null && newValue is CustomTableDropDownModel) {
                rowField.value = newValue; // Update UI lokal tabel

                // Panggil callback update ke database
                if (onStatusChange != null) {
                  onStatusChange(item, newValue.label);
                }
              }
            },
          ),

          // Actions (Index 6) - Tetap sama
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[6],
            value: moreButton(
              item,
              context,
              effectiveScale,
              onEdit: onEdit,
              onDuplicate: onDuplicate,
              onDelete: onDelete,
            ),
          ),
        ],
      ),
    );
  }
  return rows;
}

// More button
Widget moreButton(
  Map<String, dynamic> item,
  BuildContext context,
  double effectiveScale, {
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.pen,
          size: 12 * effectiveScale,
          color: Colors.black,
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onEdit != null) {
            onEdit(item);
          } else {
            print('Edit item: ${item['item']}');
          }
        },
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.copy,
          size: 12 * effectiveScale,
          color: Colors.black,
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onDuplicate != null) {
            onDuplicate(item);
          } else {
            print('Duplicate item: ${item['item']}');
          }
        },
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.trash,
          size: 12 * effectiveScale,
          color: Color(0xffDE6060),
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onDelete != null) {
            onDelete(item);
          } else {
            print('Delete item: ${item['item']}');
          }
        },
      ),
    ],
  );
}
