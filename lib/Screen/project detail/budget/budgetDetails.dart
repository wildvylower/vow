import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';

class Budgets extends StatefulWidget {
  const Budgets({super.key});

  @override 
  State<Budgets> createState() => BudgetsState();
}

class BudgetsState extends State<Budgets>{

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Hitung scale factor berdasarkan lebar available
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  // Full size untuk mobile
                  : (availableWidth / 1200).clamp(0.75, 1.0);
              return Container(
                height: 900 * scaleFactor,
                child: 
                  Expanded(
                    child: BudgetTable(scaleFactor, isMobile),
                  )
                
              );
            }
            )
    );
  }

   Widget BudgetTable(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    
    final columnModel = getColumnList(effectiveScale);
    final rowData = getBudgetTableData(
      context: context,
      effectiveScale: effectiveScale,
      onEdit: (item) {
        //showDialog(
          // context: context,
           //   barrierDismissible: true,
            //  builder: (context) {
            //    return popupEditBudget(scale, isMobile);
             // }
       // );
      },
      onDuplicate: (item) {
        // Handle duplicate action
        print('Duplicate: ${item['Budget']}');
      },
      onDelete: (item) {
        // Handle delete action
        print('Delete: ${item['Budget']}');
      },
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      clipBehavior: Clip.hardEdge,
      child: FlutterDataTable(
        columnModel: columnModel,
        headerHeight: 50,
        tableDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
        ),
        rowsData: rowData,
        colors: RowColor(
          color1: Colors.white,
          color2: Colors.white
        ),
      ),
    );
  }

}