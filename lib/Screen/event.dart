import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class Event extends StatefulWidget {
  final int currentIndex;
  const Event({super.key, required this.currentIndex});

@override
  State<Event> createState() => _EventState();
}
//untuk filter
enum filterOptions { all, ongoing, done, cancelled }


 class _EventState extends State<Event> {
 filterOptions? selectedSort = filterOptions.all;



  @override
  Widget build(BuildContext context) {
     return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: SizedBox(
        width: double.infinity,
        child: LayoutBuilder(
                        builder: (context, constraints) {
                          final mobileContainerWidth = ResponsiveBreakpoints.of(context).isMobile
                              ? constraints.maxWidth - 40 // Account for padding
                              : null;
            return
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Header(currentIndex: widget.currentIndex,),
                SizedBox(height: 20),
                Container(
                  width: ResponsiveBreakpoints.of(context).isMobile
                      ? mobileContainerWidth
                      : constraints.maxWidth,
                  child:  
                  Padding(padding: ResponsiveBreakpoints.of(context).isMobile
                            ? const EdgeInsets.symmetric(horizontal: 20)
                            : ResponsiveBreakpoints.of(context).isTablet
                                ? const EdgeInsets.symmetric(horizontal: 70)
                                : const EdgeInsets.symmetric(horizontal: 90),
                child : 
                  AutoSizeText('My Projects', 
                  style: GoogleFonts.montserrat(
                        textStyle: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                      maxLines: 1,
                      minFontSize: 14,
                      maxFontSize: 32,
                    ),
                  )
                ),
                SizedBox(height: 20),

               // filter dan plus 
               Container(
                  width: ResponsiveBreakpoints.of(context).isMobile
                      ? mobileContainerWidth
                      : constraints.maxWidth,
                  child:  
                  Padding(padding: ResponsiveBreakpoints.of(context).isMobile
                            ? const EdgeInsets.symmetric(horizontal: 20)
                            : ResponsiveBreakpoints.of(context).isTablet
                                ? const EdgeInsets.symmetric(horizontal: 70)
                                : const EdgeInsets.symmetric(horizontal: 90),
                  child: 
               Row(

                children: [
                  //filter 
                 PopupMenuButton<filterOptions>(
                  color:  Colors.white, 
                  shadowColor: Colors.grey,
                  
                  offset: Offset(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      enabled: false, 
                      padding: EdgeInsets.zero,
                      child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                            title: Text(
                              'All Projects',
                              style: GoogleFonts.montserrat(
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            value: selectedSort == filterOptions.all,
                            onChanged: (isChecked) {
                              setState(() {
                                selectedSort = filterOptions.all;
                              });
                                Navigator.pop(context);
                            },
                          ),
                    ),
                    PopupMenuItem(
                      enabled: false, 
                      padding: EdgeInsets.zero,
                      child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                            title: Text(
                              'On Going',
                              style: GoogleFonts.montserrat(
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            value: selectedSort == filterOptions.ongoing,
                            onChanged: (isChecked) {
                              setState(() {
                                selectedSort = filterOptions.ongoing;
                              });
                                Navigator.pop(context);
                            },
                          ),
                    ),
                    PopupMenuItem(
                      enabled: false, 
                      padding: EdgeInsets.zero,
                      child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                            title: Text(
                              'Done',
                              style: GoogleFonts.montserrat(
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            value: selectedSort == filterOptions.done,
                            onChanged: (isChecked) {
                              setState(() {
                                selectedSort = filterOptions.done;
                              });
                                Navigator.pop(context);
                            },
                          ),
                    ),
                    PopupMenuItem(
                      enabled: false, 
                      padding: EdgeInsets.zero,
                      child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                            title: Text(
                              'Cancelled',
                              style: GoogleFonts.montserrat(
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            value: selectedSort == filterOptions.cancelled,
                            onChanged: (isChecked) {
                              setState(() {
                                selectedSort = filterOptions.cancelled;
                              });
                                Navigator.pop(context);
                            },
                          ),
                    ),
                        
                        
                        
                        
                  ],
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                    FaIcon(FontAwesomeIcons.filter, size: 18, color: Colors.black),
                    SizedBox(width: 10,),
                    if(selectedSort == filterOptions.all) 
                    AutoSizeText('Filter : All Projects',
                    style: GoogleFonts.montserrat(
                      textStyle: TextStyle(
                        fontSize: 14,
                      ),
                    
                    ),
                    maxLines: 1,
                    maxFontSize: 18,
                    minFontSize: 10,
                    ),
                    if(selectedSort == filterOptions.ongoing) 
                    AutoSizeText('Filter : On-Going',
                    style: GoogleFonts.montserrat(
                      textStyle: TextStyle(
                        fontSize: 14,
                      ),
                    
                    ),
                    maxLines: 1,
                    maxFontSize: 18,
                    minFontSize: 10,
                    ),
                    if(selectedSort == filterOptions.done) 
                    AutoSizeText('Filter : Done',
                    style: GoogleFonts.montserrat(
                      textStyle: TextStyle(
                        fontSize: 14,
                      ),
                    
                    ),
                    maxLines: 1,
                    maxFontSize: 18,
                    minFontSize: 10,
                    ),
                    if(selectedSort == filterOptions.cancelled) 
                    AutoSizeText('Filter : Cancelled',
                    style: GoogleFonts.montserrat(
                      textStyle: TextStyle(
                        fontSize: 14,
                      ),
                    
                    ),
                    maxLines: 1,
                    maxFontSize: 18,
                    minFontSize: 10,
                    )
                    ]
                  ),
),


                  Spacer(),
                  ElevatedButton.icon(
                      onPressed: (){}, 
                      label: AutoSizeText('New Project',
                        style: GoogleFonts.montserrat(
                          textStyle: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                          ),
                        ),
                        maxLines: 1,
                        minFontSize: 10,
                        maxFontSize: 18,
                      ),

                      icon: FaIcon(FontAwesomeIcons.plus, size: 14, color: Colors.white),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xffF799BB),
                        padding: EdgeInsets.symmetric(horizontal: 15, vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                ]
               )
                  )

                
          
          ),
                SizedBox(height: 20),
               
               //grid project nya 
               Expanded(
                child:
                Padding(
                  padding: ResponsiveBreakpoints.of(context).isMobile
                            ? const EdgeInsets.symmetric(horizontal: 20)
                            : ResponsiveBreakpoints.of(context).isTablet
                                ? const EdgeInsets.symmetric(horizontal: 70)
                                : const EdgeInsets.symmetric(horizontal: 90),
                  child:
                ResponsiveGridView.builder(
              gridDelegate: ResponsiveGridDelegate(
                minCrossAxisExtent: 200,
                maxCrossAxisExtent: 400,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.5,
              ),
              //nnt kasih item count sepanjang data
              itemBuilder: (context, index) {
                return GridItem();
              },
            ),
                )
                )
                  ]
          
        );
      },
        ),
      )),
     );
        
    
      
        
  }
 }

// isi item dalam grid
  class GridItem extends StatefulWidget {
    const GridItem({super.key});

    @override

    State<GridItem> createState() => _GridState();
}

class _GridState extends State<GridItem> {
  // dummy 
  

  @override
    Widget build(BuildContext context) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
             color : Color(0x10000000),
             spreadRadius: 0.3,
             blurRadius: 5,
             offset: Offset(1, 4), 
            ),
          ],
        ),
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'images/profile.jpg',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
                SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AutoSizeText(
                      'Project Title',
                      style: GoogleFonts.montserrat(
                        textStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      maxLines: 1,
                      minFontSize: 10,
                      maxFontSize: 18,
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xffEDEDED),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: AutoSizeText(
                      'On-going',
                      style: GoogleFonts.montserrat(
                        textStyle: TextStyle(
                          fontSize: 14,
                        ),
                      ),
                      maxLines: 1,
                      minFontSize: 10,
                      maxFontSize: 18,
                    ),
                    )
                    
                  ],
                )
            ],),
            SizedBox(height: 20),
            AutoSizeText(
              'Progress',
              style: GoogleFonts.montserrat(
                textStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              maxLines: 1,
              minFontSize: 10,
              maxFontSize: 16,
            ),
            LinearProgressBar(
              maxSteps: 10,
              currentStep: 7,
              progressType: LinearProgressBar.progressTypeLinear,
              progressColor: Color(0xff917492),
              backgroundColor: Color(0xffEDEDED),
              minHeight: 6,
              borderRadius: BorderRadius.circular(10),
            ),

          ],
        ),
      );
    }
  }