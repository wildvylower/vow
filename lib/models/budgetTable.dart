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

// Dropdown options for status
final List<CustomTableDropDownModel> paymentStatus = [
  CustomTableDropDownModel(label: "DP"),
  CustomTableDropDownModel(label: "Paid"),
  CustomTableDropDownModel(label: "Pending"),
];

// Function to define table columns
ColumnWidgetModel getColumnList(double effectiveScale) {
  List<ColumnHeaderModel> columnList = [
    ColumnHeaderModel(
      id: 1,
      slug: "name",
      label: "Item Name",
      orderNumber: 1,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 2,
      slug: "category",
      label: "Category",
      orderNumber: 2,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 3,
      slug: "estimatedCost",
      label: "Estimated Cost",
      orderNumber: 3,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 4,
      slug: "actualCost",
      label: "Actual Cost",
      orderNumber: 4,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 5,
      slug: "difference",
      label: "Difference",
      orderNumber: 5,
      columnType: RowFieldWidgetType.textWidget,
      fixedWidth: 30,
    ),
    ColumnHeaderModel(
      id: 6,
      slug: "paymentStatus",
      label: "Payment Status",
      orderNumber: 6,
      columnType: RowFieldWidgetType.dropdown,
      fixedWidth: 20,
    ),
    ColumnHeaderModel(
      slug: "more", 
      label: '',
      orderNumber: 7,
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
    "item": "Venue",
    "category": "Venue",
    "estimatedCost": 5000000,
    "actualCost": 4500000,
    "paymentStatus": "DP",
  },
  {
    "item": "Catering",
    "category": "Catering",
    "estimatedCost": 10000000,
    "actualCost": 11000000,
    "paymentStatus": "Paid",
  },
  {
    "item": "Decoration",
    "category": "Decoration",
    "estimatedCost": 3000000,
    "actualCost": 2800000,
    "paymentStatus": "Pending",
  },
];

int calculateDifference(int estimatedCost, int actualCost) {
  return estimatedCost - actualCost;
}


  

List<RowWidgetModel> getBudgetTableData({
  required BuildContext context,
  required double effectiveScale,
  Function(Map<String, dynamic>)? onEdit,
  Function(Map<String, dynamic>)? onDuplicate,
  Function(Map<String, dynamic>)? onDelete,
}) {
  final columnWidgetModel = getColumnList(effectiveScale);

  List<RowWidgetModel> rows = [];

  for (var item in dummyList) {
    // Hitung difference
    final estimatedCost = item['estimatedCost'] as int;
    final actualCost = item['actualCost'] as int;
    final difference = calculateDifference(estimatedCost, actualCost);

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
            value: item['item'],
          ),
          // Category
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['category'],
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          // Estimated Cost (dengan format currency)
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: currencyFormatter.format(estimatedCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: currencyFormatter.format(actualCost),
            style: GoogleFonts.montserrat(
              color: Colors.black,
              fontSize: 12 * effectiveScale,
            )
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: difference
          ),
          // Payment Status
           RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: paymentStatus.firstWhere(
              (opt) => opt.label == item['paymentStatus'], 
              orElse: () => paymentStatus[0],
            ),
            dropDownOptionsList: paymentStatus,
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
            columnHeaderModel: columnWidgetModel.columnsList[6], 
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