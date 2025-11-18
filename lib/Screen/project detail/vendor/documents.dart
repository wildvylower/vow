import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class documents extends StatefulWidget {
  const documents({super.key});

  @override 
  State<documents> createState() => documentsState();
}

class documentsState extends State<documents>{

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    
    // Responsive padding
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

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
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: horizontalPadding,
                      right: horizontalPadding,
                      bottom: 20,
                    ),
                    child: ResponsiveGridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: ResponsiveGridDelegate(
                        minCrossAxisExtent: isMobile ? 200 : 280,
                        maxCrossAxisExtent: isMobile ? 350 : 500,
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        childAspectRatio: isMobile ? 1.6 : (isTablet ? 2.0 : 2.3),
                      ),
                      shrinkWrap: true,
                      itemCount: 10, // Dummy data
                      itemBuilder: (context, index) {
                        return GridItem();
                      },
                    ),
                  ),
                ),
              ),
            ],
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
                      'documents Name',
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