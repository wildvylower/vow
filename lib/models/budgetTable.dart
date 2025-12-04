import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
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
// PERBAIKAN: Menggunakan 'label' sesuai error log
final List<CustomTableDropDownModel> paymentStatus = [
  CustomTableDropDownModel(label: "DP"),
  CustomTableDropDownModel(label: "Paid"),
  CustomTableDropDownModel(label: "Pending"),
];

// Helper function untuk normalize status dari Supabase
String normalizeStatusFromSupabase(dynamic status) {
  if (status == null) return "Pending";
  String statusStr = status.toString().toLowerCase().trim();
  switch (statusStr) {
    case 'dp':
      return 'DP';
    case 'paid':
      return 'Paid';
    case 'pending':
      return 'Pending';
    default:
      return 'Pending';
  }
}

// Helper function untuk convert ke CustomTableDropDownModel
CustomTableDropDownModel getPaymentStatusModel(dynamic status) {
  final normalizedStatus = normalizeStatusFromSupabase(status);
  try {
    return paymentStatus.firstWhere(
      (opt) => opt.label == normalizedStatus, // Gunakan .label
      orElse: () => paymentStatus[2], // Default ke "Pending"
    );
  } catch (e) {
    return paymentStatus[2];
  }
}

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
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "estimatedCost",
      label: "Est. Cost",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "actualCost",
      label: "Act. Cost",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "difference",
      label: "Difference",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "paymentStatus",
      label: "Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      slug: "more",
      label: 'Actions',
      orderNumber: 7,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: 20,
    ),
  ];

  return ColumnWidgetModel(
    columnsList: columnList,
    backgroundColor: const Color(0xffF799BB),
    headerBorder: true,
    headerBorderColor: Colors.black,
    style: GoogleFonts.montserrat(
      color: Colors.white,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    ),
  );
}

List<RowWidgetModel> getBudgetTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? budgetData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic> item, String newStatus)? onStatusChange,
}) {
  final columnWidgetModel = getColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];
  final dataToUse = budgetData ?? [];

  for (var item in dataToUse) {
    final estimatedCost = (item['estimatedCost'] as num).toInt();
    final actualCost = (item['actualCost'] as num).toInt();
    final difference = estimatedCost - actualCost;
    final selectedPaymentOption = getPaymentStatusModel(item['paymentStatus']);

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // 1. Name
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['item'],
          ),
          // 2. Category
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['category'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 3. Est Cost
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: currencyFormatter.format(estimatedCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 4. Act Cost
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: currencyFormatter.format(actualCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 5. Difference
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: currencyFormatter.format(difference),
            style: GoogleFonts.montserrat(
              color:
                  difference >= 0
                      ? const Color(0xffE673B2)
                      : const Color(0xffA40000),
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),

          // 6. Payment Status (Dropdown)
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: selectedPaymentOption,
            dropDownOptionsList: paymentStatus,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.w600,
            ),
            onDropDownValueChange: (newValue, rowField) {
              // Handle perubahan value
              if (newValue != null && newValue is CustomTableDropDownModel) {
                rowField.value = newValue;

                // Callback ke parent untuk update DB
                if (onStatusChange != null) {
                  // PERBAIKAN: Menggunakan .label
                  onStatusChange(item, newValue.label);
                }
              }
            },
          ),

          // 7. Actions
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[6],
            value: _moreButton(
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

Widget _moreButton(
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
        constraints: const BoxConstraints(),
        onPressed: () => onEdit?.call(item),
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.copy,
          size: 12 * effectiveScale,
          color: Colors.black,
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onDuplicate?.call(item),
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.trash,
          size: 12 * effectiveScale,
          color: const Color(0xffDE6060),
        ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onDelete?.call(item),
      ),
    ],
  );
}
