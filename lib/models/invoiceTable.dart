import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// Dropdown options for status (Sama seperti Budget)
final List<CustomTableDropDownModel> invoiceStatusOptions = [
  CustomTableDropDownModel(label: "DP"),
  CustomTableDropDownModel(label: "Paid"),
  CustomTableDropDownModel(label: "Pending"),
];

// Definisi Kolom Invoice
ColumnWidgetModel getInvoiceColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "number",
      label: "Invoice No.",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "issue",
      label: "Issue Date",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "due",
      label: "Due Date",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "amount",
      label: "Amount",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "status",
      label: "Status",
      orderNumber: 5,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      slug: "action",
      label: 'Actions', // Actions
      orderNumber: 6,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: 20,
    ),
  ];

  return ColumnWidgetModel(
    columnsList: columnList,
    backgroundColor: const Color(0xffF799BB), // Warna Header Pink Vow
    headerBorder: true,
    headerBorderColor: Colors.black,
    style: GoogleFonts.montserrat(color: Colors.white, fontSize: 12),
  );
}

// Fungsi Helper Status (Copied from Budget)
CustomTableDropDownModel getInvoiceStatusModel(dynamic status) {
  String statusStr = (status ?? 'pending').toString().toLowerCase();
  if (statusStr == 'dp') return invoiceStatusOptions[0];
  if (statusStr == 'paid') return invoiceStatusOptions[1];
  return invoiceStatusOptions[2]; // Pending
}

// Generator Data Tabel
List<RowWidgetModel> getInvoiceTableData({
  required BuildContext context,
  required double effectiveScale,
  required List<Map<String, dynamic>> invoiceData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onGeneratePdf, // Action Baru
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic> item, String newStatus)? onStatusChange,
}) {
  final columnModel = getInvoiceColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];

  for (var item in invoiceData) {
    final selectedStatus = getInvoiceStatusModel(item['status']);

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // 1. Invoice Number
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
            columnHeaderModel: columnModel.columnsList[0],
            value: item['invoice_number'],
          ),
          // 2. Issue Date
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnModel.columnsList[1],
            value: item['issue_date'],
          ),
          // 3. Due Date
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnModel.columnsList[2],
            value: item['due_date'],
          ),
          // 4. Amount
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnModel.columnsList[3],
            value: item['amount'],
          ),
          // 5. Status Dropdown
          RowFieldWidgetModel(
            columnHeaderModel: columnModel.columnsList[4],
            value: selectedStatus,
            dropDownOptionsList: invoiceStatusOptions,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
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
          // 6. Action Buttons
          RowFieldWidgetModel(
            columnHeaderModel: columnModel.columnsList[5],
            value: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Edit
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
                SizedBox(width: 12 * effectiveScale),

                // Generate PDF (GANTI DUPLICATE)
                IconButton(
                  icon: FaIcon(
                    FontAwesomeIcons.filePdf,
                    size: 14 * effectiveScale,
                    color: Colors.redAccent,
                  ), // Icon PDF Merah
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => onGeneratePdf?.call(item),
                ),

                SizedBox(width: 12 * effectiveScale),

                // Delete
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
            ),
          ),
        ],
      ),
    );
  }
  return rows;
}
