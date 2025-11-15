import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/models/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';

class Event extends StatefulWidget {
  const Event({super.key});

  @override
  State<Event> createState() => _EventState();
}

enum filterOptions { all, ongoing, done, cancelled }

class _EventState extends State<Event> {
  filterOptions? selectedSort = filterOptions.all;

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
                      'My Projects',
                      style: GoogleFonts.montserrat(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Filter dan Button
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          flex: 1,
                          child: filterButton(scaleFactor, isMobile),
                        ),
                        SizedBox(width: 10),
                        addProject(scaleFactor, isMobile),
                      ],
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  // Grid Projects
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
            },
          ),
        ),
      ),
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

  Widget addProject(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;
    
    return ElevatedButton.icon(
      onPressed: () {},
      label: Text(
        'New Project',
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.asset(
                      'images/profile.jpg',
                      width: 40 * scaleFactor,
                      height: 40 * scaleFactor,
                      fit: BoxFit.cover,
                    ),
                  ),
                  SizedBox(width: 10 * scaleFactor),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Project Title',
                          style: GoogleFonts.montserrat(
                            fontSize: 14 * scaleFactor,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4 * scaleFactor),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6 * scaleFactor,
                            vertical: 3 * scaleFactor,
                          ),
                          decoration: BoxDecoration(
                            color: Color(0xffEDEDED),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'On-going',
                            style: GoogleFonts.montserrat(
                              fontSize: 11 * scaleFactor,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12 * scaleFactor),
              Text(
                'Progress',
                style: GoogleFonts.montserrat(
                  fontSize: 12 * scaleFactor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
              ),
              SizedBox(height: 6 * scaleFactor),
              LinearProgressBar(
                maxSteps: 10,
                currentStep: 7,
                progressType: LinearProgressBar.progressTypeLinear,
                progressColor: Color(0xff917492),
                backgroundColor: Color(0xffEDEDED),
                minHeight: 5 * scaleFactor,
                borderRadius: BorderRadius.circular(10),
              ),
            ],
          ),
        );
      },
    );
  }
}