import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';


class Progress extends StatefulWidget {
  final int currentIndex;
  const Progress({super.key, required this.currentIndex});

@override
  State<Progress> createState() => _ProgressState();
}
 class _ProgressState extends State<Progress> {
  @override
  Widget build(BuildContext context) {
     return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: SizedBox(
        width: double.infinity,
        child: Padding(padding: const EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AutoSizeText('My Projects', style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                minFontSize: 14,
                maxFontSize: 32,
                maxLines: 1,
                ),
                TextButton(
                style: ButtonStyle(
                  foregroundColor: WidgetStateProperty.all<Color>(Color(0xff645F5F)),
                ),
                onPressed: () { },
                child: Text('Progress'),
              )
              ]
            )
          ]
        )
        )
      )
      )
    );
      
        
  }
 }