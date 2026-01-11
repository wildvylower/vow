import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:responsive_framework/responsive_framework.dart';

late ColumnWidgetModel columnWidgetModel;
final DateFormat dateFormatter = DateFormat('dd MMM yyyy');

// REVISI: Tambahkan parameter optional userRole
ColumnWidgetModel getColumnList(
  BuildContext context,
  double effectiveScale, {
  String userRole = '',
}) {
  final isMobile = ResponsiveBreakpoints.of(context).isMobile;
  final bool isClient = userRole.toLowerCase() == 'client';

  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "task",
      label: "Task",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: isMobile ? 40 : 30,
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
  ];

  // LOGIC: Hanya tambahkan kolom Actions jika BUKAN Client
  if (!isClient) {
    columnList.add(
      ColumnHeaderModel(
        slug: "more",
        label: 'Actions',
        orderNumber: 7,
        columnType: RowFieldWidgetType.customWidget,
        // REVISI: Kembalikan ke 22 (tadi 30, awalnya 20).
        fixedWidth: isMobile ? 20 : 22,
      ),
    );
  }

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
  final bool isClient = userRole.toLowerCase() == 'client';

  // Pass userRole ke getColumnList agar sinkron
  final columnWidgetModel = getColumnList(
    context,
    effectiveScale,
    userRole: userRole,
  );
  List<RowWidgetModel> rows = [];

  for (var item in taskData) {
    String deadlineStr = '-';
    if (item['deadline'] != null) {
      deadlineStr = item['deadline'];
    }

    String rawStatus = item['status'] ?? '-';
    String displayStatus;

    if (rawStatus.toLowerCase() == 'to do' && item['deadline_raw'] != null) {
      final due = DateTime.parse(item['deadline_raw']);
      if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        displayStatus = 'OVERDUE';
        rawStatus = 'overdue';
      } else {
        displayStatus = 'TO DO';
      }
    } else {
      displayStatus =
          rawStatus
              .toString()
              .replaceAll('-', ' ')
              .replaceAll('_', ' ')
              .toUpperCase();
    }

    // Mengambil referensi kolom berdasarkan slug agar aman
    final columns = columnWidgetModel.columnsList;

    // Helper untuk ambil column model by slug
    ColumnHeaderModel getCol(String slug) =>
        columns.firstWhere((c) => c.slug == slug);

    List<RowFieldWidgetModel> fields = [
      RowFieldWidgetModel(
        style: GoogleFonts.montserrat(
          color: Colors.black,
          fontSize: 12 * effectiveScale,
          fontWeight: FontWeight.w600,
        ),
        columnHeaderModel: getCol('task'),
        value: item['task'],
      ),
      RowFieldWidgetModel(
        columnHeaderModel: getCol('description'),
        value: item['description'] ?? '-',
        style: GoogleFonts.montserrat(
          color: Colors.black,
          fontSize: 12 * effectiveScale,
        ),
      ),
      RowFieldWidgetModel(
        columnHeaderModel: getCol('completedBy'),
        value: item['completed_by'] ?? '-',
        style: GoogleFonts.montserrat(
          color: Colors.black,
          fontSize: 12 * effectiveScale,
        ),
      ),
      RowFieldWidgetModel(
        columnHeaderModel: getCol('deadline'),
        value: deadlineStr,
        style: GoogleFonts.montserrat(
          color: Colors.black,
          fontSize: 12 * effectiveScale,
        ),
      ),
    ];

    if (!isMobile) {
      fields.add(
        RowFieldWidgetModel(
          columnHeaderModel: getCol('priority'),
          value: item['priority'] ?? 'High',
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12 * effectiveScale,
          ),
        ),
      );
    }

    fields.add(
      RowFieldWidgetModel(
        columnHeaderModel: getCol('status'),
        value: displayStatus,
        style: GoogleFonts.montserrat(
          color: _getStatusColor(rawStatus),
          fontSize: 12 * effectiveScale,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    // LOGIC: Hanya tambahkan row field Actions jika BUKAN Client
    if (!isClient) {
      fields.add(
        RowFieldWidgetModel(
          columnHeaderModel: getCol(
            'more',
          ), // Pastikan slug sesuai dengan di getColumnList
          value: _buildActionButtons(
            context,
            item,
            effectiveScale,
            userRole,
            isMobile,
            onEdit,
            onDuplicate,
            onDelete,
            onComplete,
          ),
        ),
      );
    }

    rows.add(RowWidgetModel(rowFieldList: fields));
  }
  return rows;
}

Color _getStatusColor(String status) {
  String st =
      status.toLowerCase().replaceAll('-', ' ').replaceAll('_', ' ').trim();

  if (st == 'completed' || st == 'done') return const Color(0xffE673B2);
  if (st == 'cancelled') return Colors.grey;
  if (st == 'in progress' || st == 'on going') return const Color(0xffAF9FC1);
  if (st == 'to do') return const Color(0xffDDC1C1);
  if (st == 'overdue') return const Color(0xffDB6978);

  return Colors.black;
}

Widget _buildActionButtons(
  BuildContext context,
  Map<String, dynamic> item,
  double scale,
  String userRole,
  bool isMobile,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
  Function(Map<String, dynamic>)? onComplete,
) {
  // Double check, meskipun sudah dihandle di kolom
  bool isClient = userRole.toLowerCase() == 'client';
  if (isClient) return const SizedBox();

  bool isManager = userRole == 'MANAJEMEN_WO';
  bool isInternalTeam = userRole == 'TIM_INTERNAL_WO';

  bool canExecute = isManager || isInternalTeam;
  bool canManage = isManager;

  String status = (item['status'] ?? '').toString().toLowerCase();
  bool isCompleted = status == 'completed' || status == 'done';

  // --- MOBILE: POPUP MENU ---
  if (isMobile) {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      icon: FaIcon(
        FontAwesomeIcons.ellipsisVertical,
        size: 16 * scale,
        color: Colors.grey,
      ),
      onSelected: (value) {
        if (value == 'complete') onComplete?.call(item);
        if (value == 'edit') onEdit?.call(item);
        if (value == 'duplicate') onDuplicate?.call(item);
        if (value == 'delete') onDelete?.call(item);
      },
      itemBuilder: (context) {
        List<PopupMenuEntry<String>> menuItems = [];

        if (canExecute && !isCompleted) {
          String label =
              (status == 'to do' || status == 'overdue' || status == '')
                  ? "Start Task"
                  : "Mark Complete";
          menuItems.add(
            PopupMenuItem(
              value: 'complete',
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: const Color(0xffE673B2),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Text(label, style: GoogleFonts.montserrat(fontSize: 12)),
                ],
              ),
            ),
          );
        }

        if (canManage) {
          menuItems.add(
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
          );
          menuItems.add(
            PopupMenuItem(
              value: 'duplicate',
              child: Row(
                children: [
                  Icon(Icons.copy, color: Colors.black, size: 20),
                  SizedBox(width: 10),
                  Text(
                    "Duplicate",
                    style: GoogleFonts.montserrat(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
          menuItems.add(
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
          );
        }
        return menuItems;
      },
    );
  }

  // --- DESKTOP: ROW ICON ---
  return Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (canExecute && !isCompleted) ...[
        IconButton(
          icon: FaIcon(
            FontAwesomeIcons.check,
            size: 14 * scale,
            color: const Color(0xffE673B2),
          ),
          padding: EdgeInsets.zero,
          tooltip:
              (status == 'to do' || status == '')
                  ? "Start Task"
                  : "Complete Task",
          constraints: const BoxConstraints(),
          onPressed: () => onComplete?.call(item),
        ),
        SizedBox(width: 4 * scale),
      ],

      if (canManage) ...[
        IconButton(
          icon: Icon(
            Icons.edit,
            size: 12 * scale,
            color: Colors.black,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onEdit?.call(item),
          tooltip: 'Edit Task',
        ),
        SizedBox(width: 4 * scale),

        IconButton(
          icon: Icon(
            Icons.copy,
            size: 12 * scale,
            color: Colors.black,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onDuplicate?.call(item),
          tooltip: 'Duplicate Task',
        ),
        SizedBox(width: 4 * scale),

        IconButton(
          icon: Icon(
            Icons.delete,
            size: 12 * scale,
            color: const Color(0xffDE6060),
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: () => onDelete?.call(item),
          tooltip: 'Delete Task',
        ),
      ],
    ],
  );
}
