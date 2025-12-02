import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// 1. Definisi Kolom Tabel Vendor
ColumnWidgetModel getVendorColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "name",
      label: "Vendor Name",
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
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "cp",
      label: "Contact Person",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "phone",
      label: "Phone",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "email",
      label: "Email",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      slug: "actions",
      label: '', // Header kosong
      orderNumber: 6,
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

// 2. Fungsi Utama: Konversi Data Vendor ke Row Data Table
List<RowWidgetModel> getVendorTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? vendorData,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDelete,
}) {
  final columnWidgetModel = getVendorColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];
  final dataToUse = vendorData ?? [];

  for (var vendor in dataToUse) {
    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // 1. Vendor Name
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: vendor['name'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontWeight: FontWeight.bold,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 2. Category
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: vendor['category'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 3. Contact Person
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: vendor['contact_person'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 4. Phone
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: vendor['phone'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 5. Email
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: vendor['email'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 6. Actions
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: _vendorActionButtons(
              vendor,
              context,
              effectiveScale,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ),
        ],
      ),
    );
  }
  return rows;
}

// 3. Widget Tombol Aksi (Helper)
Widget _vendorActionButtons(
  Map<String, dynamic> vendor,
  BuildContext context,
  double effectiveScale, {
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDelete,
}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      // UPDATE: Tombol hanya muncul jika fungsi onEdit TIDAK NULL
      if (onEdit != null)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.pen,
            size: 12 * effectiveScale,
            color: Colors.black,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onEdit(vendor),
          tooltip: "Edit",
        ),

      if (onEdit != null && onDelete != null)
        SizedBox(
          width: 12 * effectiveScale,
        ), // Spasi antar ikon jika keduanya ada
      // UPDATE: Tombol hanya muncul jika fungsi onDelete TIDAK NULL
      if (onDelete != null)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.trash,
            size: 12 * effectiveScale,
            color: const Color(0xffDE6060),
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onDelete(vendor),
          tooltip: "Delete",
        ),
    ],
  );
}
