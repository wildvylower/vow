import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart'; 
import 'package:vow_web/Screen/project detail/vendor/vendor.dart';
import 'package:vow_web/Screen/project detail/vendor/documents.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class Vendornavigator extends StatefulWidget {
  
  const Vendornavigator({super.key});

  @override
  State<Vendornavigator> createState() => VendorState();
}



enum VendorStatus {DP, paid, pending}
enum filterVendor{noFilter, venue, catering, decoration, others}
enum category{venue, catering, decoration, others}

class VendorState extends State<Vendornavigator> {

  category selectedPriority = category.catering;
  VendorStatus selectedVendorStatus = VendorStatus.DP;

  //nanti ini di edit statusnya sesuai database.
  filterVendor selectedCategory = filterVendor.noFilter; 
  int Vendor_index = 0;

  final List<Widget> VendorDetails = [
    Vendor(),
    documents(),
  ];
  // List screen project detail
  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Project Documents', 'index': 0},
    {'title': 'Selected Vendors', 'index': 1},
  ];

  late TextEditingController itemName;
  late TextEditingController estimatedCost;
  late TextEditingController actualCost;
  late TextEditingController recepient;
  late TextEditingController invoiceNumber;
  late TextEditingController amount;
  late TextEditingController subtotal;
  late TextEditingController tax;
  late TextEditingController itemDescription;


  @override
  void initState() {
  super.initState();
  itemName = TextEditingController();
  estimatedCost = TextEditingController();
  actualCost = TextEditingController();
  recepient = TextEditingController();
  invoiceNumber = TextEditingController();
  amount = TextEditingController();
  subtotal = TextEditingController();
  tax = TextEditingController();
  itemDescription = TextEditingController();
  }

  @override
  void dispose() {
    itemName.dispose();
    estimatedCost.dispose();
    actualCost.dispose();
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

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  // Full size untuk mobile
                  : (availableWidth / 1200).clamp(0.75, 1.0);

              return SingleChildScrollView(
                child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Navbar (Horizontal) dan Divider
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildNavbarRow(scaleFactor, isMobile),
                      
                      Divider(
                        thickness: 3,
                        height: 0,
                        color: Color(0xffF799BB),
                      ),
                    ],
                  ),

                  
                
                SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      filterButton(scaleFactor, isMobile),
                      
                      if(!isMobile) ...[
                        SizedBox(width: 10,),
                        Expanded(
                          child: 
                          searchBar(
                            decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(color: Color(0xffBCBCCB), width: 1),
                          ),
                          scaleFactor: scaleFactor,
                          width: 500 * scaleFactor,
                          )
                          )
                      ],
                      SizedBox(width: 10,),

                      addButton(scaleFactor, isMobile, Vendor_index)

                  ],),

                  
                
                SizedBox(height: 20,),
                // Content area (tambahkan konten sesuai index)
                VendorDetails[Vendor_index]
                    
                
                
                ],
              )
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: _navItems.map((item) {
        bool isActive = Vendor_index == item['index'];
        return GestureDetector(
          onTap: () {
            setState(() {
              Vendor_index = item['index'];
            });
          },
          child: Container(
            width: 150* scaleFactor,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 20 * scaleFactor,
              vertical: 8 * scaleFactor,
            ),
            decoration: BoxDecoration(
              color: isActive ? Color(0xffF799BB) : Colors.transparent,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
            child: Text(
              item['title'],
              style: TextStyle(
                fontSize: isMobile ? 12 : 14 * scaleFactor,
                fontWeight: FontWeight.w500,
                color: isActive ? Colors.white : Colors.black,
                
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      }).toList(),
    );
  }

  String getFilterText(filterVendor option) {
      switch (option) {
        case filterVendor.noFilter:
          return 'Filter : No Filter';
        case filterVendor.catering:
          return 'Filter : Catering';
        case filterVendor.decoration:
          return 'Filter : Decoration';
        case filterVendor.venue:
          return 'Filter : Venue';
        case filterVendor.others:
          return 'Filter : Others';
      }
    }

  Widget filterButton(double scale, bool isMobile) {
      return FilterDropdown<filterVendor>(
        selectedValue: selectedCategory,
        scale: scale,
        isMobile: isMobile,
        getDisplayText: getFilterText,
        options: const [
          FilterOption(label: 'No Filter', value: filterVendor.noFilter),
          FilterOption(label: 'Catering', value: filterVendor.catering),
          FilterOption(label: 'Venue', value: filterVendor.venue),
          FilterOption(label: 'Decoration', value: filterVendor.decoration),
          FilterOption(label: 'Others', value: filterVendor.others),

        ],
        onChanged: (value) {
          setState(() {
            selectedCategory = value;
          });
        },
      );
    }

    Widget addButton(double scale, bool isMobile, int Vendor_index) {
      final effectiveScale = isMobile ? 1.0 : scale;
      final isDetailsPage = Vendor_index == 1;

      return CustomButton(
        label: 'Add New',
        icon: FontAwesomeIcons.plus,
        onPressed: () {
          if(isDetailsPage){
            showDialog(
              context: context,
              barrierDismissible: true,
              builder: (context) => addVendor(scale, isMobile),
            );
          }
          else{
            showDialog(
              context: context,
              barrierDismissible: true,
              builder: (context) => addInvoice(scale, isMobile),
            );
          }
        },
        scale: effectiveScale,
        isMobile: isMobile,
      );
  }

  Widget addVendor(double scale, bool isMobile){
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
                  Row(
                    children: [
                      searchBar(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Color(0xffBCBCCB), width: 1),
                        ),
                        scaleFactor: effectiveScale,
                        width: double.infinity,
                      ),

                      SizedBox(width: 10,),

                      filterButton(effectiveScale, isMobile)
                    ],
                  ),

                  SizedBox(height: 10,),

                  Text('Recents',
                    style: TextStyle(
                      fontSize: 14 * effectiveScale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 10,),
                  

                ],
            ),
          ),
        ),
                
              );
      }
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

  String getStatusText(VendorStatus option) {
    switch (option) {
      case VendorStatus.DP:
        return 'DP';
      case VendorStatus.paid:
        return 'Paid';
      case VendorStatus.pending:
        return 'Pending';
    }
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
          selectedPriority = option;
        });
      },
    );
  }

  PopupMenuItem<VendorStatus> statusMenuItem(
    String title, 
    VendorStatus option, 
    StateSetter setDialogState
  ) {
    return PopupMenuItem<VendorStatus>(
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
          selectedVendorStatus = option;
        });
      },
    );
  }

  Widget VendorSummary(double scale, bool isMobile){
  final effectiveScale = isMobile ? 1.0 : scale;
   /**untuk formating rupiah nnt kl udh disambungin database
    * String formatCurrency(double value) {
    final NumberFormat formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(value);
  }**/
  return Container(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Text('Vendor Summary',
          style: TextStyle(
                fontSize: 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 20,),
        Center(
          
          child: Column(children: [
          Text('Rp 80.000.000 / Rp 100.000.000 used',
          style: TextStyle(
                fontSize:  20 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          LinearProgressBar(
                maxSteps: 10,
                currentStep: 7,
                progressType: LinearProgressBar.progressTypeLinear,
                progressColor: Color(0xff917492),
                backgroundColor: Color(0xffEDEDED),
                minHeight: 15 * effectiveScale,
                borderRadius: BorderRadius.circular(10),
              ),
            

          ],),
          
        )
        ,
        SizedBox(height: 60,),
        
        Row(
          children: [
          Expanded(
            child: Container(
              padding: EdgeInsets.all(10),
              height: 100 * effectiveScale,
              decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Color(0xffA0A0A0), width: 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text('99',
                style: TextStyle(
                  fontSize:  20 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                ),
                SizedBox(height: 20,),
                Text('Total estimasi',
                style: TextStyle(
                  fontSize:  10 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                )
              ],),
              )
          ),
          SizedBox(width: 10,),
          Expanded(
            child: Container(
              padding: EdgeInsets.all(10),
              height: 100 * effectiveScale,
              decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Color(0xffA0A0A0), width: 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text('99',
                style: TextStyle(
                  fontSize:  20 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                ),
                SizedBox(height: 20,),
                Text('Total pengeluaran',
                style: TextStyle(
                  fontSize:  10 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                )
              ],),
              )
          ),
          SizedBox(width: 10,),
          Expanded(
            child: Container(
              padding: EdgeInsets.all(10),
              height: 100 * effectiveScale,
              decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Color(0xffA0A0A0), width: 1),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text('99',
                style: TextStyle(
                  fontSize:  20 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                ),
                SizedBox(height: 20,),
                Text('Sisa anggaran',
                style: TextStyle(
                  fontSize:  10 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
                
                )
              ],),
              )
          )
        ],)
        ]
      )

  );
}

Widget addInvoice(double scale, bool isMobile){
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
                                    child: PopupMenuButton<VendorStatus>(
                                      color: Colors.white,
                                      offset: Offset(0, 40),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      itemBuilder: (context) => [
                                        statusMenuItem('DP', VendorStatus.DP, setDialogState),
                                        statusMenuItem('Paid', VendorStatus.paid, setDialogState),
                                        statusMenuItem('Pending', VendorStatus.pending, setDialogState),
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
                                              getStatusText(selectedVendorStatus),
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


}