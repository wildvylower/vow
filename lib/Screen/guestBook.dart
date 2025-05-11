import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';


class Guestbook extends StatefulWidget {
  const Guestbook({super.key});

@override
  State<Guestbook> createState() => _GuestbookState();
}
 class _GuestbookState extends State<Guestbook> {
  @override
  Widget build(BuildContext context) {
     return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: Container(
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
                child: Text('guestbook'),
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