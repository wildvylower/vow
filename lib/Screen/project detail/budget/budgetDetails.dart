import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:vow_web/models/budgetTable.dart';
import 'package:vow_web/models/enumBudget.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class Budgets extends StatefulWidget {
  final String projectId;
  final String searchQuery;
  final filterBudget filter;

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

  // --- 1. State Stream ---
  Stream<List<Map<String, dynamic>>>? _budgetListStream;

  @override
  void initState() {
    super.initState();
    _initStream();
  }

  // --- 2. Fungsi Init Stream (Refresh) ---
  void _initStream() {
    setState(() {
      _budgetListStream = Supabase.instance.client
          .from('budgets')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId)
          .order('created_at');
    });
  }

  Future<void> _duplicateBudget(Map<String, dynamic> item) async {
    try {
      await Supabase.instance.client.from('budgets').insert({
        'project_id': widget.projectId,
        'item_name': "${item['item']} (Copy)",
        'description': "${item['item']} (Copy)",
        'estimated_cost': item['estimatedCost'],
        'actual_cost': item['actualCost'],
        'status': 'pending',
        'category': item['category'].toString().toUpperCase(),
      });

      // Refresh setelah duplicate
      _initStream();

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

      // Refresh setelah delete
      _initStream();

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
      // Status update biasanya otomatis via stream realtime,
      // tapi _initStream() menjamin konsistensi jika realtime lag.
      _initStream();
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return StreamBuilder(
      stream: _budgetListStream, // Menggunakan variabel stream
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

        // 2. Filter & Search
        List<Map<String, dynamic>> filteredList =
            processedList.where((item) {
              final nameMatches = item['item']
                  .toString()
                  .toLowerCase()
                  .contains(widget.searchQuery.toLowerCase());

              bool statusMatches = true;
              if (widget.filter != filterBudget.noFilter) {
                final itemStatus =
                    item['paymentStatus'].toString().toLowerCase();
                final filterStatus = widget.filter.name.toLowerCase();
                statusMatches = itemStatus == filterStatus;
              }
              return nameMatches && statusMatches;
            }).toList();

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
      onEdit: (item) async {
        // --- REVISI: Tunggu Dialog, lalu refresh ---
        final result = await showDialog(
          context: context,
          builder:
              (context) => EditBudgetDialog(
                scale: scale,
                isMobile: isMobile,
                budgetItem: {
                  'id': item['id'],
                  'item_name': item['item'],
                  'estimated_cost': item['estimatedCost'],
                  'actual_cost': item['actualCost'],
                  'category': item['category'],
                  'status': item['paymentStatus'],
                },
              ),
        );
        if (result == true) {
          _initStream();
        }
      },
      onDuplicate: (item) => _duplicateBudget(item),
      onDelete: (item) {
        showDialog(
          context: context,
          builder:
              (context) => DeleteBudgetDialog(
                scale: scale,
                isMobile: isMobile,
                itemName: item['item'],
                onConfirm: () => _deleteBudget(item['id']),
              ),
        );
      },
      onStatusChange: (item, newStatus) => _updateStatus(item['id'], newStatus),
    );

    final columnModel = getColumnList(context, scale);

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

// --- DELETE BUDGET ---
class DeleteBudgetDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final String itemName;
  final VoidCallback onConfirm;

  const DeleteBudgetDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.itemName,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: isMobile ? double.infinity : 400 * scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                "Delete Item?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16 * effectiveScale,
                ),
              ),
            ),
            SizedBox(height: 30),
            RichText(
              text: TextSpan(
                style: GoogleFonts.montserrat(
                  fontSize: 14 * effectiveScale,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(text: "Are you sure you want to delete '"),
                  TextSpan(
                    text: itemName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: "'?"),
                ],
              ),
            ),
            SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "CANCEL",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12 * effectiveScale,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    onConfirm();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffDE6060),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "DELETE",
                    style: GoogleFonts.montserrat(
                      fontWeight: FontWeight.bold,
                      fontSize: 12 * effectiveScale,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// --- 1. CLASS ADD BUDGET DIALOG ---
// --- 1. CLASS ADD BUDGET DIALOG ---
class AddBudgetDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;

  const AddBudgetDialog({
    super.key,
    required this.scale,
    required this.isMobile,
  });

  @override
  State<AddBudgetDialog> createState() => _AddBudgetDialogState();
}

class _AddBudgetDialogState extends State<AddBudgetDialog> {
  Category _selectedCategory = Category.others;
  budgetStatus _selectedBudgetStatus = budgetStatus.pending;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _itemName;
  late TextEditingController _estimatedCost;
  late TextEditingController _actualCost;

  @override
  void initState() {
    super.initState();
    _itemName = TextEditingController();
    // REVISI 1: Jangan diisi '0' (biarkan kosong agar hint muncul)
    _estimatedCost = TextEditingController();
    _actualCost = TextEditingController();
  }

  // REVISI 2: Getter untuk mengecek apakah form valid (semua terisi)
  bool get _isFormValid =>
      _itemName.text.isNotEmpty &&
      _estimatedCost.text.isNotEmpty &&
      _actualCost.text.isNotEmpty;

  @override
  void dispose() {
    _itemName.dispose();
    _estimatedCost.dispose();
    _actualCost.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final data = {
      'item_name': _itemName.text,
      'estimated_cost': double.parse(
        _estimatedCost.text.replaceAll(RegExp(r'[^0-9]'), ''),
      ),
      'actual_cost': double.parse(
        _actualCost.text.replaceAll(RegExp(r'[^0-9]'), ''),
      ),
      'description': _itemName.text,
      'category':
          getCategoryDBValue(_selectedCategory).toString().toUpperCase(),
      'status': _selectedBudgetStatus.name.toLowerCase(),
    };

    Navigator.pop(context, data);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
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
                    'Add New Budget',
                    style: TextStyle(
                      fontSize: 16 * widget.scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 30),

                // --- ITEM NAME ---
                _buildLabel('ITEM NAME', widget.scale),
                TextFormField(
                  controller: _itemName,
                  // REVISI 3: Trigger setState saat mengetik agar tombol Save update
                  onChanged: (_) => setState(() {}),
                  decoration: _inputDeco('Enter item name', widget.scale),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                SizedBox(height: 20),

                Row(
                  children: [
                    // --- ESTIMATED COST ---
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('ESTIMATED COST', widget.scale),
                          TextFormField(
                            controller: _estimatedCost,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            // REVISI 3: Trigger setState
                            onChanged: (_) => setState(() {}),
                            // Hint text ditampilkan sebagai '0' atau 'Rp 0'
                            decoration: _inputDeco('0', widget.scale),
                            validator: (v) => v!.isEmpty ? 'Required' : null,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 20),

                    // --- ACTUAL COST ---
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('ACTUAL COST', widget.scale),
                          TextFormField(
                            controller: _actualCost,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            // REVISI 3: Trigger setState
                            onChanged: (_) => setState(() {}),
                            decoration: _inputDeco('0', widget.scale),
                            validator: (v) => v!.isEmpty ? 'Required' : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),

                Row(
                  children: [
                    // --- CATEGORY ---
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
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                items:
                                    Category.values
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(getCategoryUIText(c)),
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

                    // --- STATUS ---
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
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(8),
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

                // --- BUTTONS ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'CANCEL',
                        style: TextStyle(
                          color: const Color(0xff5E5757),
                          fontWeight: FontWeight.bold,
                          fontSize: 12 * widget.scale,
                        ),
                      ),
                    ),
                    SizedBox(width: 10),

                    // REVISI 4: Tombol Save logic (Disabled jika form tidak valid)
                    ElevatedButton(
                      onPressed: _isFormValid ? _submit : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffE673B2),
                        // Warna saat disabled
                        disabledBackgroundColor: const Color(
                          0xffE673B2,
                        ).withValues(alpha: 0.5),
                        disabledForegroundColor: Colors.white.withValues(
                          alpha: 0.7,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'SAVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12 * widget.scale,
                        ),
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

// --- 2. CLASS EDIT BUDGET DIALOG ---
class EditBudgetDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic> budgetItem;

  const EditBudgetDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.budgetItem,
  });

  @override
  State<EditBudgetDialog> createState() => _EditBudgetDialogState();
}

class _EditBudgetDialogState extends State<EditBudgetDialog> {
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
    _estimatedCost = TextEditingController(
      text: widget.budgetItem['estimated_cost'].toString(),
    );
    _actualCost = TextEditingController(
      text: widget.budgetItem['actual_cost'].toString(),
    );

    // REVISI: Handle Category (Pastikan case-insensitive matching)
    String dbCat = (widget.budgetItem['category'] ?? '').toString();
    try {
      _selectedCategory = Category.values.firstWhere(
        (e) =>
            getCategoryDBValue(e).toString().toUpperCase() ==
            dbCat.toUpperCase(),
        orElse: () => Category.others,
      );
    } catch (e) {
      _selectedCategory = Category.others;
    }

    final String dbStat =
        (widget.budgetItem['status'] ?? '').toString().toLowerCase();
    _selectedBudgetStatus = budgetStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == dbStat,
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
        // PERBAIKAN: Category UPPERCASE
        'category':
            getCategoryDBValue(_selectedCategory).toString().toUpperCase(),
        // PERBAIKAN: Status lowercase
        'status': _selectedBudgetStatus.name.toLowerCase(),
      };

      await Supabase.instance.client
          .from('budgets')
          .update(data)
          .eq('id', widget.budgetItem['id']);

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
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
                    'Edit Budget',
                    style: TextStyle(
                      fontSize: 16 * widget.scale,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(height: 30),
                _buildLabel('ITEM NAME', widget.scale),
                TextFormField(
                  controller: _itemName,
                  decoration: _inputDeco('Enter item name', widget.scale),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('ESTIMATED COST', widget.scale),
                          TextFormField(
                            controller: _estimatedCost,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _inputDeco('0', widget.scale),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('ACTUAL COST', widget.scale),
                          TextFormField(
                            controller: _actualCost,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _inputDeco('0', widget.scale),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                items:
                                    Category.values
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(getCategoryUIText(c)),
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
                                dropdownColor: Colors.white,
                                borderRadius: BorderRadius.circular(8),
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

Widget _buildLabel(String text, double scale) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14 * scale,
        fontWeight: FontWeight.w500,
        color: Colors.black,
      ),
    ),
  );
}

InputDecoration _inputDeco(String hint, double scale) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(fontSize: 14 * scale, color: const Color(0xffCBC5CF)),
    filled: true,
    fillColor: const Color(0xffEFE8F3),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
  );
}
