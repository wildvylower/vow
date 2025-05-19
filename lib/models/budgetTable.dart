import 'package:flutter/material.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:flutter_data_table/models/custom_table_dropdown_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

late ColumnWidgetModel columnWidgetModel;
  
  ColumnWidgetModel getColumnList(){
    List<ColumnHeaderModel> columnList = [

      ColumnHeaderModel(
          id: 1,
          slug: "title",
          label: "Title",
          orderNumber: 1,
          columnType: RowFieldWidgetType.textWidget,
          fixedWidth: 30
      ),
      ColumnHeaderModel(
          id: 1,
          slug: "budget",
          label: "Budget",
          orderNumber: 2,
          columnType: RowFieldWidgetType.currency,
          fixedWidth: 20
      ),
      ColumnHeaderModel(
          id: 1,
          slug: "description",
          label: "Description",
          orderNumber: 3,
          columnType: RowFieldWidgetType.textWidget,
          fixedWidth: 40
      ),
      ColumnHeaderModel(
          id: 1,
          slug: "status",
          label: "Status",
          orderNumber: 4,
          columnType: RowFieldWidgetType.textWidget,
          fixedWidth: 10
      ),
      ColumnHeaderModel(
          id: 1,
          slug: "attachment",
          label: "Attachment",
          orderNumber: 5,
          columnType: RowFieldWidgetType.customWidget,
          fixedWidth: 10
      ),
      ColumnHeaderModel(
          id: 1,
          slug: "action",
          label: "Action",
          orderNumber: 6,
          columnType: RowFieldWidgetType.customWidget,
          fixedWidth: 10
          
      )
    ];
    return ColumnWidgetModel(
        columnsList: columnList,
        backgroundColor: Color(0xffFF95B5),
        headerBorder: false
      
    );
    
  }
  Future <List<RowWidgetModel>> fetchData() async{
    final data = await Supabase.instance.client
      .from('budgets')
      .select('name, amount, description, status, attachment_url');

    List<RowWidgetModel> rows = [];

    for(var item in data){
      rows.add(
        RowWidgetModel(
        rowFieldList: [
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[0],
            value: item['title'] ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[1],
            value: item['budget']?.toString() ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[2],
            value: item['description'] ?? '',
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[3],
            value: item['status'] ?? '',
            onEditTextValueChange: (v, r) {
              // optionally do something
            },
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[4],
            value: null,
            dropDownOptionsList: [
              CustomTableDropDownModel(label: "Active"),
              CustomTableDropDownModel(label: "Inactive"),
            ],
          ),
          RowFieldWidgetModel(
            columnHeaderModel: columnWidgetModel.columnsList[5],
            value: const Icon(Icons.more_vert),
          ),
        ],
      ),
      );
    }
    return rows;
  }
