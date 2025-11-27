import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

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
    // --- KOLOM DESKRIPSI (Updated) ---
    ColumnHeaderModel(
      id: 2,
      slug: "description",
      label: "Description",
      orderNumber: 2,
      columnType: RowFieldWidgetType.customWidget, // Custom agar bisa wrap text
      fixedWidth: 40,
    ),
    // ---------------------------------
    ColumnHeaderModel(
      id: 3,
      slug: "completedBy",
      label: "Executed By",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "deadline",
      label: "Deadline",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "priority",
      label: "Priority",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "status",
      label: "Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.textWidget,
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
    style: GoogleFonts.montserrat(color: Colors.white, fontSize: 12),
  );
}

List<RowWidgetModel> getTaskTableData({
  required BuildContext context,
  required double effectiveScale,
  required List<Map<String, dynamic>> taskData,
  required String userRole,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic>)? onComplete,
}) {
  final columnWidgetModel = getColumnList(effectiveScale);
  List<RowWidgetModel> rows = [];

  for (var item in taskData) {
    String deadlineStr = '-';
    if (item['deadline'] != null) {
      deadlineStr = item['deadline'];
    }

    rows.add(
      RowWidgetModel(
        rowFieldList: [
          // 1. Task Name
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.w600,
            ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['task'],
          ),
          // 2. Description (Tanpa Wrap / Single Line)
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: Container(
              // Container membantu membatasi area agar ellipsis bekerja dengan baik
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                item['description'] ?? '-',
                style: GoogleFonts.montserrat(
                  color: Colors.black87,
                  fontSize: 11 * effectiveScale,
                ),
                maxLines: 1, // Paksa hanya 1 baris
                overflow:
                    TextOverflow.ellipsis, // Potong teks dengan tanda '...'
                softWrap: false, // Matikan wrapping
              ),
            ),
          ),
          // 3. Executed By
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['completed_by'] ?? '-',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 4. Deadline
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: deadlineStr,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 5. Priority
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: item['priority'] ?? 'High',
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
          ),
          // 6. Status
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: item['status'],
            style: GoogleFonts.montserrat(
              color: _getStatusColor(item['status']),
              fontSize: 12 * effectiveScale,
              fontWeight: FontWeight.bold,
            ),
          ),
          // 7. Actions
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[6],
            value: _buildActionButtons(
              item,
              effectiveScale,
              userRole,
              onEdit,
              onDuplicate,
              onDelete,
              onComplete,
            ),
          ),
        ],
      ),
    );
  }
  return rows;
}

Color _getStatusColor(String status) {
  switch (status) {
    case 'Completed':
      return Colors.green;
    case 'Overdue':
      return Colors.red;
    case 'In Progress':
      return Colors.orange;
    default:
      return Colors.black;
  }
}

Widget _buildActionButtons(
  Map<String, dynamic> item,
  double scale,
  String userRole,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic>)? onComplete,
) {
  bool isManager = userRole == 'MANAJEMEN_WO';
  bool isCompleted = item['status'] == 'Completed';

  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (!isCompleted)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.check,
            size: 14 * scale,
            color: Colors.green,
          ),
          padding: EdgeInsets.zero,
          tooltip: "Complete Task",
          constraints: const BoxConstraints(),
          onPressed: () => onComplete?.call(item),
        ),

      if (!isCompleted) SizedBox(width: 8 * scale),

      if (isManager)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.pen,
            size: 12 * scale,
            color: Colors.black,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onEdit?.call(item),
        ),

      if (isManager) SizedBox(width: 8 * scale),

      if (isManager)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.copy,
            size: 12 * scale,
            color: Colors.black,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onDuplicate?.call(item),
        ),

      if (isManager) SizedBox(width: 8 * scale),

      if (isManager)
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.trash,
            size: 12 * scale,
            color: const Color(0xffDE6060),
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onDelete?.call(item),
        ),
    ],
  );
}
