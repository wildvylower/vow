import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:super_bullet_list/bullet_list.dart';
import 'package:gap/gap.dart';
import 'package:pie_chart/pie_chart.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:intl/intl.dart';


class Overview extends StatefulWidget {
  const Overview({super.key});

  @override 
  State<Overview> createState() => overviewState();
}

class overviewState extends State<Overview>{

    
    late TextEditingController eventDetails1;
    late TextEditingController eventDetails2;

    @override
    void initState() {
    super.initState();
    eventDetails1 = TextEditingController();
    eventDetails2 = TextEditingController();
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
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    //supaya tinggi row sama
                  IntrinsicHeight(
                    child: ResponsiveRowColumn(
                  layout: isMobile
                      ? ResponsiveRowColumnType.COLUMN
                      : ResponsiveRowColumnType.ROW,
                  rowMainAxisAlignment: MainAxisAlignment.start,
                  rowCrossAxisAlignment: CrossAxisAlignment.stretch,
                  columnSpacing: 10,
                  rowSpacing: 10,
                  children: [
                    //row atas
                  ResponsiveRowColumnItem(
                    rowFlex: 2,
                    child: EventDetails(scaleFactor, isMobile)
                    ),
                  ResponsiveRowColumnItem(
                    rowFlex: 3,
                    child: ClientInfo(scaleFactor, isMobile)
                    )
                  ],
                  ),
                    ),
                  
                  SizedBox(height: 10,),
                  // tengah
                  IntrinsicHeight(
                    child: 
                    ResponsiveRowColumn(
                    layout:  isMobile
                      ? ResponsiveRowColumnType.COLUMN
                      : ResponsiveRowColumnType.ROW,
                    rowMainAxisAlignment: MainAxisAlignment.start,
                    rowCrossAxisAlignment: CrossAxisAlignment.stretch,
                    columnCrossAxisAlignment: CrossAxisAlignment.start,
                    columnSpacing: 10,
                    rowSpacing: 10,
                    children: [
                      ResponsiveRowColumnItem(
                        rowFlex: 1,
                        child: Progres(scaleFactor, isMobile)),
                      ResponsiveRowColumnItem(
                        rowFlex: 2,
                        child: budgetSummary(scaleFactor, isMobile),
                      )
                    ],
                    
                    ),
                  ),

                  SizedBox(height: 10,),
                  //latest activity
                  latestActivity(scaleFactor, isMobile),

                  SizedBox(height: 10,),
                  //active team
                  teamMember(scaleFactor, isMobile)
                  
                  
                
                ],)
              );
              
            }
            )
    );
  }

//event details
  Widget EventDetails(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: 
      Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
        Row(children: [
          Expanded(child: Text('Event Details',
            style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
            ), 
          ),
          SizedBox(width: 10,),
          GestureDetector(
            onTap: (){
              showDialog(
              context: context,
              barrierDismissible: true,
              builder: (context) {
                return popupEventDdetails(scale, isMobile);
              },
            );
            },
            child: FaIcon(FontAwesomeIcons.pencil,
            size: isMobile ? 12 : 14 * effectiveScale,)
          )
          
        ],),
        
        SizedBox(height: 20),
        Text('Pemberkatan :',
          style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
          ),    
        ),
        SizedBox(height: 8),
        SuperBulletList(
          isOrdered: false,
          separator: SizedBox(height: 8 * scale),
          items: [
            Text(
              'Gereja Pantekosta di Indonesia, Magelang',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            Text(
              '18 Juni 2025 | 10:00 - 12:00',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            
          ],
          iconColor: Colors.black,
          iconSize: 6 * scale,
        ),
      
        SizedBox(height: 20),
        Text('Resepsi :',
          style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
          ),    
        ),
        SizedBox(height: 8),
        SuperBulletList(
          isOrdered: false,
          separator: SizedBox(height: 8 * scale),
          items: [
            Text(
              'Gedung Serba Guna, Magelang',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            Text(
              '18 Juni 2025 | 13:00 - 15:00',
              style: GoogleFonts.montserrat(
                fontSize: 14 * scale,
                color: Colors.black,
              ),
            ),
            
          ],
          iconColor: Colors.black,
          iconSize: 6 * scale,
        ),
      ]
        )
        
      );
  }

  //client info
  Widget ClientInfo (double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: 
        Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
        Row(children: [
          Expanded(child: Text('Client Information',
            style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
            ),),
         
          SizedBox(width: 10,),
          FaIcon(FontAwesomeIcons.pencil,
            size: isMobile ? 12 : 14 * effectiveScale,),
          
        ],),
        SizedBox(height: 20),
        Text('Mempelai Pria: Adam Adam \nAyah: Adam Ayah \nIbu: Adam Ibu \nAdik: Adam Adik',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,)
        ),
        SizedBox(height: 10),
        Text('Mempelai Wanita: Eve Vev \nAyah: Vev Ayah \nIbu: Vev Ibu \nKakak: Eve Vev Eve \nAdik: Vev Eve',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,),
        ),
      ]
      )
      );
  }


Widget Progres(double scale, bool isMobile){
  Map<String, double> dataMap = {
    "Done": 60,
    "On Progress": 30,
    "To Do": 10,
  };
  final effectiveScale = isMobile ? 1.0 : scale;
  return Container(
    padding: EdgeInsets.all(14 * effectiveScale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: 
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Text('Progress Summary',
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 20),
          SizedBox(height: 250,
          child : PieChart(
              dataMap: dataMap,
              chartRadius: 180 * effectiveScale,
              colorList: [
                Color(0xffDDC1C1),
                Color(0xffAF9FC1),
                Color(0xffDB6978),
              ],
              initialAngleInDegree: 0,
              chartType: ChartType.ring,
              ringStrokeWidth: 30,
              legendOptions: LegendOptions(
                legendShape: BoxShape.circle,
                legendPosition: LegendPosition.bottom,
                showLegendsInRow: true,
                legendTextStyle: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
              ),
              chartValuesOptions: ChartValuesOptions(
                showChartValues: false
              ),
            ),)
          
      ],)

  );
}

//budget summary 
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
          style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 80,),
        Center(
          
          child: Column(children: [
          Text('Rp 80.000.000 / Rp 100.000.000',
          style: GoogleFonts.montserrat(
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
            style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
            Text('Total Pengeluaran',
            style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
            Text('Sisa Anggaran',
            style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale),
                overflow: TextOverflow.ellipsis,
          ),
        ]
      )

  );
}

Widget latestActivity(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return 
    Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(
        maxHeight: 200 * effectiveScale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Latest Activity',
             style: GoogleFonts.montserrat(
                fontSize: isMobile ? 12 : 14 * effectiveScale,
                fontWeight: FontWeight.bold,),
                overflow: TextOverflow.ellipsis,
          ),
          Divider(color: Colors.grey, thickness: 1),
          Expanded(
            child: Scrollbar(
              thumbVisibility: false,
              child: SingleChildScrollView(
              child: SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * scale), 
                items: [
                  Text(
                    'Completed task "Design Homepage"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Added new member to Project Alpha',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Updated deadline for Project Beta',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * scale,
                      color: Colors.black,
                    ),
                  ),
                ],
                iconColor: Colors.black,
                iconSize: 6 * scale,
              ),
            ),
            
            )
             
          ),
        
        ],
      )
    );
}

Widget teamMember(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;
    return 
    Container(
      padding: EdgeInsets.all(14 * effectiveScale),
      constraints: BoxConstraints(
        minHeight: 150 * effectiveScale,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Color(0xffA0A0A0), width: 1)
      ),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
          Expanded(child: Text('Active Team',
            style: GoogleFonts.montserrat(
                  fontSize: isMobile ? 12 : 14 * effectiveScale,
                  fontWeight: FontWeight.bold,),
                  overflow: TextOverflow.ellipsis,
            ), 
          ),
          SizedBox(width: 10,),
          FaIcon(FontAwesomeIcons.pencil,
            size: isMobile ? 12 : 14 * effectiveScale,)
        ],),
          
          Divider(color: Colors.grey, thickness: 1),
           SuperBulletList(
                isOrdered: false,
                separator: Gap(8 * effectiveScale), 
                items: [
                  Text(
                    'Completed task "Design Homepage"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Added new member to Project Alpha',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Updated deadline for Project Beta',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                  Text(
                    'Commented on task "Fix Bug #123"',
                    style: GoogleFonts.montserrat(
                      fontSize: 14 * effectiveScale,
                      color: Colors.black,
                    ),
                  ),
                ],
                iconColor: Colors.black,
                iconSize: 6 * effectiveScale,
              ),
          
          
            
        
        ],
      )
    );
}

Widget popupEventDdetails(double scale, bool isMobile){
    final effectiveScale = isMobile ? 1.0 : scale;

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
                      'Edit Event Details',
                      style: GoogleFonts.montserrat(
                        fontSize: 14 * effectiveScale,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                      Expanded(
                        child: Text(
                      'PEMBERKATAN',
                      style: GoogleFonts.montserrat(
                        fontSize: 14 * effectiveScale,
                        color: Colors.black,
                      ),
                    ),
                        
                        ),

                      
                       FaIcon(FontAwesomeIcons.pencil, size: 14 *effectiveScale,)
                      
                    ],),
                    
                    SizedBox(height: 5),
                    TextFormField(
                      minLines: 6,
                      maxLines: null,
                      controller: eventDetails1,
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
                      ),
                      onChanged: (value) {},
                    ),

                    SizedBox( height: 20,),

                   Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                      'RESEPSI',
                      style: GoogleFonts.montserrat(
                        fontSize: 14 * effectiveScale,
                        color: Colors.black,
                      ),
                    ),
                        
                     ),
                    FaIcon(FontAwesomeIcons.pencil, size: 14 *effectiveScale,)
                      
                    ],),
                    TextFormField(
                      minLines: 6,
                      maxLines: null,
                      controller: eventDetails2,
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
                      ),
                      onChanged: (value) {},
                    ),

                    SizedBox(height: 30,),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                            style: GoogleFonts.montserrat(
                              fontSize: isMobile ? 12 : 12 * effectiveScale,
                              color: Color(0xff5E5757)),
                            ),
                          ),
                      

                        SizedBox(width: 10,),
                          ElevatedButton(
                          onPressed: () {
                            //tambahin logic utk simpan ke database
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
                            'SAVE CHANGES',
                            style: GoogleFonts.montserrat(
                              fontSize: isMobile ? 12 : 12 * effectiveScale,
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

}



}