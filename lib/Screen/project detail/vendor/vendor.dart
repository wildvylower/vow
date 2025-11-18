import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class Vendor extends StatefulWidget {
  const Vendor({super.key});

  @override 
  State<Vendor> createState() => VendorState();
}

class VendorState extends State<Vendor>{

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
          return Column(
            children: [
              SingleChildScrollView(
                    child: ResponsiveGridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: ResponsiveGridDelegate(
                        minCrossAxisExtent: isMobile ? 200 : 360,
                        maxCrossAxisExtent: isMobile ? 360 : 500,
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        childAspectRatio: isMobile ? 1.7 : 1.8,
                      ),
                      shrinkWrap: true,
                      itemCount: 10, // Dummy data
                      itemBuilder: (context, index) {
                        return GridItem();
                      },
                    ),
                  ),
            ]
              
            
          );
        }
        )
    );
  }
}

class GridItem extends StatefulWidget {
  const GridItem({super.key});

  @override
  State<GridItem> createState() => _GridState();
}

class _GridState extends State<GridItem> {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Hitung scale factor berdasarkan lebar container
        final containerWidth = constraints.maxWidth;
        final scaleFactor = (containerWidth / 350).clamp(0.7, 1.0);
        
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Color(0x10000000),
                spreadRadius: 0.3,
                blurRadius: 5,
                offset: Offset(1, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(12 * scaleFactor),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: 
                    Text(
                      'Vendor Name',
                      style: TextStyle(
                        fontSize: 16 * scaleFactor,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                      ),
                    ),
                    ),

                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6 * scaleFactor,
                        vertical: 3 * scaleFactor,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xffE673B2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '14 Days Left',
                        style:TextStyle(
                          color: Colors.white,
                          fontSize: 14 * scaleFactor,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    SizedBox(width: 20),
                    GestureDetector(
                      onTap: (){},
                      child: FaIcon(FontAwesomeIcons.ellipsis, size: 14 * scaleFactor,),
                    )
              ],),

              SizedBox(height: 10 * scaleFactor),
              
              Text('Contact Person : name',
                style: TextStyle(
                  fontSize: 14 * scaleFactor,
                  color: Color(0xFF666666),
                ),
              ),
              SizedBox(height: 5),
              Text('Telephome/Whats-app : 08123456789',
                style: TextStyle(
                  fontSize: 14 * scaleFactor,
                  color: Color(0xFF666666),
                ),
              ),
              SizedBox(height: 5),
              Text('Email : emailemail',
                style: TextStyle(
                  fontSize: 14 * scaleFactor,
                  color: Color(0xFF666666),
                ),
              ),
              SizedBox(height: 10 ),
              Row(
                children: [
                  GestureDetector(
                    onTap: (){},
                    child: FaIcon(FontAwesomeIcons.whatsapp, size: 16 * scaleFactor, color: Color(0xFF25D366),),
                  ),
                  SizedBox(width: 10),
                  GestureDetector(
                    onTap: (){},
                    child: FaIcon(FontAwesomeIcons.envelope, size: 16 * scaleFactor, color: Colors.blue,),
                  )

              ],)
            ]
          ),
        );
      },
    );
  }
}