import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';

class Budgets extends StatefulWidget {
  const Budgets({super.key});

  @override 
  State<Budgets> createState() => BudgetsState();
}

enum category{venue, catering, decoration, others}
enum paymentStatus{DP, paid, pending}

  


class BudgetsState extends State<Budgets>{
  category selectedCategory = category.others;
  paymentStatus selectedPaymentStatus = paymentStatus.DP;

  late TextEditingController itemName;
  late TextEditingController estimatedCost;
  late TextEditingController actualCost;
  late TextEditingController emailController;

  @override
  void initState() {
  super.initState();
  itemName = TextEditingController();
  estimatedCost = TextEditingController();
  actualCost = TextEditingController();
  emailController = TextEditingController();
  }

  @override
  void dispose() {
    itemName.dispose();
    estimatedCost.dispose();
    actualCost.dispose();
    emailController.dispose();
    super.dispose();
  }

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
        showDialog(
          context: context,
             barrierDismissible: true,
             builder: (context) {
                return editBudget(scale, isMobile);
             }
       );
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

  Widget editBudget(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    
    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Dialog(
          insetPadding: isMobile 
              ? EdgeInsets.zero 
              : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: isMobile 
                  ? BorderRadius.zero 
                  : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Add New Budget',
                      style: TextStyle(
                        fontSize: 16 * effectiveScale,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 30),
                  
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ITEM NAME',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: itemName,
                            decoration: InputDecoration(
                              hintText: 'Enter item name',
                              hintStyle: TextStyle(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Color(0xffEFE8F3),
                            ),
                          ),
                          SizedBox(height: 20),
                          
                          Text(
                            'ESTIMATED COST',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: estimatedCost,
                            decoration: InputDecoration(
                              hintText: 'Enter Estimated Cost',
                              hintStyle: TextStyle(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Color(0xffEFE8F3),
                            ),
                          ),
                              
                          SizedBox(height: 20),
                              
                          Text(
                            'ACTUAL COST',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                              controller: actualCost,
                              decoration: InputDecoration(
                                hintText: 'Enter Actual Cost',
                                hintStyle: TextStyle(
                                  fontSize: 14 * effectiveScale,
                                  color: Color(0xffCBC5CF),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: Color(0xffEFE8F3),
                              ),
                            ),

                            SizedBox(height: 20),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // CATEGORY DROPDOWN
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'CATEGORY',
                                        style: TextStyle(
                                          fontSize: 14 * effectiveScale,
                                          color: Colors.black,
                                        ),
                                      ),
                                      SizedBox(height: 5),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Color(0xffEFE8F3),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: PopupMenuButton<category>(
                                          color: Colors.white,
                                          offset: Offset(0, 40),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          itemBuilder: (context) => [
                                            categoryMenu('Catering', category.catering, setDialogState),
                                            categoryMenu('Decoration', category.decoration, setDialogState),
                                            categoryMenu('Venue', category.venue, setDialogState),
                                            categoryMenu('Others', category.others, setDialogState),
                                          ],
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 14,
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  getCategoryText(selectedCategory),
                                                  style: TextStyle(
                                                    fontSize: 14 * effectiveScale,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.arrow_drop_down,
                                                  color: Color(0xffCBC5CF),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 20),
                                
                                // STATUS DROPDOWN
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PAYMENT STATUS',
                                        style: TextStyle(
                                          fontSize: 14 * effectiveScale,
                                          color: Colors.black,
                                        ),
                                      ),
                                      SizedBox(height: 5),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Color(0xffEFE8F3),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: PopupMenuButton<paymentStatus>(
                                          color: Colors.white,
                                          offset: Offset(0, 40),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          itemBuilder: (context) => [
                                            statusMenuItem('To Do', paymentStatus.DP, setDialogState),
                                            statusMenuItem('In Progress', paymentStatus.paid, setDialogState),
                                            statusMenuItem('Completed', paymentStatus.pending, setDialogState),
                                          ],
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 14,
                                            ),
                                            child: Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  getStatusText(selectedPaymentStatus),
                                                  style: TextStyle(
                                                    fontSize: 14 * effectiveScale,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.arrow_drop_down,
                                                  color: Color(0xffCBC5CF),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 30),

                            // BUTTONS
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Color(0xffD5D4DF),
                                    padding: isMobile
                                        ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
                                        : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                                  child: Text(
                                    'CANCEL',
                                    style: TextStyle(
                                      fontSize: 12 * effectiveScale,
                                      color: Color(0xff5E5757),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: () {
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Color(0xffE673B2),
                                    padding: isMobile
                                        ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
                                        : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                                  child: Text(
                                    'SAVE',
                                    style: TextStyle(
                                      fontSize: 12 * effectiveScale,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<category> categoryMenu(
    String title, 
    category option, 
    StateSetter setDialogState
  ) {
    return PopupMenuItem<category>(
      value: option,
      child: Text(
        title,
        style: TextStyle(
          color: Colors.black,
          fontSize: 14,
        ),
      ),
      onTap: () {
        setDialogState(() {
          selectedCategory = option;
        });
      },
    );
  }

  PopupMenuItem<paymentStatus> statusMenuItem(
    String title, 
    paymentStatus option, 
    StateSetter setDialogState
  ) {
    return PopupMenuItem<paymentStatus>(
      value: option,
      child: Text(
        title,
        style: TextStyle(
          color: Colors.black,
          fontSize: 14,
        ),
      ),
      onTap: () {
        setDialogState(() {
          selectedPaymentStatus = option;
        });
      },
    );
  }

    String getCategoryText(category option) {
    switch (option) {
      case category.catering:
        return 'Catering';
      case category.decoration:
        return 'Decoration';
      case category.venue:
        return 'Venue';
      case category.others:
        return 'Others';
      
    }
  }

  String getStatusText(paymentStatus option) {
    switch (option) {
      case paymentStatus.DP:
        return 'DP';
      case paymentStatus.paid:
        return 'Paid';
      case paymentStatus.pending:
        return 'Pending';
    }
  }


}