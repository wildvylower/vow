//nanti ini diganti sama database ya

import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// Currency formatter for Rupiah
final currencyFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);


// Function to define table columns
ColumnWidgetModel getColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "invoiceNumber",
      label: "Invoice Number",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "recipient",
      label: "Recipient",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "issued",
      label: "Date Issued",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "dueDate",
      label: "Due Date",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "total",
      label: "total Bill",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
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

List<Map<String, dynamic>> dummyList = [
  {
    "invoiceNumber": "INV-001",
    "recipient": "John Doe",
    "issued": "2023-01-15",
    "dueDate": "2023-02-15",
    "total": "5000000",
  },

  {
    "invoiceNumber": "INV-001",
    "recipient": "John Doe",
    "issued": "2023-01-15",
    "dueDate": "2023-02-15",
    "total": "5000000",
  },

  
 
];




  

List<RowWidgetModel> getinvoiceTableData({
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
          // Item Name
          RowFieldWidgetModel(
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            ),
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['invoiceNumber'],
          ),
          // Category
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['recipient'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
           RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['issued'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
           RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: item['dueDate'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: currencyFormatter.format(int.parse(item['total'])),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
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

// More button 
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
            print('Edit item: ${item['item']}');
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
            print('Duplicate item: ${item['item']}');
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
            print('Delete item: ${item['item']}');
          }
        },
      ),
    ],
  );
}