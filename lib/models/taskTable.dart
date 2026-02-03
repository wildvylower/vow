import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

//generate column
ColumnWidgetModel getTaskColumnModel() {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "project",
      label: "Project",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 40,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "task",
      label: "Task",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 55,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "deadline",
      label: "Deadline",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 25,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "status",
      label: "Status",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 22,
    ),
  ];

//styling column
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

//rows
List<RowWidgetModel> getTaskRows(List<Map<String, dynamic>> tasks) {
  return tasks.map((task) {
    String rawStatus = (task['status'] ?? '-').toString();
    String displayStatus;

    // cek overdue
    if (rawStatus.toLowerCase() == 'todo' && task['due_date'] != null) {
      final due = DateTime.parse(task['due_date']);
      if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        displayStatus = 'OVERDUE';
        rawStatus = 'overdue'; 
      } else {
        displayStatus = 'TO DO';
      }
    } else if (rawStatus.toLowerCase() == 'todo') {
      displayStatus = 'TO DO';
    } else {
      displayStatus =
          rawStatus.replaceAll('-', ' ').replaceAll('_', ' ').toUpperCase();
    }

    final dueDateStr =
        task['due_date'] != null
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(task['due_date']))
            : '-';

    

    final columns = getTaskColumnModel().columnsList;

    return RowWidgetModel(
      rowFieldList: [
        // project name
        RowFieldWidgetModel(
          columnHeaderModel: columns[0],
          value: task['project_name'] ?? '-',
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),

        //task name
        RowFieldWidgetModel(
          columnHeaderModel: columns[1],
          value: task['title'] ?? 'Untitled',
          style: GoogleFonts.montserrat(color: Colors.black, fontSize: 12),
        ),

        //deadline
        RowFieldWidgetModel(
          columnHeaderModel: columns[2], 
          value: dueDateStr,
          style: GoogleFonts.montserrat(color: Colors.black, fontSize: 12),
        ),

        // status
        RowFieldWidgetModel(
          columnHeaderModel: columns[3], 
          value: displayStatus,
          style: GoogleFonts.montserrat(
            color: _getStatusColor(rawStatus, task['due_date']),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }).toList();
}

//warna status
Color _getStatusColor(String status, String? dueDateStr) {
  String st =
      status.toLowerCase().replaceAll('-', ' ').replaceAll('_', ' ').trim();

  
  if (st == 'completed' || st == 'done') return const Color(0xffE673B2);
  if (st == 'cancelled') return Colors.grey;
  if (st == 'in progress' || st == 'on going' || st == 'on progress') {
    return const Color(0xffAF9FC1);
  }

  if (st == 'overdue') return const Color(0xffDB6978);

  // cek overdue
  if (dueDateStr != null) {
    final due = DateTime.parse(dueDateStr);
    if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
      return const Color(0xffDB6978); 
    }
  }

  if (st == 'to do' || st == 'todo') return const Color(0xffDDC1C1);

  return Colors.black;
}
