import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/Screen/project detail/guidebook/guidebook.dart';
import 'package:vow_web/Screen/project detail/guidebook/guidebookViewer.dart';

class GuidebookNavigator extends StatefulWidget {
  final String projectId;
  const GuidebookNavigator({super.key, required this.projectId});

  @override
  State<GuidebookNavigator> createState() => GuidebookState();
}


class GuidebookState extends State<GuidebookNavigator> {

  int Guidebook_index = 0;

  
  // List screen project detail
  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Saved Guidebook', 'index': 0},
    {'title': 'Guidebook Editor', 'index': 1},
  ];

 Widget _buildContent() {
    switch (Guidebook_index) {
      case 0:
        return GuidebookViewer(projectId: widget.projectId);
      case 1:
        return GuidebookEdit(projectId: widget.projectId);
      default:
        return Container();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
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

              return  Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
                  child: Column(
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
                  ),
                  
                  SizedBox(height: 20),
                  Expanded(
                    child : Padding(padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
                    child:_buildContent() ,
                    )
                    )
                  

                  
                
               
                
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
        bool isActive = Guidebook_index == item['index'];
        return GestureDetector(
          onTap: () {
            setState(() {
              Guidebook_index = item['index'];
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

  

}