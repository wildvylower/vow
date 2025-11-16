//nanti ini diganti sama database ya

import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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


// Function to define table columns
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
      fixedWidth: 20
      )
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
    "task": "Book Vendor",
    "assignedTo": "Sumbul",
    "deadline": DateTime(2025, 11, 15),
    "priority": "High",
    "status": "To Do",
  },
  {
    "task": "Remind Vendor",
    "assignedTo": "Syahrul",
    "deadline": DateTime(2025, 11, 15),
    "priority": "High",
    "status": "In Progress",
  },

  {
    "task": "Book Vendor",
    "assignedTo": "Sumbul",
    "deadline": DateTime(2025, 11, 15),
    "priority": "High",
    "status": "To Do",
  },
 
];

// Fungsi untuk mengonversi dummyList menjadi row model
List<RowWidgetModel> getTaskTableData({
  required BuildContext context,
  required double effectiveScale,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
}) {
  final columnWidgetModel = getColumnList(effectiveScale);

  List<RowWidgetModel> rows = [];

  for (var item in dummyList) {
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
            value: item['assignedTo'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          // Deadline
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: dateFormatter.format(item['deadline']),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          // Priority
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: item['priority'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          // Status
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: statusOptions.firstWhere(
              (opt) => opt.label == item['status'],
              orElse: () => statusOptions[0],
            ),
            dropDownOptionsList: statusOptions,
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            onDropDownValueChange: (newValue, rowField) {
              rowField.value = newValue!;
},
          ),
          // More actions
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5], 
            value: moreButton(
              item, 
              context, 
              effectiveScale,
              onEdit: onEdit,
              onDuplicate: onDuplicate,
              onDelete: onDelete,
            )
          )
        ],
      ),
    );
  }

  return rows;
}

// More button widget with scale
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
          color: Colors.black
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onEdit != null) {
            onEdit(item);
          } else {
            print('Edit task: ${item['task']}');
          }
        },
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.copy, 
          size: 12 * effectiveScale, 
          color: Colors.black
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onDuplicate != null) {
            onDuplicate(item);
          } else {
            print('Duplicate task: ${item['task']}');
          }
        },
      ),
      SizedBox(width: 8 * effectiveScale),
      IconButton(
        icon: FaIcon(
          FontAwesomeIcons.trash, 
          size: 12 * effectiveScale, 
          color: Color(0xffDE6060)
        ),
        padding: EdgeInsets.zero,
        constraints: BoxConstraints(),
        onPressed: () {
          if (onDelete != null) {
            onDelete(item);
          } else {
            print('Delete task: ${item['task']}');
          }
        },
      ),
    ],
  );
}