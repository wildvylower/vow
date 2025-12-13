import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:vow_web/Screen/project detail/guidebook/guidebook.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class GuidebookPreview extends StatefulWidget {
  final String projectId;
  final Function(Widget, {int? menuIndex})? onNavigate;
  const GuidebookPreview({
    super.key,
    required this.projectId,
    required this.onNavigate,
  });

  @override
  State<GuidebookPreview> createState() => GuidebookPreviewState();
}

class GuidebookPreviewState extends State<GuidebookPreview> {
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile
                      ? 1.0 // Full size untuk mobile
                      : (availableWidth / 1200).clamp(0.75, 1.0);

              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                              GuidebookEdit(projectId: widget.projectId),
                    ),
                  );
                },
                child: Container(
                  width: 300 * scaleFactor,
                  height: 200 * scaleFactor,
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xffA0A0A0),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x0D000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FaIcon(
                        FontAwesomeIcons.filePdf,
                        size: 50 * scaleFactor,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 20),
                      Text('Edit Your Guidebook Here'),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
