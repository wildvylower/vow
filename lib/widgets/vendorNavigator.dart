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

class VendorState extends State<Vendornavigator> {

  category selectedPriority = category.catering;
  VendorStatus selectedVendorStatus = VendorStatus.DP;

  //nanti ini di edit statusnya sesuai database.
  filterVendor selectedCategory = filterVendor.noFilter; 
  int Vendor_index = 0;

  final List<Widget> VendorDetails = [
    
    DocumentsPage(),
    VendorPage(),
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
              builder: (context) => addVendor(scaleFactor: scale, isMobile: isMobile),
            );
          }
          else{
           
          }
        },
        scale: effectiveScale,
        isMobile: isMobile,
      );
  }

  
  



}

class addVendor extends StatefulWidget{
  final double scaleFactor; 
  final bool isMobile;
  const addVendor({super.key, required this.isMobile, required this.scaleFactor});

  @override
  State<addVendor> createState() => _addVendorState();
}

class _addVendorState extends State<addVendor>{
  filterVendor selectedCategory = filterVendor.noFilter; 
  @override
  Widget build(BuildContext context){
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;
    return Dialog(
          insetPadding: widget.isMobile 
              ? EdgeInsets.zero 
              : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: widget.isMobile ? double.infinity : 600 * widget.scaleFactor,
            height: widget.isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: widget.isMobile 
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

                      filterButton(effectiveScale, widget.isMobile)
                    ],
                  ),

                  SizedBox(height: 10,),
                  Expanded(
                    child: SingleChildScrollView(
                      child : Column(children: [
                        Text('Recents',
                    style: TextStyle(
                      fontSize: 14 * effectiveScale,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 10,),
                  
                  Row(
                    children: [
                      Expanded(
                        child: 
                        Text('vendor name',
                          style: TextStyle(
                            fontSize: 16 * effectiveScale,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 10,),

                      Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6 * effectiveScale,
                        vertical: 3 * effectiveScale,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xffE673B2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'category',
                        style:TextStyle(
                          color: Colors.white,
                          fontSize: 14 * effectiveScale,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    SizedBox(width: 20),
                    addVendorButton(effectiveScale, widget.isMobile)
                  ],),
                      ],)
                    )
                  )
                  
                ],
            ),
          ),
        ),
                
              );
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

    Widget addVendorButton(double scale, bool isMobile) {
      final effectiveScale = isMobile ? 1.0 : scale;

      return CustomButton(
        label: 'Add',
        icon: FontAwesomeIcons.plus,
        onPressed: () {
          // Aksi ketika tombol ditekan
        },
        scale: effectiveScale,
        isMobile: isMobile,
      );
    }
  
}



