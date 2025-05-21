import 'package:flutter/material.dart';
import 'package:vow_web/Screen/dashboard.dart';
import 'package:vow_web/Screen/budget.dart';
import 'package:vow_web/Screen/progress.dart';
import 'package:vow_web/Screen/guestBook.dart';

class Sidebar extends StatefulWidget {
  const Sidebar({super.key});

  @override
  _SidebarState createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  int index_color = 0;
  
  // Define screens array
  final List<Widget> screens = [
    Dashboard(),
    Budget(),
    Progress(),
    Guestbook(),
  ];

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Dashboard', 'index': 0},
    {'title': 'Budget & Documents', 'index': 1},
    {'title': 'Progress', 'index': 2},
    {'title': 'Guest Book', 'index': 3},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 250,
            padding: EdgeInsets.only(top: 30, bottom:30, left: 30),
            decoration: BoxDecoration(
              color: Colors.white,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'VOW',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: _navItems.map((item) => 
                    Container(
                      
                      padding: EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(30),
                          bottomLeft: Radius.circular(30),
                        ),
                        color: index_color == item['index'] ? Color(0xffFFE4EF) : Colors.transparent,
                      ),
                      child: ListTile(

                      title: Text(
                        item['title'],
                        style: TextStyle(
                          color: index_color == item['index'] 
                              ? Color(0xFF645F5F) 
                              : Colors.grey,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          index_color = item['index'];
                        });
                      },
                    ),
                    )
                      
                    // Convert the map to a ListTile
                    ).toList(),
                  ),
                ),
              ],
            ),
          ),
          // Content area
          Expanded(
            child: screens[index_color],
          ),
        ],
      ),
    );
  }
}