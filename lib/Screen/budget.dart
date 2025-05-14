import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:editable/editable.dart';


class Budget extends StatefulWidget {
  const Budget({super.key});

@override
  State<Budget> createState() => _BudgetState();
}
class _BudgetState extends State<Budget> {
  List<String> items = [
    'Item 1',
    'Item 2',
    'Item 3',
    'Item 4',
    'Item 5',
  ];
  String? SelectedValue = 'Item 1';
 List cols = [
    {"title": 'Tittle', 'widthFactor': 0.2},
    {"title": 'Budget', 'widthFactor': 0.2},
    {"title": 'Description', 'widthFactor': 0.2},
    {"title": 'Status', 'key': 'status'},
    {"title": 'Attachment', 'key': 'status'},
    {"title": 'Action', 'key': 'action'},
  ];
  List rows = [
    {
    "Title" : 'Gown & Veil',
    "Budget" : 'Rp. 1.000.000',
    "Description" : 'Gown & Veil',
    "Status" : 'Lunas',
    "Attachment" : 'Gown & Veil.jpg',
    "Action" : 'Edit'
    }
  ];
  @override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Container(
        width: double.infinity,
        height: double.infinity, // Add this
        padding: const EdgeInsets.only(bottom: 20, top: 20, right: 20),
        child: Container(
          decoration: BoxDecoration(
            color: Color(0xffFFE4EF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: EdgeInsets.all(30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AutoSizeText(
                  'Document & Budget',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff4D4548),
                  ),
                  maxLines: 1,
                  minFontSize: 18,
                ),
                SizedBox(height: 20),
                // Filter and search
                Container(
                  height: 50, // Fixed height for dropdown row
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ... existing DropdownButton2 code ...
                    ],
                  ),
                ),
                SizedBox(height: 20),
                Expanded( // This will take remaining space
                  child: Editable(
                    columns: cols,
                    rows: rows,
                    onRowSaved: (value) => print(value),
                    onSubmitted: (value) => print(value),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}}
