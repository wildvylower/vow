import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Budget extends StatefulWidget {
  final int currentIndex;
  const Budget({super.key, required this.currentIndex});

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
  late ColumnWidgetModel cols;
  List<RowWidgetModel> rows = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    columnWidgetModel = getColumnList();
    cols = getColumnList();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final response = await fetchData();
      setState(() {
        rows = response;
      });
    } catch (e) {
      print('Error loading data: $e');
    }
  }

  TextEditingController titleController = TextEditingController();
  TextEditingController budgetController = TextEditingController();
  TextEditingController descController = TextEditingController();
  TextEditingController attachmentController = TextEditingController();

  void PopupDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: 400,
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AutoSizeText(
                  'Add Data',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff4D4548),
                  ),
                  maxLines: 1,
                  minFontSize: 18,
                ),
                SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'Title',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      child: TextFormField(
                        controller: budgetController,
                        decoration: InputDecoration(
                          labelText: 'Budget',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                TextFormField(
                  controller: descController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                SizedBox(height: 16),
                TextFormField(
                  controller: attachmentController,
                  decoration: InputDecoration(
                    labelText: 'Attachment',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Cancel'),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _isLoading ? null : () async {
                        try {
                          setState(() => _isLoading = true);

                          if (titleController.text.isEmpty ||
                              budgetController.text.isEmpty ||
                              descController.text.isEmpty || attachmentController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Please fill all fields'))
                            );
                            return;
                          }

                          final title = titleController.text;
                          final amount = int.tryParse(budgetController.text);

                          if (amount == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Budget must be a number'))
                            );
                            return;
                          }

                          final description = descController.text;
                          final attachment = attachmentController.text;
                          final supabase = Supabase.instance.client;

                          await supabase.from('budgets').insert({
                            'title': title,
                            'amount': amount,
                            'description': description,
                            'attachment': attachment
                          });

                          titleController.clear();
                          budgetController.clear();
                          descController.clear();
                          attachmentController.clear();

                          Navigator.pop(context);

                          final updatedData = await fetchData();
                          setState(() {
                            rows = updatedData;
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Data saved successfully'))
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error saving data: $e'))
                          );
                        } finally {
                          setState(() => _isLoading = false);
                        }
                      },
                      child: _isLoading 
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white)
                            )
                          : Text('Save'),
                    )
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 20, right: 20),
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
                    SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ElevatedButton(
                          onPressed: () => PopupDialog(context),
                          child: Text('Add'),
                        ),
                        DropdownButtonHideUnderline(
                          child: DropdownButton2<String>(
                            isExpanded: true,
                            hint: Row(
                              children: [
                                Icon(Icons.list, size: 16, color: Colors.white),
                                SizedBox(width: 4),
                                Expanded(
                                  child: AutoSizeText(
                                    'Select Item',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    minFontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            items: items
                                .map((item) => DropdownMenuItem<String>(
                                      value: item,
                                      child: Text(
                                        item,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Color(0xff4D4548),
                                        ),
                                      ),
                                    ))
                                .toList(),
                            value: SelectedValue,
                            onChanged: (value) {
                              setState(() {
                                SelectedValue = value;
                              });
                            },
                            buttonStyleData: ButtonStyleData(
                              height: 30,
                              width: 160,
                              padding: const EdgeInsets.only(left: 14, right: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.white,
                              ),
                              elevation: 2,
                            ),
                            dropdownStyleData: DropdownStyleData(
                              maxHeight: 200,
                              width: 200,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: Colors.white,
                              ),
                              offset: const Offset(0, -10),
                              scrollbarTheme: ScrollbarThemeData(
                                radius: const Radius.circular(40),
                                thickness: WidgetStateProperty.all<double>(6),
                                thumbVisibility: WidgetStateProperty.all<bool>(true),
                              ),
                            ),
                            menuItemStyleData: const MenuItemStyleData(
                              height: 30,
                              padding: EdgeInsets.only(left: 14, right: 14),
                            ),
                          ),
                        )
                      ],
                    ),
                    SizedBox(height: 20),
                    Expanded(
                      child: SizedBox(
                        width: double.infinity,
                        child: FlutterDataTable(
                          columnModel: cols,
                          rowsData: rows,
                          colors: RowColor(
                            color1: Colors.white,
                            color2: Colors.grey[100]!
                          ),
                          onSave: (list) {},
                          tableDecoration: BoxDecoration(
                            border: Border.all(color: Colors.transparent),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}