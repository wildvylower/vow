import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:vow_web/models/enumBudget.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class Budgets extends StatefulWidget {
  final String projectId;
  final String searchQuery; // Parameter Baru
  final filterBudget filter; // Parameter Baru

  const Budgets({
    super.key,
    required this.projectId,
    required this.searchQuery,
    required this.filter,
  });

  @override
  State<Budgets> createState() => BudgetsState();
}

class BudgetsState extends State<Budgets> {
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  Future<void> _duplicateBudget(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.from('budgets').insert({
        'project_id': widget.projectId,
        'item_name': "${item['item']} (Copy)",
        'description': item['category'],
        'estimated_cost': item['estimatedCost'],
        'actual_cost': item['actualCost'],
        'status': 'pending',
      });
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Item duplicated!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _deleteBudget(String id) async {
    try {
      await Supabase.instance.client.from('budgets').delete().eq('id', id);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Item deleted!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      await Supabase.instance.client
          .from('budgets')
          .update({'status': newStatus.toLowerCase()})
          .eq('id', id);
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return StreamBuilder(
      stream: Supabase.instance.client
          .from('budgets')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId)
          .order('created_at'),
      builder: (context, snapshotBudgets) {
        List<Map<String, dynamic>> rawList = [];
        if (snapshotBudgets.hasData) {
          rawList = snapshotBudgets.data!;
        }

        // 1. Mapping Data
        var processedList =
            rawList.map((item) {
              return {
                'id': item['id'],
                'item': item['item_name'] ?? '-',
                'category': item['category'] ?? item['description'] ?? '-',
                'estimatedCost': item['estimated_cost'] ?? 0,
                'actualCost': item['actual_cost'] ?? 0,
                'paymentStatus': item['status'] ?? 'pending',
              };
            }).toList();

        // 2. Filter & Search (Menggunakan Parameter dari Parent)
        List<Map<String, dynamic>> filteredList =
            processedList.where((item) {
              // Logic Search
              final nameMatches = item['item']
                  .toString()
                  .toLowerCase()
                  .contains(widget.searchQuery.toLowerCase());

              // Logic Filter
              bool statusMatches = true;
              if (widget.filter != filterBudget.noFilter) {
                final itemStatus =
                    item['paymentStatus'].toString().toLowerCase();
                final filterStatus = widget.filter.name.toLowerCase();
                statusMatches = itemStatus == filterStatus;
              }
              return nameMatches && statusMatches;
            }).toList();

        // 3. Render Tabel Saja (Tanpa Header lagi)
        return SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return Container(
                height: 600 * scaleFactor,
                child: BudgetTable(scaleFactor, isMobile, filteredList),
              );
            },
          ),
        );
      },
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
      budgetData: data,
      onEdit: (item) {
        // Gunakan EditBudgets dari budgetNavigator.dart (karena kita hapus dari sini agar tidak duplikat)
        // TAPI karena class EditBudgets ada di budgetNavigator, kita perlu import atau copy class EditBudgets ke file terpisah agar bisa dipakai 2 file.
        // KARENA ANDA MINTA EDIT 2 FILE SAJA, saya asumsikan EditBudgets TETAP ADA DI SINI.
        // JADI SAYA AKAN MENYERTAKAN CLASS EditBudgets DI BAWAH INI.
        showDialog(
          context: context,
          builder:
              (context) => EditBudgets(
                scale: scale,
                isMobile: isMobile,
                budgetItem: {
                  'id': item['id'],
                  'item_name': item['item'],
                  'estimated_cost': item['estimatedCost'],
                  'actual_cost': item['actualCost'],
                  'description': item['category'],
                  'status': item['paymentStatus'],
                },
              ),
        );
      },
      onDuplicate: (item) => _duplicateBudget(item),
      onDelete: (item) {
        showDialog(
          context: context,
          builder:
              (ctx) => AlertDialog(
                title: const Text("Delete Item?"),
                content: Text(
                  "Are you sure you want to delete '${item['item']}'?",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel"),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _deleteBudget(item['id']);
                    },
                    child: const Text(
                      "Delete",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
        );
      },
      onStatusChange: (item, newStatus) => _updateStatus(item['id'], newStatus),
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

// CLASS EDIT BUDGETS (DIPERLUKAN DI SINI UNTUK FUNGSI EDIT)
class EditBudgets extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic> budgetItem;

  const EditBudgets({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.budgetItem,
  });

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
  bool get isEditMode => widget.budgetItem['id'] != null;

  @override
  void initState() {
    super.initState();
    _itemName = TextEditingController(text: widget.budgetItem['item_name']);
    _estimatedCost = TextEditingController(
      text: widget.budgetItem['estimated_cost'].toString(),
    );
    _actualCost = TextEditingController(
      text: widget.budgetItem['actual_cost'].toString(),
    );

    final String dbCat =
        (widget.budgetItem['description'] ?? '').toString().toUpperCase();
    _selectedCategory = Category.values.firstWhere(
      (e) => e.name.toUpperCase() == dbCat,
      orElse: () => Category.others,
    );
    final String dbStat =
        (widget.budgetItem['status'] ?? '').toString().toLowerCase();
    _selectedBudgetStatus = budgetStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == dbStat,
      orElse: () => budgetStatus.pending,
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final data = {
        'item_name': _itemName.text,
        'estimated_cost': double.parse(
          _estimatedCost.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ),
        'actual_cost': double.parse(
          _actualCost.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ),
        'description': getCategoryText(_selectedCategory),
        'category': getCategoryText(_selectedCategory),
        'status': _selectedBudgetStatus.name.toLowerCase(),
      };

      if (isEditMode) {
        await Supabase.instance.client
            .from('budgets')
            .update(data)
            .eq('id', widget.budgetItem['id']);
      } else {
        // Return data ke parent jika mode Add (karena parent punya project_id)
        Navigator.pop(context, data);
        return;
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ... (Build method sama seperti sebelumnya, saya persingkat untuk hemat ruang tapi fungsinya sama)
  Widget _buildLabel(String text, double scale) => Padding(
    padding: const EdgeInsets.only(bottom: 8.0),
    child: Text(
      text,
      style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.w500),
    ),
  );
  Widget _buildInput(
    TextEditingController c,
    String h,
    double s, {
    bool isNumber = false,
  }) => TextFormField(
    controller: c,
    keyboardType: isNumber ? TextInputType.number : TextInputType.text,
    inputFormatters: isNumber ? [FilteringTextInputFormatter.digitsOnly] : null,
    decoration: InputDecoration(
      hintText: h,
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    ),
    validator: (v) => v!.isEmpty ? 'Required' : null,
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * widget.scale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Text(
                    isEditMode ? 'Edit Budget' : 'Add Budget',
                    style: TextStyle(
                      fontSize: 16 * widget.scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 30),
                _buildLabel('ITEM NAME', widget.scale),
                _buildInput(_itemName, 'Enter name', widget.scale),
                SizedBox(height: 20),
                _buildLabel('ESTIMATED COST', widget.scale),
                _buildInput(_estimatedCost, '0', widget.scale, isNumber: true),
                SizedBox(height: 20),
                _buildLabel('ACTUAL COST', widget.scale),
                _buildInput(_actualCost, '0', widget.scale, isNumber: true),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('CATEGORY', widget.scale),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xffEFE8F3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Category>(
                                value: _selectedCategory,
                                isExpanded: true,
                                items:
                                    Category.values
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(getCategoryText(c)),
                                          ),
                                        )
                                        .toList(),
                                onChanged:
                                    (v) =>
                                        setState(() => _selectedCategory = v!),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('STATUS', widget.scale),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xffEFE8F3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<budgetStatus>(
                                value: _selectedBudgetStatus,
                                isExpanded: true,
                                items:
                                    budgetStatus.values
                                        .map(
                                          (s) => DropdownMenuItem(
                                            value: s,
                                            child: Text(getStatusText(s)),
                                          ),
                                        )
                                        .toList(),
                                onChanged:
                                    (v) => setState(
                                      () => _selectedBudgetStatus = v!,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffD5D4DF),
                          padding:
                              widget.isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
                                    vertical: 20 * widget.scale,
                                    horizontal: 16 * widget.scale,
                                  ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ), 
                      child: const Text(
                        'CANCEL',
                        style: TextStyle(color: Color(0xff5E5757)),
                      ),
                    ),
                    SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffE673B2),
                          padding:
                              widget.isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
                                    vertical: 20 * widget.scale,
                                    horizontal: 16 * widget.scale,
                                  ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      child: const Text(
                        'SAVE',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
