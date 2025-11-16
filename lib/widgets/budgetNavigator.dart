import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart'; 
import 'package:phone_form_field/phone_form_field.dart';
import 'package:vow_web/Screen/project detail/budget/budgetDetails.dart';
import 'package:vow_web/Screen/project detail/budget/invoice.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class Budgetnavigator extends StatefulWidget {
  
  const Budgetnavigator({super.key});

  @override
  State<Budgetnavigator> createState() => BudgetState();
}



enum budgetStatus {DP, paid, pending}
enum filterBudget{noFilter, DP, paid, pending}
enum category{venue, catering, decoration, others}

class BudgetState extends State<Budgetnavigator> {

  //nanti ini di edit statusnya sesuai database.
  filterBudget selectedStatus = filterBudget.noFilter; 
  int budget_index = 0;

  final List<Widget> budgetDetails = [
    Budgets(),
    invoice(),
  ];
  // List screen project detail
  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Details', 'index': 0},
    {'title': 'Invoice', 'index': 1},
  ];

  late TextEditingController projectNameController;
  late TextEditingController clientNameController1;
  late TextEditingController clientNameController2;
  late TextEditingController emailController;
  late PhoneController phoneController;

  @override
  void initState() {
  super.initState();
  projectNameController = TextEditingController();
  clientNameController1 = TextEditingController();
  clientNameController2 = TextEditingController();
  emailController = TextEditingController();
  phoneController = PhoneController(initialValue: PhoneNumber(isoCode: IsoCode.ID, nsn: ''));
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    // Responsive padding
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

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

              return Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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

                      addButton(scaleFactor, isMobile)

                  ],),

                  //budget summary

                  Text('Budget Summary',
                   style: TextStyle(
                    fontSize: isMobile ? 14 : 14 * scaleFactor,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                   ),
                  ),

                  SizedBox(height: 30,),
                  // Navbar (Horizontal) dan Divider
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _buildNavbarRow(scaleFactor, isMobile),
                      ),
                      Divider(
                        thickness: 3,
                        height: 0,
                        color: Color(0xffF799BB),
                      ),
                    ],
                  ),
                
                
                SizedBox(height: 20),
                
                // Content area (tambahkan konten sesuai index)
                Expanded(
                    child: Center(
                      child: budgetDetails[budget_index]
                    ),
                ),

                SizedBox(height: 20,),
                
                
                ],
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
        bool isActive = budget_index == item['index'];
        return GestureDetector(
          onTap: () {
            setState(() {
              budget_index = item['index'];
            });
          },
          child: Container(
            width: 210* scaleFactor,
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

  String getFilterText(filterBudget option) {
      switch (option) {
        case filterBudget.noFilter:
          return 'Filter : No Filter';
        case filterBudget.DP:
          return 'Filter : DP';
        case filterBudget.paid:
          return 'Filter : Paid';
        case filterBudget.pending:
          return 'Filter : Pending';
      }
    }

  Widget filterButton(double scale, bool isMobile) {
      return FilterDropdown<filterBudget>(
        selectedValue: selectedStatus,
        scale: scale,
        isMobile: isMobile,
        getDisplayText: getFilterText,
        options: const [
          FilterOption(label: 'No Filter', value: filterBudget.noFilter),
          FilterOption(label: 'DP', value: filterBudget.DP),
          FilterOption(label: 'Paid', value: filterBudget.paid),
          FilterOption(label: 'Pending', value: filterBudget.pending),
        ],
        onChanged: (value) {
          setState(() {
            selectedStatus = value;
          });
        },
      );
    }

    Widget addButton(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Task',
      icon: FontAwesomeIcons.plus,
      onPressed: () {

      },
      scale: scale,
      isMobile: isMobile,
    );
  }

  Widget budgetSummary(double scale, bool isMobile){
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
    padding: EdgeInsets.all(14 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Text('Budget Summary',
          style: TextStyle(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 80,),
        Center(
          
          child: Column(children: [
          Text('Rp 80.000.000 / Rp 100.000.000',
          style: TextStyle(
                fontSize: isMobile ? 16 : 20 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          LinearProgressBar(
                maxSteps: 10,
                currentStep: 7,
                progressType: LinearProgressBar.progressTypeLinear,
                progressColor: Color(0xff917492),
                backgroundColor: Color(0xffEDEDED),
                minHeight: 10 * effectiveScale,
                borderRadius: BorderRadius.circular(10),
              ),
            

          ],),
          
        )
        ,
        SizedBox(height: 60,),
        Text('Total Estimasi',
            style: TextStyle(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
            Text('Total Pengeluaran',
            style: TextStyle(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
            Text('Sisa Anggaran',
            style: TextStyle(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
        ]
      )

  );
}

}