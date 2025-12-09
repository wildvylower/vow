// import 'package:flutter/material.dart';
// import 'package:flutter_data_table/flutter_data_table.dart';
// import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:intl/intl.dart';
// import 'package:google_fonts/google_fonts.dart';

// // Dropdown options for status
// final List<CustomTableDropDownModel> statusOptions = [
//   CustomTableDropDownModel(label: "On-Going"),
//   CustomTableDropDownModel(label: "Done"),
//   CustomTableDropDownModel(label: "Cancelled"),
// ];

// late ColumnWidgetModel columnWidgetModel;
// final DateFormat dateFormatter = DateFormat('dd MMM yyyy');

// // Function to define table columns
// ColumnWidgetModel getColumnList() {
//   List<ColumnHeaderModel> columnList = [
//     ColumnHeaderModel(
//       id: 1,
//       slug: "project",
//       label: "Project",
//       orderNumber: 1,
//       columnType: RowFieldWidgetType.textWidget,
//       fixedWidth: 30,
//     ),
//     ColumnHeaderModel(
//       id: 2,
//       slug: "task",
//       label: "Task",
//       orderNumber: 2,
//       columnType: RowFieldWidgetType.textWidget,
//       fixedWidth: 30,
//     ),
//     ColumnHeaderModel(
//       id: 3,
//       slug: "assigned",
//       label: "Assigned To",
//       orderNumber: 3,
//       columnType: RowFieldWidgetType.textWidget,
//       fixedWidth: 30,
//     ),
//     ColumnHeaderModel(
//       id: 4,
//       slug: "deadline",
//       label: "Deadline",
//       orderNumber: 4,
//       columnType: RowFieldWidgetType.textWidget,
//       fixedWidth: 30,
//     ),
//     ColumnHeaderModel(
//       id: 5,
//       slug: "priority",
//       label: "Priority",
//       orderNumber: 5,
//       columnType: RowFieldWidgetType.textWidget,
//       fixedWidth: 10,
//     ),
//     ColumnHeaderModel(
//       id: 6,
//       slug: "status",
//       label: "Status",
//       orderNumber: 6,
//       columnType: RowFieldWidgetType.dropdown,
//       fixedWidth: 20,
//     ),
//   ];

//   return ColumnWidgetModel(
//     columnsList: columnList,
//     backgroundColor: Color(0xffF799BB),
//     headerBorder: true,
//     headerBorderColor: Colors.black,
//     style: GoogleFonts.montserrat(
//       color: Colors.white,
//       fontSize: 12,
//       fontWeight: FontWeight.bold,
//     ),
//   );
// }
