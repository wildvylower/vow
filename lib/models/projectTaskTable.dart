import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';

late ColumnWidgetModel columnWidgetModel;
final DateFormat dateFormatter = DateFormat('dd MMM yyyy');

ColumnWidgetModel getColumnList(BuildContext context, double effectiveScale) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;

  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "task",
      label: "Task",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 40 : 30, // Lebih lebar di mobile
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "description",
      label: "Description",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 50 : 40,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "completedBy",
      label: "Executed By",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 20,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "deadline",
      label: "Deadline",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 30 : 20,
    ),
    // Sembunyikan Priority di Mobile agar muat
    if (!isMobile)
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
      fixedWidth: isMobile ? 30 : 25,
    ),
    ColumnHeaderModel(
      slug: "more",
      label: 'Actions',
      orderNumber: 7,
      columnType: RowFieldWidgetType.customWidget,
      fixedWidth: isMobile ? 25 : 20,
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
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;
  final columnWidgetModel = getColumnList(context, effectiveScale);
  List<RowWidgetModel> rows = [];

  for (var item in taskData) {
    String deadlineStr = '-';
    if (item['deadline'] != null) {
      deadlineStr = item['deadline'];
    }

    // List dasar field
    List<RowFieldWidgetModel> fields = [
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

      // 2. Description
      RowFieldWidgetModel(
        columnHeaderModel: columnWidgetModel.columnsList[1],
        value: item['description'] ?? '-',
        style: GoogleFonts.montserrat(
          color: Colors.black,
          fontSize: 12 * effectiveScale,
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
    ];

    // 5. Priority (Hanya Desktop/Tablet)
    if (!isMobile) {
      fields.add(
        RowFieldWidgetModel(
          columnHeaderModel: columnWidgetModel.columnsList[4],
          value: item['priority'] ?? 'High',
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12 * effectiveScale,
          ),
        ),
      );
    }

    // 6. Status
    fields.add(
      RowFieldWidgetModel(
        columnHeaderModel:
            isMobile
                ? columnWidgetModel.columnsList[4]
                : columnWidgetModel.columnsList[5],
        value: item['status'],
        style: GoogleFonts.montserrat(
          color: _getStatusColor(item['status']),
          fontSize: 12 * effectiveScale,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    // 7. Actions
    fields.add(
      RowFieldWidgetModel(
        columnHeaderModel:
            isMobile
                ? columnWidgetModel.columnsList[5]
                : columnWidgetModel.columnsList[6],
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
    );

    rows.add(RowWidgetModel(rowFieldList: fields));
  }
  return rows;
}

Color _getStatusColor(String status) {
  String st = status.toLowerCase();
  if (st == 'completed') return Colors.green;
  if (st == 'overdue') return Colors.red;
  if (st == 'in progress') return Colors.orange;
  return Colors.black;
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
  // 1. Identifikasi Role
  bool isManager = userRole == 'MANAJEMEN_WO';
  bool isInternalTeam = userRole == 'TIM_INTERNAL_WO';
  bool isClient = userRole.toLowerCase() == 'client';

  // 2. Tentukan Izin Akses
  // - Siapa yang boleh mengeksekusi tugas (Start/Complete)? Manager & Tim Internal
  bool canExecute = isManager || isInternalTeam;
  // - Siapa yang boleh mengedit data tugas? Hanya Manager
  bool canManage = isManager;

  String status = (item['status'] ?? '').toString().toLowerCase();
  bool isCompleted = status == 'completed';

  // Jika Client, return kosong (tidak ada tombol aksi)
  if (isClient) return const SizedBox();

  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      // TOMBOL START / COMPLETE
      if (canExecute && !isCompleted) ...[
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.check,
            size: 14 * scale,
            color: Colors.green,
          ),
          padding: EdgeInsets.zero,
          tooltip: status == 'to do' ? "Start Task" : "Complete Task",
          constraints: const BoxConstraints(),
          onPressed: () => onComplete?.call(item),
        ),
        SizedBox(width: 8 * scale),
      ],

      // TOMBOL EDIT (Hanya Manager)
      if (canManage) ...[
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
        SizedBox(width: 8 * scale),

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
        SizedBox(width: 8 * scale),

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
    ],
  );
}
