import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:vow_web/models/taskTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/addButton.dart';

class Vendors extends StatefulWidget {
  const Vendors({super.key});

@override
  State<Vendors> createState() => VendorState();
}
enum filterOptions { all, ongoing, done, cancelled }

class VendorState extends State<Vendors> {
  filterOptions selectedSort = filterOptions.all;

  @override
  Widget build(BuildContext context) {

    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    // Responsive padding
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);


     return Scaffold(
      backgroundColor: Colors.white,
      body:  SafeArea(
        child : 
        SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Hitung scale factor berdasarkan lebar available
              final availableWidth = constraints.maxWidth;
              final scaleFactor = isMobile 
                  ? 1.0  // Full size untuk mobile
                  : (availableWidth / 1200).clamp(0.75, 1.0);
              
              return Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),
                  
                  // Title
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Text(
                      "Active Project's Task",
                      style:TextStyle(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),
                  //filter dan search button
                  Padding(
                    padding : EdgeInsets.symmetric(horizontal : horizontalPadding),
                    child :
                      Row(children: [
                    filterButton(scaleFactor, isMobile),
                    SizedBox(width: 20,),
                    Expanded(child: 
                    searchBar(
                      decoration:  BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: Color(0xffBCBCCB), width: 1),
                        
                      ),
                      scaleFactor: scaleFactor,
                      width: 500 * scaleFactor,

                    )),
                    //button add
                    SizedBox(width: 20,),
                    addButton(scaleFactor, isMobile)
                    
                  ],)
                    ),
                    SizedBox(height: 20,),

                    //table konten
                    Expanded(child:  Padding(padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: 
                    taskTable(),
                    ))
                   
                     
                  
                 

                ]
              );
            }
          )
        )
      )

    );
      
        
  }

 String getFilterText(filterOptions option) {
  switch (option) {
    case filterOptions.all:
      return 'Filter : All Projects';
    case filterOptions.ongoing:
      return 'Filter : On-Going';
    case filterOptions.done:
      return 'Filter : Done';
    case filterOptions.cancelled:
      return 'Filter : Cancelled';
  }
}

 Widget filterButton(double scale, bool isMobile) {
  return FilterDropdown<filterOptions>(
    selectedValue: selectedSort,
    scale: scale,
    isMobile: isMobile,
    getDisplayText: getFilterText,
    options: const [
      FilterOption(label: 'All Projects', value: filterOptions.all),
      FilterOption(label: 'On Going', value: filterOptions.ongoing),
      FilterOption(label: 'Done', value: filterOptions.done),
      FilterOption(label: 'Cancelled', value: filterOptions.cancelled),
    ],
    onChanged: (value) {
      setState(() {
        selectedSort = value;
      });
    },
  );
}

  Widget taskTable() {
    final columnModel = getColumnList();
    final rowData = getDummyData();
 
    return Container(
      width: double.infinity,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color:  Color(0xffA0A0A0), width: 1),
        
        borderRadius: BorderRadius.circular(8),
        
      ),
      decoration: BoxDecoration(
        color: Colors.white
      ),

      clipBehavior : Clip.hardEdge,
      child : ClipRRect(
        
        borderRadius: BorderRadius.circular(8),
        child:  FlutterDataTable(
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
      )
    
    );
  }

  //button add 
  Widget addButton(double scale, bool isMobile) {
  return CustomButton(
    label: 'New Project',
    icon: FontAwesomeIcons.plus,
    onPressed: () {
      // Action untuk add project
    },
    scale: scale,
    isMobile: isMobile,
  );
}
}
 
 