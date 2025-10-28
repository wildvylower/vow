import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';


class Guidebook extends StatefulWidget {
  final int currentIndex;
  const Guidebook({super.key, required this.currentIndex});

@override
  State<Guidebook> createState() => _GuidebookState();
}
 class _GuidebookState extends State<Guidebook> {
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
                AutoSizeText('Vow', style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),),
                TextButton(
                style: ButtonStyle(
                  foregroundColor: WidgetStateProperty.all<Color>(Color(0xff645F5F)),
                ),
                onPressed: () { },
                child: Text('Guidebook'),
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