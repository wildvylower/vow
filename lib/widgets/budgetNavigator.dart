import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:date_field/date_field.dart'; 
import 'package:flutter/services.dart';
import 'package:vow_web/Screen/project detail/budget/budgetDetails.dart';
import 'package:vow_web/Screen/project detail/budget/invoice.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:vow_web/models/enumBudget.dart';


class Budgetnavigator extends StatefulWidget {
  final String projectId;
  const Budgetnavigator({super.key, required this.projectId});

  @override
  State<Budgetnavigator> createState() => BudgetState();
}

class BudgetState extends State<Budgetnavigator> {
  filterBudget selectedStatus = filterBudget.noFilter;
  
  //setting index page utk pindah pindah di navigator
  int budget_index = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Details', 'index': 0},
    {'title': 'Invoice', 'index': 1},
  ];

  Widget _buildContent() {
    switch (budget_index) {
      case 0:
        return Budgets(projectId: widget.projectId);
      case 1:
        return const invoices();
      default:
        return Container();
    }
  }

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
              final scaleFactor = isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              //backend logic ambil data budget summary
              return StreamBuilder(
                stream: Supabase.instance.client
                    .from('projects')
                    .stream(primaryKey: ['id'])
                    .eq('id', widget.projectId),
                builder: (context, snapshotProject) {
                  double limit = 100000000;
                  if (snapshotProject.hasData && snapshotProject.data!.isNotEmpty) {
                    limit = (snapshotProject.data!.first['total_budget_limit'] ?? 0).toDouble();
                  }
                  return StreamBuilder(
                    stream: Supabase.instance.client
                        .from('budgets')
                        .stream(primaryKey: ['id'])
                        .eq('project_id', widget.projectId),
                    builder: (context, snapshotBudgets) {
                      double totalUsed = 0;
                      if (snapshotBudgets.hasData) {
                        final budgetList = snapshotBudgets.data!;
                        for (var budget in budgetList) {
                          totalUsed += (budget['actual_cost'] ?? 0).toDouble();
                        }
                      }
                      double percentage = limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0);

                      //frontend
                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                             _budgetSummary(
                                scaleFactor: scaleFactor,
                                isMobile: isMobile,
                                totalUsed: totalUsed,
                                limit: limit,
                                percentage: percentage,
                                projectId: widget.projectId,
                              ),
                            const SizedBox(height: 30),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildNavbarRow(scaleFactor, isMobile),
                                  const Divider(thickness: 3, height: 0, color: Color(0xffF799BB)),
                                ],
                              ),
                            
                            const SizedBox(height: 20),
                            Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  filterButton(scaleFactor, isMobile),
                                  if (!isMobile) ...[
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: searchBar(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(5),
                                          border: Border.all(color: const Color(0xffBCBCCB), width: 1),
                                        ),
                                        scaleFactor: scaleFactor,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 10),
                                  addButton(scaleFactor, isMobile, budget_index),
                                ],
                              ),
                            
                            const SizedBox(height: 20),

                            _buildContent(),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
//navbar navigator frontend
  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: _navItems.map((item) {
        bool isActive = budget_index == item['index'];
        return GestureDetector(
          onTap: () => setState(() => budget_index = item['index']),
          child: Container(
            width: 150 * scaleFactor,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 20 * scaleFactor,
              vertical: 8 * scaleFactor,
            ),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xffF799BB) : Colors.transparent,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            ),
            child: Text(
              item['title'],
              style: TextStyle(
                fontSize: isMobile ? 12 : 14 * scaleFactor,
                fontWeight: FontWeight.w500,
                color: isActive ? Colors.white : Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      }).toList(),
    );
  }
//frontend filter
  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterBudget>(
      selectedValue: selectedStatus,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'No Filter', value: filterBudget.noFilter),
        FilterOption(label: 'DP', value: filterBudget.DP),
        FilterOption(label: 'Paid', value: filterBudget.paid),
        FilterOption(label: 'Pending', value: filterBudget.pending),
      ],
      onChanged: (value) => setState(() => selectedStatus = value),
    );
  }
//frontend add button
  Widget addButton(double scale, bool isMobile, int budget_index) {
    final effectiveScale = isMobile ? 1.0 : scale;
    final isDetailsPage = budget_index == 0;

    return CustomButton(
      label: 'Add New',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        if (isDetailsPage) {
          showDialog(
            context: context,
            barrierDismissible: true,
            builder: (context) => addBudget(
              scaleFactor: scale,
              isMobile: isMobile,
              projectId: widget.projectId,
            ),
          );
        } else {
          showDialog(
            context: context,
            barrierDismissible: true,
            builder: (context) => addInvoice(
              scaleFactor: scale,
              isMobile: isMobile,
            ),
          );
        }
      },
      scale: effectiveScale,
      isMobile: isMobile,
    );
  }
}

//class untuk tampilin budget summary
class _budgetSummary extends StatelessWidget {
  final double scaleFactor;
  final bool isMobile;
  final double totalUsed;
  final double limit;
  final double percentage;
  final String projectId;

  const _budgetSummary({
    required this.scaleFactor,
    required this.isMobile,
    required this.totalUsed,
    required this.limit,
    required this.percentage,
    required this.projectId,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scaleFactor;
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Container(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Budget Summary',
                  style: TextStyle(
                    fontSize: 14 * effectiveScale,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => editBudgetLimit(
                      projectId: projectId,
                      currentLimit: limit,
                    ),
                  );
                },
                icon: FaIcon(FontAwesomeIcons.pencil, size: 14 * effectiveScale),
              )
            ],
          ),
          SizedBox(height: 20),
          
          Center(
            child: Column(
              children: [
                Text(
                  '${formatter.format(totalUsed)} / ${formatter.format(limit)} Used',
                  style: TextStyle(
                    fontSize: 20 * effectiveScale,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: percentage,
                    minHeight: 15 * effectiveScale,
                    backgroundColor: const Color(0xffEDEDED),
                    valueColor: AlwaysStoppedAnimation<Color>(
                       percentage > 1.0 ? Colors.red : const Color(0xff917492),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 60),
          Row(
            children: [
              Expanded(child: _buildDetailBox('99', 'Total estimasi', effectiveScale)),
              SizedBox(width: 10),
              Expanded(child: _buildDetailBox(formatter.format(totalUsed), 'Total pengeluaran', effectiveScale)),
              SizedBox(width: 10),
              Expanded(child: _buildDetailBox(formatter.format(limit - totalUsed), 'Sisa anggaran', effectiveScale)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailBox(String value, String label, double scale) {
    return Container(
      padding: EdgeInsets.all(10),
      height: 100 * scale,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: TextStyle(fontSize: 20 * scale, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
          SizedBox(height: 20),
          Text(label, style: TextStyle(fontSize: 10 * scale, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

//class untuk edit budget limit
class editBudgetLimit extends StatefulWidget {
  final String projectId;
  final double currentLimit;

  const editBudgetLimit({required this.projectId, required this.currentLimit});

  @override
  State<editBudgetLimit> createState() => _editBudgetLimitState();
}

class _editBudgetLimitState extends State<editBudgetLimit> {
  late TextEditingController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentLimit.toInt().toString());
  }
  //backend logic save budget limit 
  Future<void> _saveLimit() async {
    setState(() => _isLoading = true);
    try {
      String cleanString = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
      double newLimit = double.tryParse(cleanString) ?? 0;
      await Supabase.instance.client
          .from('projects')
          .update({'total_budget_limit': newLimit}).eq('id', widget.projectId);
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Budget Limit Updated!")));
      }
    } catch (e) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

//frontend budget limit
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child:
      Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: const Color(0xFFAAAAAA), borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Set Total Budget Limit", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(color: const Color(0xFFD9D9D9), borderRadius: BorderRadius.circular(8)),
              child: TextFormField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: "Enter new budget limit",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL", style: TextStyle(color: Colors.white))),
              ElevatedButton(onPressed: _isLoading ? null : _saveLimit, child: const Text("SAVE")),
            ])
          ],
        ),
      ),
    );
  }
}
//class untuk tampilin form add budget
class addBudget extends StatefulWidget {
  final double scaleFactor;
  final bool isMobile;
  final String projectId;

  const addBudget({
    super.key,
    required this.scaleFactor,
    required this.isMobile,
    required this.projectId,
  });

  @override
  State<addBudget> createState() => _addBudgetState();
}

class _addBudgetState extends State<addBudget> {
  Category _selectedCategory = Category.catering;
  budgetStatus _selectedBudgetStatus = budgetStatus.DP;
  //controllers untuk form input
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _itemName;
  late TextEditingController _estimatedCost;
  late TextEditingController _actualCost;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _itemName = TextEditingController();
    _estimatedCost = TextEditingController();
    _actualCost = TextEditingController();
  }

  @override
  void dispose() {
    _itemName.dispose();
    _estimatedCost.dispose();
    _actualCost.dispose();
    super.dispose();
  }
//backend logic save budget item
  Future<void> _saveBudgetItem() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('budgets').insert({
        'project_id': widget.projectId,
        'item_name': _itemName.text,
        'estimated_cost': double.tryParse(_estimatedCost.text) ?? 0,
        'actual_cost': double.tryParse(_actualCost.text) ?? 0,
        'description': getCategoryText(_selectedCategory),
        'status': getStatusText(_selectedBudgetStatus).toLowerCase(),
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
//dari sini frontend form add budget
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
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;
    final isMobile = widget.isMobile;

    return Dialog(
      insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: isMobile ? double.infinity : 600 * widget.scaleFactor,
        height: isMobile ? double.infinity : null,
        decoration: BoxDecoration(color: Colors.white, borderRadius: isMobile ? BorderRadius.zero : BorderRadius.circular(20)),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Text('Add New Budget', style: TextStyle(fontSize: 16 * effectiveScale, fontWeight: FontWeight.w600))),
                SizedBox(height: 30),
                _buildLabel('ITEM NAME', effectiveScale),
                _buildInput(_itemName, 'Enter item name', effectiveScale),
                SizedBox(height: 20),
                _buildLabel('ESTIMATED COST', effectiveScale),
                _buildInput(_estimatedCost, '0', effectiveScale, isNumber: true),
                SizedBox(height: 20),
                _buildLabel('ACTUAL COST', effectiveScale),
                _buildInput(_actualCost, '0', effectiveScale, isNumber: true),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _buildLabel('CATEGORY', effectiveScale),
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
                      _buildLabel('STATUS', effectiveScale),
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
                      padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * effectiveScale, horizontal: 16 * effectiveScale),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    ),
                    child: Text('CANCEL', style: TextStyle(fontSize: 12 * effectiveScale, color: Color(0xff5E5757))),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveBudgetItem,
                     style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xffE673B2),
                      padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * effectiveScale, horizontal: 16 * effectiveScale),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    ),
                     child: Text('SAVE', style: TextStyle(fontSize: 12 * effectiveScale, color: Colors.white)),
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

//class add invoice
class addInvoice extends StatefulWidget {
  final double scaleFactor;
  final bool isMobile;

  const addInvoice({
    super.key,
    required this.scaleFactor,
    required this.isMobile,
  });

  @override
  State<addInvoice> createState() => _addInvoiceState();
}

class _addInvoiceState extends State<addInvoice> {
  //controllers untuk form input
  late TextEditingController _recepient;
  late TextEditingController _invoiceNumber;
  late TextEditingController _amount;
  late TextEditingController _subtotal;
  late TextEditingController _tax;
  late TextEditingController _itemDescription;
  budgetStatus _invoiceStatus = budgetStatus.DP;

  @override
  void initState() {
    super.initState();
    _recepient = TextEditingController();
    _invoiceNumber = TextEditingController();
    _amount = TextEditingController();
    _subtotal = TextEditingController();
    _tax = TextEditingController();
    _itemDescription = TextEditingController();
  }

  @override
  void dispose() {
    _recepient.dispose();
    _invoiceNumber.dispose();
    _amount.dispose();
    _subtotal.dispose();
    _tax.dispose();
    _itemDescription.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;
    final isMobile = widget.isMobile;

    return Dialog(
      insetPadding: isMobile ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: isMobile ? double.infinity : 600 * widget.scaleFactor,
        height: isMobile ? double.infinity : null,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: isMobile ? BorderRadius.zero : BorderRadius.circular(20),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  'Create New Invoice',
                  style: TextStyle(fontSize: 16 * effectiveScale, color: Colors.black, fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(height: 30),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TO', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                      SizedBox(height: 5),
                      TextFormField(
                        controller: _recepient,
                        decoration: InputDecoration(
                          hintText: 'Enter recepient name',
                          hintStyle: TextStyle(fontSize: 14 * effectiveScale, color: Color(0xffCBC5CF)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                          filled: true,
                          fillColor: Color(0xffEFE8F3),
                        ),
                      ),
                      SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('DATE ISSUED', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              DateTimeFormField(
                                decoration: InputDecoration(
                                  filled: true, 
                                  fillColor: Color(0xffEFE8F3),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  suffixIcon: Icon(Icons.calendar_month_rounded, color: Color(0xffE673B2), size: 20 * effectiveScale),
                                ),
                                mode: DateTimeFieldPickerMode.date,
                                onChanged: (DateTime? date) {},
                              ),
                            ]),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('DUE DATE', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              DateTimeFormField(
                                decoration: InputDecoration(
                                  filled: true, 
                                  fillColor: Color(0xffEFE8F3),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                  suffixIcon: Icon(Icons.calendar_month_rounded, color: Color(0xffE673B2), size: 20 * effectiveScale),
                                ),
                                mode: DateTimeFieldPickerMode.date,
                                onChanged: (DateTime? date) {},
                              ),
                            ]),
                          ),
                        ],
                      ),
                      SizedBox(height: 20),

                      Text('INVOICE NUMBER', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                      SizedBox(height: 5),
                      TextFormField(
                        controller: _invoiceNumber,
                        decoration: InputDecoration(
                          hintText: 'Enter invoice number',
                          hintStyle: TextStyle(fontSize: 14 * effectiveScale, color: Color(0xffCBC5CF)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                          filled: true,
                          fillColor: Color(0xffEFE8F3),
                        ),
                      ),
                      SizedBox(height: 30),

                      Center(child: Text('Item Bills', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black, fontWeight: FontWeight.bold))),
                      SizedBox(height: 20),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('ITEM DESCRIPTION', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              TextFormField(
                                controller: _itemDescription,
                                decoration: InputDecoration(
                                  hintText: 'Enter description',
                                  filled: true, fillColor: Color(0xffEFE8F3),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                ),
                              ),
                            ]),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('AMOUNT', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              TextFormField(
                                controller: _amount,
                                decoration: InputDecoration(
                                  hintText: 'Enter amount',
                                  filled: true, fillColor: Color(0xffEFE8F3),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                ),
                              ),
                            ]),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('STATUS', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(color: Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<budgetStatus>(
                                    value: _invoiceStatus,
                                    isExpanded: true,
                                    items: budgetStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(getStatusText(s)))).toList(),
                                    onChanged: (v) => setState(() => _invoiceStatus = v!),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ],
                      ),
                      SizedBox(height: 30),

                      Row(
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('SUBTOTAL', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              TextFormField(controller: _subtotal, decoration: InputDecoration(filled: true, fillColor: Color(0xffEFE8F3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none))),
                            ]),
                          ),
                          SizedBox(width: 20),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('TAX %', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                              SizedBox(height: 5),
                              TextFormField(controller: _tax, decoration: InputDecoration(filled: true, fillColor: Color(0xffEFE8F3), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none))),
                            ]),
                          ),
                        ],
                      ),
                      SizedBox(height: 20),
                      
                      Text('FINAL TOTAL', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                      SizedBox(height: 5),
                      Container(
                        padding: EdgeInsets.all(14),
                        width: double.infinity,
                        decoration: BoxDecoration(color: Color(0xffEFE8F3), borderRadius: BorderRadius.circular(8)),
                        child: Text('Rp 0', style: TextStyle(fontSize: 14 * effectiveScale, color: Colors.black)),
                      ),
                      SizedBox(height: 30),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xffD5D4DF),
                              padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * effectiveScale, horizontal: 16 * effectiveScale),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                            ),
                            child: Text('CANCEL', style: TextStyle(fontSize: 12 * effectiveScale, color: Color(0xff5E5757))),
                          ),
                          SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: () {}, //nah ini logic save nya blm ada nnt tolong dibuat.
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xffE673B2),
                              padding: isMobile ? EdgeInsets.all(12) : EdgeInsets.symmetric(vertical: 20 * effectiveScale, horizontal: 16 * effectiveScale),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                            ),
                            child: Text('SAVE', style: TextStyle(fontSize: 12 * effectiveScale, color: Colors.white)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}