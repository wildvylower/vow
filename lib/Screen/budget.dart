import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';


class Budget extends StatefulWidget {
  const Budget({super.key});

@override
  State<Budget> createState() => _BudgetState();
}
 class _BudgetState extends State<Budget> {
  @override
  Widget build(BuildContext context) {
   
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: Container(
        width: double.infinity,
        child: Padding(padding: const EdgeInsets.only(bottom: 20, top: 20, right: 20),
        child: Container(
          width: double.infinity,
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
                  DropdownSearch<String>(
                  items: (filter, infiniteScrollProps) => ['Item 1', 'Item 2', 'Item 3'],
                  suffixProps: DropdownSuffixProps(
                    dropdownButtonProps: DropdownButtonProps(
                      iconClosed: Icon(Icons.keyboard_arrow_down),
                      iconOpened: Icon(Icons.keyboard_arrow_up),
                    ),
                  ),
                  decoratorProps: DropDownDecoratorProps(
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.symmetric(vertical: 20),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      hintText: 'Please select...',
                      hintStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.grey),
                    ),
                  ),
                  popupProps: PopupProps.menu(
                    itemBuilder: (context, item, isDisabled, isSelected) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Text(
                          item,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          textAlign: TextAlign.center,
                        ),
                      );
                    },
                    constraints: BoxConstraints(maxHeight: 160),
                    menuProps: MenuProps(
                      margin: EdgeInsets.only(top: 12),
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    ),
                  ),
                ),
                ],
              ),
          ),
      ),
      ),
      ),
    )
    );
  }
}
