import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:vow_web/widgets/budgetNavigator.dart';
import 'package:vow_web/models/enumBudget.dart';
import 'package:flutter/services.dart';
import 'package:vow_web/widgets/vendorNavigator.dart';

class Budgets extends StatefulWidget {
  final String projectId;

  const Budgets({super.key, required this.projectId});

  @override
  State<Budgets> createState() => BudgetsState();
}


class BudgetsState extends State<Budgets> {

  late TextEditingController itemName;
  late TextEditingController estimatedCost;
  late TextEditingController actualCost;

  @override
  void initState() {
    super.initState();
    itemName = TextEditingController();
    estimatedCost = TextEditingController();
    actualCost = TextEditingController();
  }

  @override
  void dispose() {
    itemName.dispose();
    estimatedCost.dispose();
    actualCost.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return StreamBuilder(
      stream: Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.projectId),
      builder: (context, snapshotProject) {
        
        return StreamBuilder(
          stream: Supabase.instance.client
              .from('budgets')
              .stream(primaryKey: ['id'])
              .eq('project_id', widget.projectId)
              .order('created_at'),
          builder: (context, snapshotBudgets) {
            
            List<Map<String, dynamic>> budgetList = [];

            if (snapshotBudgets.hasData) {
              budgetList = snapshotBudgets.data!;
              
              // PENTING: Transform data dari Supabase ke format yang diharapkan
              budgetList = budgetList.map((item) {
              
                
                return {
                  'id': item['id'],
                  'item': item['item_name'] ?? '-',
                  'category': item['description'] ?? '-',
                  'estimatedCost': item['estimated_cost'] ?? 0,
                  'actualCost': item['actual_cost'] ?? 0,
                  'paymentStatus': item['status'] ?? 'pending', // Data dari Supabase (lowercase)
                };
              }).toList();
            }

            return SizedBox(
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  final scaleFactor = isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              
                              Container(
                                height: 600 * scaleFactor,
                                child: BudgetTable(scaleFactor, isMobile, budgetList),
                              ),
                      ],
                    ),
                  
                
              
            
                    ),                  ],
                    ),
        );
      },
              )
              );
          }
        );
      }
    );
      }


  Widget BudgetTable(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> data,
  ) {
    List<RowWidgetModel> rows = getBudgetTableData(
      effectiveScale: scale,
      context: context,
      budgetData: data, // Pass data dari Supabase
      onEdit: (item) {
        print('Edit item: ${item['item']}');
        showDialog(
          context: context,
          builder: (context) => EditBudgets(
            scale: scale,
            isMobile: isMobile,
            budgetItem: item,
          ),
        );
      },
      onDuplicate: (item) {
        print('Duplicate item: ${item['item']}');
        // TODO: Implementasi duplicate logic
      },
      onDelete: (item) async {
        print('Delete item: ${item['item']}');
        // TODO: Implementasi delete dengan Supabase
        // await Supabase.instance.client
        //   .from('budgets')
        //   .delete()
        //   .eq('id', item['id']);
      },
    );

    final columnModel = getColumnList(scale);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: [
          Expanded(
            child: FlutterDataTable(
              columnModel: columnModel,
              headerHeight: 50,
              tableDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              rowsData: rows,
              colors: RowColor(color1: Colors.white, color2: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class EditBudgets extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic> budgetItem;

  const EditBudgets({super.key, required this.scale, required this.isMobile, required this.budgetItem});

  @override
  State<EditBudgets> createState() => _EditBudgetState();
}

class _EditBudgetState extends State<EditBudgets> {
  late Category _selectedCategory;
  late budgetStatus _selectedBudgetStatus;
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _itemName;
  late TextEditingController _estimatedCost;
  late TextEditingController _actualCost;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _itemName = TextEditingController(text: widget.budgetItem['item_name']);
    _estimatedCost = TextEditingController(text: widget.budgetItem['estimated_cost'].toString());
    _actualCost = TextEditingController(text: widget.budgetItem['actual_cost'].toString());
    final String dbCat = widget.budgetItem['description'] ?? ''; 
    _selectedCategory = Category.values.firstWhere(
      (e) => getCategoryText(e) == dbCat,
      orElse: () => Category.others,
    );
    final String dbStat = widget.budgetItem['status'] ?? '';
    _selectedBudgetStatus = budgetStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == dbStat.toLowerCase(),
      orElse: () => budgetStatus.pending,
    );

  }
    @override
    void dispose() {
      _itemName.dispose();
      _estimatedCost.dispose();
      _actualCost.dispose();
      super.dispose();
    }

  Future<void> _update() async {
    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('budgets').update({ 
      'item_name': _itemName.text,
      'estimated_cost': double.parse(_estimatedCost.text),
      'actual_cost': double.parse(_actualCost.text),
      'category': getCategoryText(_selectedCategory),
      'status': _selectedBudgetStatus.name,
    }).eq('id', widget.budgetItem['id']);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

   Widget _buildLabel(String text, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildInput(TextEditingController controller, String hint, double scale, {bool isNumber = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly] : null,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xffEFE8F3),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      validator: (value) => value!.isEmpty ? 'Required' : null,
    );
  }


  @override
  Widget build(BuildContext context) {
    final isMobile = widget.isMobile;

    return Dialog(
      insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * widget.scale),
        width: isMobile ? double.infinity : 600 * widget.scale,
        height: isMobile ? double.infinity : null,
        decoration: BoxDecoration(color: Colors.white, borderRadius: isMobile ? BorderRadius.zero : BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Text('Edit Budget', style: TextStyle(fontSize: 16 * widget.scale, fontWeight: FontWeight.w600))),
                SizedBox(height: 30),
                _buildLabel('ITEM NAME', widget.scale),
                _buildInput(_itemName, 'Enter item name', widget.scale),
                SizedBox(height: 20),
                _buildLabel('ESTIMATED COST', widget.scale),
                _buildInput(_estimatedCost, '0', widget.scale, isNumber: true),
                SizedBox(height: 20),
                _buildLabel('ACTUAL COST', widget.scale),
                _buildInput(_actualCost, '0', widget.scale, isNumber: true),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildLabel('CATEGORY', widget.scale),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Category>(
                            value: _selectedCategory,
                            isExpanded: true,
                            items: Category.values.map((c) => DropdownMenuItem(value: c, child: Text(getCategoryText(c)))).toList(),
                            onChanged: (v) => setState(() => _selectedCategory = v!),
                          ),
                        ),
                      ),
                    ])),
                    SizedBox(width: 20),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildLabel('STATUS', widget.scale),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(color: const Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<budgetStatus>(
                            value: _selectedBudgetStatus,
                            isExpanded: true,
                            items: budgetStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(getStatusText(s)))).toList(),
                            onChanged: (v) => setState(() => _selectedBudgetStatus = v!),
                          ),
                        ),
                      ),
                    ])),
                  ],
                ),
                SizedBox(height: 30),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffD5D4DF),
                      padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * widget.scale, horizontal: 16 * widget.scale),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    ),
                    child: Text('CANCEL', style: TextStyle(fontSize: 12 * widget.scale, color: Color(0xff5E5757))),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _update,
                     style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * widget.scale, horizontal: 16 * widget.scale),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    ),
                     child: Text('SAVE', style: TextStyle(fontSize: 12 * widget.scale, color: Colors.white)),
                  ),
                ])
              ],
            ),
          ),
        ),
      ),
    );
  }
 

}

