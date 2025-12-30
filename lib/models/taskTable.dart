import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

// --- DEFINISI KOLOM ---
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

// --- LOGIKA GENERATE BARIS (ROWS) ---
List<RowWidgetModel> getTaskRows(List<Map<String, dynamic>> tasks) {
  return tasks.map((task) {
    // --- LOGIC DISPLAY TEXT & STATUS ---
    String rawStatus = (task['status'] ?? '-').toString();
    String displayStatus;

    // Cek Overdue Logic
    if (rawStatus.toLowerCase() == 'todo' && task['due_date'] != null) {
      final due = DateTime.parse(task['due_date']);
      // Jika deadline < hari ini (kemarin)
      if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        displayStatus = 'OVERDUE';
        rawStatus = 'overdue'; // Override agar warna berubah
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

    // Ambil column definitions untuk referensi ID (sesuai urutan di getTaskColumnModel)
    // Kita bisa membuat instance baru atau manual karena orderNumber sudah fix.
    // Namun, cara paling aman merujuk index column header model-nya.
    // Disini saya hardcode indexnya sesuai urutan getTaskColumnModel() diatas.

    final columns = getTaskColumnModel().columnsList;

    return RowWidgetModel(
      rowFieldList: [
        // 1. Project Name
        RowFieldWidgetModel(
          columnHeaderModel: columns[0], // Project
          value: task['project_name'] ?? '-',
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),

        // 2. Task Name
        RowFieldWidgetModel(
          columnHeaderModel: columns[1], // Task
          value: task['title'] ?? 'Untitled',
          style: GoogleFonts.montserrat(color: Colors.black, fontSize: 12),
        ),

        // 3. Deadline
        RowFieldWidgetModel(
          columnHeaderModel: columns[2], // Deadline
          value: dueDateStr,
          style: GoogleFonts.montserrat(color: Colors.black, fontSize: 12),
        ),

        // 4. Status
        RowFieldWidgetModel(
          columnHeaderModel: columns[3], // Status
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

// --- LOGIC WARNA STATUS (Helper Private) ---
Color _getStatusColor(String status, String? dueDateStr) {
  // Normalisasi string status
  String st =
      status.toLowerCase().replaceAll('-', ' ').replaceAll('_', ' ').trim();

  // 1. Cek Status Eksplisit
  if (st == 'completed' || st == 'done') return const Color(0xffE673B2);
  if (st == 'cancelled') return Colors.grey;
  if (st == 'in progress' || st == 'on going' || st == 'on progress') {
    return const Color(0xffAF9FC1);
  }

  // Jika status sudah di-override jadi 'overdue' atau logic tanggal
  if (st == 'overdue') return const Color(0xffDB6978);

  // 2. Cek Overdue Berdasarkan Tanggal (Jika status belum Done)
  if (dueDateStr != null) {
    final due = DateTime.parse(dueDateStr);
    // Jika deadline sudah lewat kemarin
    if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
      return const Color(0xffDB6978); // Merah untuk Overdue
    }
  }

  // 3. Default (TO DO) -> Warna GREY
  if (st == 'to do' || st == 'todo') return const Color(0xffDDC1C1);

  return Colors.black;
}
