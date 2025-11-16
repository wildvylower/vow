import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class VendorDocs extends StatefulWidget {
  const VendorDocs({super.key});

  @override 
  State<VendorDocs> createState() => VendorDocsState();
}

class VendorDocsState extends State<VendorDocs>{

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
                  Text('vendors')
                ],
              );
            }
            )
    );
  }
}