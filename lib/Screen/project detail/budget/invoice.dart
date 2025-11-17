import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/models/invoiceTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart'; 
import 'package:vow_web/widgets/addButton.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';


class invoices extends StatefulWidget {
  const invoices({super.key});

  @override 
  State<invoices> createState() => invoicesState();
}


enum paymentStatus{DP, paid, pending}

  


class invoicesState extends State<invoices>{
  paymentStatus selectedPaymentStatus = paymentStatus.DP;

  late TextEditingController recepient;
  late TextEditingController invoiceNumber;
  late TextEditingController amount;
  late TextEditingController subtotal;
  late TextEditingController tax;
  late TextEditingController itemDescription;

  @override
  void initState() {
  super.initState();
  recepient = TextEditingController();
  invoiceNumber = TextEditingController();
  amount = TextEditingController();
  subtotal = TextEditingController();
  tax = TextEditingController();
  itemDescription = TextEditingController();
  }

  @override
  void dispose() {
    recepient.dispose();
    invoiceNumber.dispose();
    amount.dispose();
    subtotal.dispose();
    tax.dispose();
    itemDescription.dispose();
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
                    child: invoiceTable(scaleFactor, isMobile),
                  )
                
              );
            }
            )
    );
  }

   Widget invoiceTable(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    
    final columnModel = getColumnList(effectiveScale);
    final rowData = getinvoiceTableData(
      context: context,
      effectiveScale: effectiveScale,
      onEdit: (item) {
        showDialog(
          context: context,
             barrierDismissible: true,
             builder: (context) {
                return editinvoice(scale, isMobile);
             }
       );
      },
      onDuplicate: (item) {
        // Handle duplicate action
        print('Duplicate: ${item['invoice']}');
      },
      onDelete: (item) {
        // Handle delete action
        print('Delete: ${item['invoice']}');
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

  Widget editinvoice(double scale, bool isMobile){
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
                      'Create New Invoice',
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
                            'TO',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: recepient,
                            decoration: InputDecoration(
                              hintText: 'Enter recepient name',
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
                            'DATE ISSUED',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          DateTimeFormField(
                          decoration: InputDecoration(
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
                            suffixIcon:  Icon(
                              Icons.calendar_month_rounded,
                              color: Color(0xffE673B2),
                              size: 20 * effectiveScale,
                            ),
                          ),
                          mode: DateTimeFieldPickerMode.date,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                          initialPickerDateTime: DateTime.now().add(const Duration(days: 30)),
                          dateFormat: DateFormat('dd MMMM yyyy'),
                        ),

                        SizedBox(height: 20),
                          
                        Text(
                          'DUE DATE',
                          style: TextStyle(
                            fontSize: 14 * effectiveScale,
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(height: 5),
                        DateTimeFormField(
                        decoration: InputDecoration(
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
                          suffixIcon:  Icon(
                            Icons.calendar_month_rounded,
                            color: Color(0xffE673B2),
                            size: 20 * effectiveScale,
                          ),
                        ),
                        mode: DateTimeFieldPickerMode.date,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                        initialPickerDateTime: DateTime.now().add(const Duration(days: 30)),
                        dateFormat: DateFormat('dd MMMM yyyy'),
                       ),

                       SizedBox(height: 20),

                       Text(
                            'INVOICE NUMBER',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: invoiceNumber,
                            decoration: InputDecoration(
                              hintText: 'Enter invoice number',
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
                          SizedBox(height: 30),
                          
                        Center(
                          child: Text(
                            'Item Bills',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        SizedBox(height: 20),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ITEM DESCRIPTION',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  TextFormField(
                                  controller: itemDescription,
                                  decoration: InputDecoration(
                                    hintText: 'Enter item description',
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
                                  
                                          
                                ],
                              ),
                            ),
                            SizedBox(width: 20),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'AMOUNT',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  TextFormField(
                                  controller: amount,
                                  decoration: InputDecoration(
                                    hintText: 'Enter amount',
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
                                        statusMenuItem('DP', paymentStatus.DP, setDialogState),
                                        statusMenuItem('Paid', paymentStatus.paid, setDialogState),
                                        statusMenuItem('Pending', paymentStatus.pending, setDialogState),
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
                          SizedBox(
                            width: double.infinity,
                            child:
                          CustomButton(
                            label: 'Add New',
                            icon: FontAwesomeIcons.plus,
                            onPressed: () {
                              
                            },
                            scale: effectiveScale,
                            isMobile: isMobile,
                          ),
                          ),

                          SizedBox(height: 30),

                        Center(
                          child: Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        SizedBox(height: 20),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SUBTOTAL',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  TextFormField(
                                  controller: itemDescription,
                                  decoration: InputDecoration(
                                    hintText: 'Enter subtotal',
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
                                  
                                          
                                ],
                              ),
                            ),
                            SizedBox(width: 20),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TAX %',
                                    style: TextStyle(
                                      fontSize: 14 * effectiveScale,
                                      color: Colors.black,
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  TextFormField(
                                  controller: amount,
                                  decoration: InputDecoration(
                                    hintText: 'Enter tax',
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
                                  
                                          
                                ],
                              ),
                            ),
                           
                          ],
                        ),
                        SizedBox(height: 20),
                         Text(
                          'FINAL TOTAL',
                          style: TextStyle(
                            fontSize: 14 * effectiveScale,
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(height: 5),

                        Container(
                          padding: EdgeInsets.all(14),
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Color(0xffEFE8F3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Rp 0', // nanti masukin function untuk hitung total 
                            style: TextStyle(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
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