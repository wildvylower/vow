import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';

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

// Helper function untuk status dari Supabase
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
      (opt) => opt.label == normalizedStatus,
      orElse: () => paymentStatus[2], // Default ke "Pending"
    );
  } catch (e) {
    return paymentStatus[2];
  }
}

// 1. Update: Tambah Context untuk deteksi Mobile
ColumnWidgetModel getColumnList(BuildContext context, double effectiveScale) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;

  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "name",
      label: "Item Name",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 35 : 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "category",
      label: "Category",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "estimatedCost",
      label: "Est. Cost",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "actualCost",
      label: "Act. Cost",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "difference",
      label: "Difference",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "paymentStatus",
      label: "Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: isMobile ? 25 : 25,
    ),
    ColumnHeaderModel(
      slug: "more",
      label: 'Actions',
      orderNumber: 7,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: isMobile ? 20 : 20,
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

// 2. Update: Generate Rows
List<RowWidgetModel> getBudgetTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? budgetData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic> item, String newStatus)? onStatusChange,
}) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;
  final columnWidgetModel = getColumnList(context, effectiveScale);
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
              if (newValue != null && newValue is CustomTableDropDownModel) {
                rowField.value = newValue;
                if (onStatusChange != null) {
                  onStatusChange(item, newValue.label);
                }
              }
            },
          ),

          // 7. Actions (Responsive)
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[6],
            value: _moreButton(
              item,
              context,
              effectiveScale,
              isMobile, // Pass isMobile status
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

// 3. Update: Tombol Aksi Responsif
Widget _moreButton(
  Map<String, dynamic> item,
  BuildContext context,
  double effectiveScale,
  bool isMobile, {
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
}) {
  // --- MOBILE: POPUP MENU ---
  if (isMobile) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      color: Colors.white, // Background Putih
      surfaceTintColor: Colors.white,
      icon: FaIcon(
        FontAwesomeIcons.ellipsisVertical,
        size: 16 * effectiveScale,
        color: Colors.grey,
      ),
      onSelected: (value) {
        if (value == 'edit') onEdit?.call(item);
        if (value == 'duplicate') onDuplicate?.call(item);
        if (value == 'delete') onDelete?.call(item);
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem(
            value: 'edit',
            child: Row(
              children: [
                Icon(Icons.edit, color: Colors.black, size: 20),
                SizedBox(width: 10),
                Text("Edit", style: GoogleFonts.montserrat(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'duplicate',
            child: Row(
              children: [
                Icon(Icons.copy, color: Colors.black, size: 20),
                SizedBox(width: 10),
                Text("Duplicate", style: GoogleFonts.montserrat(fontSize: 12)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(Icons.delete, color: const Color(0xffDE6060), size: 20),
                SizedBox(width: 10),
                Text(
                  "Delete",
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    color: const Color(0xffDE6060),
                  ),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }

  // --- DESKTOP: ROW ICON ---
  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        icon:  Icon(
          Icons.edit, 
          color: Colors.black,
          size: 12 * effectiveScale,),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onEdit?.call(item),
        tooltip: 'Edit',
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: Icon(
            Icons.copy,
            color: Colors.black,
            size: 12 * effectiveScale,
          ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onDuplicate?.call(item),
        tooltip: 'Duplicate',
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon:  Icon(
            Icons.delete,
            color: Color(0xffDE6060),
            size: 12 * effectiveScale,
          ),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: () => onDelete?.call(item),
        tooltip: 'Delete',
      ),
    ],
  );
}
