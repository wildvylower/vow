import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/header.dart';
import 'package:vow_web/models/searchBar.dart';
import 'package:vow_web/models/taskTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';

class Vendors extends StatefulWidget {
  const Vendors({super.key});

@override
  State<Vendors> createState() => VendorState();
}
enum filterOptions { all, ongoing, done, cancelled }

class VendorState extends State<Vendors> {
  filterOptions? selectedSort = filterOptions.all;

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
                      style: GoogleFonts.montserrat(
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
                    addnew(scaleFactor, isMobile)
                    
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

  Widget filterButton(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    
    return PopupMenuButton<filterOptions>(
      color: Colors.white,
      shadowColor: Colors.grey,
      offset: Offset(0, 40),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      itemBuilder: (context) => [
        filterMenu('All Projects', filterOptions.all),
        filterMenu('On Going', filterOptions.ongoing),
        filterMenu('Done', filterOptions.done),
        filterMenu('Cancelled', filterOptions.cancelled),
      ],
      child: Container(
        constraints: BoxConstraints(maxWidth: 300),
        padding: EdgeInsets.symmetric(
          horizontal: 12 * effectiveScale,
          vertical: 12 * effectiveScale,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: Color(0xffBCBCCB), width: 1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(
              FontAwesomeIcons.filter,
              size: isMobile ? 14 : 14 * effectiveScale,
              color: Color(0xff917492),
            ),
            SizedBox(width: 8 * effectiveScale),
            Flexible(
              child: Text(
                getFilterText(),
                style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 14 : 14 * effectiveScale,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<filterOptions> filterMenu(String title, filterOptions option) {
    return PopupMenuItem<filterOptions>(
      enabled: false,
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        title: Text(
          title,
          style: GoogleFonts.montserrat(
            color: Colors.black,
            fontSize: 14,
          ),
        ),
        value: selectedSort == option,
        onChanged: (isChecked) {
          setState(() {
            selectedSort = option;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  String getFilterText() {
    switch (selectedSort) {
      case filterOptions.all:
        return 'Filter : All Projects';
      case filterOptions.ongoing:
        return 'Filter : On-Going';
      case filterOptions.done:
        return 'Filter : Done';
      case filterOptions.cancelled:
        return 'Filter : Cancelled';
      default:
        return 'Filter : All Projects';
    }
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
  Widget addnew(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    
    return ElevatedButton.icon(
      onPressed: () {},
      label: Text(
        'Add New',
        style: GoogleFonts.montserrat(
          fontSize: isMobile ? 12 : 12 * effectiveScale,
          color: Colors.white,
        ),
      ),
      icon: FaIcon(
        FontAwesomeIcons.plus,
        size: isMobile ? 12 : 12 * effectiveScale,
        color: Colors.white,
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xffF799BB),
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
    );
  }
}
 
 