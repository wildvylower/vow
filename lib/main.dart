import 'package:flutter/material.dart';
import 'package:vow_web/Screen/budget.dart'; // Update path to include Screen folder
import 'package:vow_web/Screen/dashboard.dart'; 
import 'package:vow_web/models/sidebar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: Sidebar(),
    );
  }
}