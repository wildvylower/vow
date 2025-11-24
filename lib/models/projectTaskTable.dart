import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// Dropdown options for status
final List<CustomTableDropDownModel> statusOptions = [
  CustomTableDropDownModel(label: "To Do"),
  CustomTableDropDownModel(label: "In Progress"),
  CustomTableDropDownModel(label: "Completed"),
  CustomTableDropDownModel(label: "Overdue"),
];

late ColumnWidgetModel columnWidgetModel;
final DateFormat dateFormatter = DateFormat('dd MMM yyyy');

ColumnWidgetModel getColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "task",
      label: "Task",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "assignedTo",
      label: "Assigned To",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "deadline",
      label: "Deadline",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "priority",
      label: "Priority",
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
    ),
    ColumnHeaderModel(
      slug: "more",
      label: '',
      orderNumber: 6,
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

// DATA DUMMY (Default jika data kosong)
List<Map<String, dynamic>> dummyList = [
  {
    "task": "Book Vendor",
    "assigned":
        "Sumbul", // Sesuaikan key dengan task.dart ('assigned', bukan 'assignedTo')
    "deadline": "15 Nov 2025",
    "priority": "High",
    "status": "To Do",
  },
];

// FUNGSI UTAMA
List<RowWidgetModel> getTaskTableData({
  required BuildContext context,
  required double effectiveScale,
  List<Map<String, dynamic>>? taskData, // <--- TAMBAHAN PARAMETER INI
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
}) {
  final columnWidgetModel = getColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];

  // Gunakan taskData jika ada, jika tidak gunakan dummyList
  final dataToUse = taskData ?? dummyList;

  for (var item in dataToUse) {
    // Helper untuk cari status model yang cocok
    CustomTableDropDownModel selectedStatus = statusOptions.firstWhere(
      (opt) => opt.label == item['status'],
      orElse: () => statusOptions[0],
    );

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // Task
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['task'],
          ),
          // Assigned To
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value:
                item['assigned'] ??
                '-', // Pastikan key sama dengan mapping di task.dart
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // Deadline
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['deadline'], // Data dari task.dart sudah string format
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // Priority
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: item['priority'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // Status Dropdown
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: selectedStatus,
            dropDownOptionsList: statusOptions,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            onDropDownValueChange: (newValue, rowField) {
              if (newValue != null) {
                rowField.value = newValue;
                // TODO: Tambahkan callback onStatusChange jika ingin update status langsung di tabel
              }
            },
          ),
          // More Actions
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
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
          if (onEdit != null) onEdit(item);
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
          if (onDuplicate != null) onDuplicate(item);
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
          if (onDelete != null) onDelete(item);
        },
      ),
    ],
  );
}
