import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:linear_progress_bar/linear_progress_bar.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/addButton.dart';

class Event extends StatefulWidget {
  const Event({super.key});

  @override
  State<Event> createState() => _EventState();
}

enum filterOptions { all, ongoing, done, cancelled }

class _EventState extends State<Event> {
  filterOptions selectedSort = filterOptions.all;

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



  Widget addProject(double scale, bool isMobile) {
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