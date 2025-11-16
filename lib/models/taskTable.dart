import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';


// Dropdown options for status
final List<CustomTableDropDownModel> statusOptions = [
  CustomTableDropDownModel(label: "On-Going"),
  CustomTableDropDownModel(label: "Done"),
  CustomTableDropDownModel(label: "Cancelled"),
];

late ColumnWidgetModel columnWidgetModel;
final DateFormat dateFormatter = DateFormat('dd MMM yyyy');


// Function to define table columns
ColumnWidgetModel getColumnList() {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "project",
      label: "Project",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "task",
      label: "Task",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "assigned",
      label: "Assigned To",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "deadline",
      label: "Deadline",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "priority",
      label: "Priority",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 10,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "status",
      label: "Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: 20,
    ),
  ];

  return ColumnWidgetModel(
    columnsList: columnList,
    backgroundColor: Color(0xffF799BB),
    headerBorder: true,
    headerBorderColor: Colors.black,
    style: GoogleFonts.montserrat(
            color: Colors.white,
            fontSize: 12,
    )
  );
}

// Function to update the status in the database, nanti diganti sesuai database
/**Future<void> updateStatus(String id, String newStatus) async {
  try {
    final response = await Supabase.instance.client
        .from('budgets')
        .update({'status': newStatus})
        .eq('id', id);

    if (response.error != null) {
      throw Exception('Failed to update status: ${response.error!.message}');
    }
  } catch (e) {
    print('Error updating status: $e');
    throw Exception('Failed to update status');
  }
}

// Function to fetch data from the database
Future<List<RowWidgetModel>> fetchData() async {
  final response = await Supabase.instance.client
      .from('budgets')
      .select('id, title, amount, description, status, attachment');

  List<RowWidgetModel> rows = [];

  for (var item in response) {
    rows.add(
      RowWidgetModel(
        rowFieldList: [
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['title'] ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: currencyFormatter.format(item['amount'] ?? 0),
            
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['description'] ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: statusOptions.firstWhere(
              (status) => status.label == (item['status'] ?? 'Unpaid'),
              orElse: () => statusOptions[1], // Default to 'Unpaid'
            ),
            dropDownOptionsList: statusOptions,
            onDropDownValueChange: (newValue, rowFieldModel) async {
              if (newValue != null) {
                try {
                  await updateStatus(item['id'], newValue.label);
                  rowFieldModel.value = newValue; // Update the field value locally
                } catch (e) {
                  print('Error updating status: $e');
                }
              }
            },
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: item['attachment'] ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: const Icon(Icons.more_vert),
          ),
        ],
      ),
    );
   print('Rendered amount: ${currencyFormatter.format(item['amount'] ?? 0)}');
  }
  return rows;
}
**/

List<Map<String, dynamic>> dummyList = [
  {
    "project": "Wedding Website",
    "task": "Finalize UI Design",
    "assigned": "Livy",
    "deadline": DateTime(2025, 11, 15),
    "priority": "High",
    "status": "On-Going"
  },
  {
    "project": "Mobile App",
    "task": "Implement Login Page",
    "assigned": "Nanda",
    "deadline": DateTime(2025, 11, 20),
    "priority": "Medium",
    "status": "Done"
  },
  {
    "project": "Marketing Assets",
    "task": "Design Banner",
    "assigned": "Rafi",
    "deadline": DateTime(2025, 11, 25),
    "priority": "Low",
    "status": "Cancelled"
  },
];

// Fungsi untuk mengonversi dummyList menjadi row model
List<RowWidgetModel> getDummyData() {
  columnWidgetModel = getColumnList();

  List<RowWidgetModel> rows = [];

  for (var item in dummyList) {
    rows.add(
      RowWidgetModel(
        rowFieldList: [
          RowFieldWidgetModel(
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['project'],
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['task'],
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['assigned'],
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: dateFormatter.format(item['deadline']),
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: item['priority'],
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: statusOptions.firstWhere(
              (opt) => opt.label == item['status'],
              orElse: () => statusOptions[0],
            ),
            dropDownOptionsList: statusOptions,
             style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 12,
    )
          ),
        ],
      ),
    );
  }

  return rows;
}
