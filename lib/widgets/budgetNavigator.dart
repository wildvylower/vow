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
  String searchQuery = ""; // Tambahan state untuk Search

  int budget_index = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Details', 'index': 0},
    {'title': 'Invoice', 'index': 1},
  ];

  // Build content dan kirim parameter filter/search ke halaman anak
  Widget _buildContent() {
    switch (budget_index) {
      case 0:
        return Budgets(
          projectId: widget.projectId,
          searchQuery: searchQuery,
          filter: selectedStatus,
        );
      case 1:
        return Invoices(
          projectId: widget.projectId,
          searchQuery: searchQuery,
          filter:
              selectedStatus, // Mengirim filter yang sama (bisa disesuaikan jika invoice butuh enum beda)
        );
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
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              // 1. Stream Projects (Untuk Limit)
              return StreamBuilder(
                stream: Supabase.instance.client
                    .from('projects')
                    .stream(primaryKey: ['id'])
                    .eq('id', widget.projectId),
                builder: (context, snapshotProject) {
                  double limit = 0;
                  if (snapshotProject.hasData &&
                      snapshotProject.data!.isNotEmpty) {
                    limit =
                        (snapshotProject.data!.first['total_budget_limit'] ?? 0)
                            .toDouble();
                  }

                  // 2. Stream Budgets (Untuk Kalkulasi Summary)
                  return StreamBuilder(
                    stream: Supabase.instance.client
                        .from('budgets')
                        .stream(primaryKey: ['id'])
                        .eq('project_id', widget.projectId),
                    builder: (context, snapshotBudgets) {
                      double totalUsed = 0;
                      double totalPaid = 0;

                      if (snapshotBudgets.hasData) {
                        final budgetList = snapshotBudgets.data!;
                        for (var budget in budgetList) {
                          double cost = (budget['actual_cost'] ?? 0).toDouble();
                          totalUsed += cost;

                          // Hitung Paid Amount
                          String status =
                              (budget['status'] ?? '').toString().toLowerCase();
                          if (status == 'paid') {
                            totalPaid += cost;
                          }
                        }
                      }

                      double percentage =
                          limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0);

                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // SUMMARY CARDS
                            _budgetSummary(
                              scaleFactor: scaleFactor,
                              isMobile: isMobile,
                              totalUsed: totalUsed,
                              totalPaid: totalPaid, // Pass Paid Amount
                              limit: limit,
                              percentage: percentage,
                              projectId: widget.projectId,
                            ),
                            const SizedBox(height: 30),

                            // TAB NAVIGATOR
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildNavbarRow(scaleFactor, isMobile),
                                const Divider(
                                  thickness: 3,
                                  height: 0,
                                  color: Color(0xffF799BB),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // SEARCH, FILTER, ADD BAR
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Filter Dropdown
                                filterButton(scaleFactor, isMobile),

                                if (!isMobile) ...[
                                  const SizedBox(width: 10),
                                  // Search Bar
                                  Expanded(
                                    child: searchBar(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(5),
                                        border: Border.all(
                                          color: const Color(0xffBCBCCB),
                                          width: 1,
                                        ),
                                      ),
                                      scaleFactor: scaleFactor,
                                      // Update state search query saat mengetik
                                      onChanged: (value) {
                                        setState(() {
                                          searchQuery = value;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 10),
                                // Add Button
                                addButton(scaleFactor, isMobile, budget_index),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // CONTENT (Details Table / Invoice)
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

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children:
          _navItems.map((item) {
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
                  color:
                      isActive ? const Color(0xffF799BB) : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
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

  Widget addButton(double scale, bool isMobile, int budget_index) {
    final effectiveScale = isMobile ? 1.0 : scale;
    final isDetailsPage = budget_index == 0;

    return CustomButton(
      label: 'Add New',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        if (isDetailsPage) {
          // PANGGIL AddBudgetDialog (bukan EditBudgets)
          showDialog(
            context: context,
            builder:
                (context) => AddBudgetDialog(scale: scale, isMobile: isMobile),
          ).then((result) async {
            // Handle Result dari Add Budget Dialog (Insert)
            if (result != null && result is Map) {
              try {
                await Supabase.instance.client.from('budgets').insert({
                  ...result,
                  'project_id': widget.projectId,
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Item added successfully!")),
                );
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("Error: $e")));
              }
            }
          });
        } else {
          showDialog(
            context: context,
            builder:
                (context) => addInvoice(
                  scaleFactor: scale,
                  isMobile: isMobile,
                  projectId: widget.projectId,
                ),
          );
        }
      },
      scale: effectiveScale,
      isMobile: isMobile,
    );
  }
}

// --- WIDGET SUMMARY CARDS (4 KARTU) ---
class _budgetSummary extends StatelessWidget {
  final double scaleFactor;
  final bool isMobile;
  final double totalUsed; // Actual
  final double totalPaid; // Paid Amount
  final double limit; // Estimated
  final double percentage;
  final String projectId;

  const _budgetSummary({
    required this.scaleFactor,
    required this.isMobile,
    required this.totalUsed,
    required this.totalPaid,
    required this.limit,
    required this.percentage,
    required this.projectId,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scaleFactor;
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    final remaining = limit - totalUsed;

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
                    builder:
                        (context) => editBudgetLimit(
                          projectId: projectId,
                          currentLimit: limit,
                        ),
                  );
                },
                icon: FaIcon(
                  FontAwesomeIcons.pencil,
                  size: 14 * effectiveScale,
                ),
              ),
            ],
          ),
          SizedBox(height: 20),

          // Progress Bar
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
                      percentage > 1.0 ? Colors.red : const Color(0xffE673B2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 60),

          // 4 KARTU SUMMARY (Sesuai Request)
          Row(
            children: [
              Expanded(
                child: _buildDetailBox(
                  formatter.format(limit),
                  'Total Estimated',
                  effectiveScale,
                  Colors.blue,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(totalUsed),
                  'Total Actual',
                  effectiveScale,
                  Colors.orange,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(totalPaid),
                  'Paid Amount',
                  effectiveScale,
                  Colors.green,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(remaining),
                  'Remaining Budget',
                  effectiveScale,
                  remaining >= 0 ? Colors.teal : Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailBox(
    String value,
    String label,
    double scale,
    Color borderColor,
  ) {
    return Container(
      padding: EdgeInsets.all(10),
      height: 100 * scale,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border(left: BorderSide(color: borderColor, width: 4)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 16 * scale, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(fontSize: 10 * scale, color: Colors.grey[700]),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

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
    _controller = TextEditingController(
      text: widget.currentLimit.toInt().toString(),
    );
  }

  Future<void> _saveLimit() async {
    setState(() => _isLoading = true);
    try {
      String cleanString = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
      double newLimit = double.tryParse(cleanString) ?? 0;
      await Supabase.instance.client
          .from('projects')
          .update({'total_budget_limit': newLimit})
          .eq('id', widget.projectId);
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Budget Limit Updated!")));
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20), // Konsisten radius modal
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- HEADER ---
            const Text(
              "Set Total Budget Limit",
              style: TextStyle(
                color: Colors.black, // Ubah ke hitam agar terbaca
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 30),

            // --- INPUT FIELD ---
            Container(
              decoration: BoxDecoration(
                color: const Color(0xffEFE8F3), // Warna input konsisten
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextFormField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: "Enter new budget limit",
                  hintStyle: TextStyle(color: Color(0xffCBC5CF)),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // --- BUTTONS ---
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // TOMBOL CANCEL
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF), // Abu-abu
                    foregroundColor: const Color(0xff5E5757), // Teks Abu tua
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5), // Radius kotak 5
                    ),
                  ),
                  child: const Text(
                    "CANCEL",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 10),

                // TOMBOL SAVE
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveLimit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2), // Pink Vow
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5), // Radius kotak 5
                    ),
                  ),
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                          : const Text(
                            "SAVE",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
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

// --- ADD INVOICE DIALOG ---
class addInvoice extends StatefulWidget {
  final double scaleFactor;
  final bool isMobile;
  final String projectId;

  const addInvoice({
    super.key,
    required this.scaleFactor,
    required this.isMobile,
    required this.projectId,
  });

  @override
  State<addInvoice> createState() => _addInvoiceState();
}

class _addInvoiceState extends State<addInvoice> {
  // Controllers
  late TextEditingController _invoiceNumber;
  late TextEditingController _itemName;
  late TextEditingController _itemDescription;
  late TextEditingController _quantity;
  late TextEditingController _price;
  late TextEditingController _discount; // %
  late TextEditingController _taxRate; // %

  // Status & Dates
  budgetStatus _invoiceStatus = budgetStatus.DP;
  DateTime? _issueDate;
  DateTime? _dueDate;
  bool _isSaving = false;

  // Calculated Values (Untuk Display & Simpan)
  double _subtotalVal = 0;
  double _taxVal = 0;
  double _totalVal = 0;

  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _invoiceNumber = TextEditingController();
    _itemName = TextEditingController();
    _itemDescription = TextEditingController();

    _quantity = TextEditingController(text: '1');
    _price = TextEditingController(text: '0');
    _discount = TextEditingController(text: '0');
    _taxRate = TextEditingController(
      text: '0',
    ); // Default pajak 0, bisa diubah misal 11

    // Add Listeners for Auto Calculation
    _quantity.addListener(_calculateTotal);
    _price.addListener(_calculateTotal);
    _discount.addListener(_calculateTotal);
    _taxRate.addListener(_calculateTotal);
  }

  @override
  void dispose() {
    _invoiceNumber.dispose();
    _itemName.dispose();
    _itemDescription.dispose();
    _quantity.dispose();
    _price.dispose();
    _discount.dispose();
    _taxRate.dispose();
    super.dispose();
  }

  void _calculateTotal() {
    double qty = double.tryParse(_quantity.text) ?? 0;
    double price =
        double.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    double discPercent = double.tryParse(_discount.text) ?? 0;
    double taxPercent = double.tryParse(_taxRate.text) ?? 0;

    // 1. Hitung Subtotal
    double sub = qty * price;

    // 2. Hitung Diskon (Nominal)
    double discAmount = sub * (discPercent / 100);

    // 3. Hitung Dasar Pengenaan Pajak (Subtotal - Diskon)
    double taxable = sub - discAmount;

    // 4. Hitung Pajak
    double tax = taxable * (taxPercent / 100);

    // 5. Hitung Total Akhir
    double total = taxable + tax;

    setState(() {
      _subtotalVal = sub;
      _taxVal = tax;
      _totalVal = total;
    });
  }

  Future<void> _saveInvoice() async {
    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('invoices').insert({
        'project_id': widget.projectId,
        'invoice_number': _invoiceNumber.text,
        'issue_date': _issueDate?.toIso8601String(),
        'due_date': _dueDate?.toIso8601String(),
        'status': _invoiceStatus.name.toLowerCase(),

        // New Fields
        'item_name': _itemName.text,
        'item_description': _itemDescription.text,
        'quantity': int.tryParse(_quantity.text) ?? 1,
        'price':
            double.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        'subtotal': _subtotalVal,
        'discount': double.tryParse(_discount.text) ?? 0,
        'tax_rate': double.tryParse(_taxRate.text) ?? 0,
        'tax_amount': _taxVal,
        'total_amount': _totalVal, // Final Total
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Invoice Created!")));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;
    final isMobile = widget.isMobile;

    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: isMobile ? double.infinity : 600 * widget.scaleFactor,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              isMobile ? BorderRadius.zero : BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER ---
              Center(
                child: Text(
                  'Create New Invoice',
                  style: TextStyle(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ),
              SizedBox(height: 30),

              // --- 1. INVOICE NUMBER ---
              _buildLabel('INVOICE NUMBER', effectiveScale),
              TextFormField(
                controller: _invoiceNumber,
                decoration: _inputDecoration('INV-001', effectiveScale),
              ),
              SizedBox(height: 20),

              // --- 2. ISSUE DATE ---
              _buildLabel('ISSUE DATE', effectiveScale),
              DateTimeFormField(
                decoration: _inputDecoration(
                  'Select Issue Date',
                  effectiveScale,
                  icon: Icons.calendar_month_rounded,
                ),
                mode: DateTimeFieldPickerMode.date,
                onChanged: (dt) => _issueDate = dt,
              ),
              SizedBox(height: 20),

              // --- 3. DUE DATE ---
              _buildLabel('DUE DATE', effectiveScale),
              DateTimeFormField(
                decoration: _inputDecoration(
                  'Select Due Date',
                  effectiveScale,
                  icon: Icons.calendar_month_rounded,
                ),
                mode: DateTimeFieldPickerMode.date,
                onChanged: (dt) => _dueDate = dt,
              ),
              SizedBox(height: 20),

              // --- 4. ITEM NAME ---
              _buildLabel('ITEM NAME', effectiveScale),
              TextFormField(
                controller: _itemName,
                decoration: _inputDecoration(
                  'e.g., Wedding Package',
                  effectiveScale,
                ),
              ),
              SizedBox(height: 20),

              // --- 5. ITEM DESCRIPTION ---
              _buildLabel('ITEM DESCRIPTION', effectiveScale),
              TextFormField(
                controller: _itemDescription,
                maxLines: 3,
                decoration: _inputDecoration(
                  'Describe the services...',
                  effectiveScale,
                ),
              ),
              SizedBox(height: 20),

              // --- 6 & 7. QUANTITY & PRICE (Row) ---
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('QUANTITY', effectiveScale),
                        TextFormField(
                          controller: _quantity,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('1', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('PRICE', effectiveScale),
                        TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('0', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // --- 8. SUBTOTAL (Read Only, Auto Calculated) ---
              _buildLabel('SUBTOTAL (Auto)', effectiveScale),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.grey[200], // Beda warna agar terlihat read-only
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  currencyFormat.format(_subtotalVal),
                  style: TextStyle(
                    fontSize: 14 * effectiveScale,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              SizedBox(height: 20),

              // --- 9. DISCOUNT (%) ---
              _buildLabel('DISCOUNT (%)', effectiveScale),
              TextFormField(
                controller: _discount,
                keyboardType: TextInputType.number,
                decoration: _inputDecoration(
                  '0',
                  effectiveScale,
                  icon: FontAwesomeIcons.percent,
                ),
              ),

              SizedBox(height: 30),
              Divider(thickness: 1, color: Colors.grey[300]),
              SizedBox(height: 20),

              // --- FINAL CALCULATION SECTION (Tampilan Bawah) ---
              Text(
                "PAYMENT DETAILS",
                style: TextStyle(
                  fontSize: 14 * effectiveScale,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              SizedBox(height: 10),

              // TAX RATE
              Row(
                children: [
                  Expanded(child: _buildLabel('TAX RATE (%)', effectiveScale)),
                  SizedBox(width: 10),
                  Expanded(child: _buildLabel('STATUS', effectiveScale)),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _taxRate,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration(
                        '0',
                        effectiveScale,
                        icon: FontAwesomeIcons.percent,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xffEFE8F3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<budgetStatus>(
                          value: _invoiceStatus,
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
                          onChanged: (v) => setState(() => _invoiceStatus = v!),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // TAX AMOUNT & TOTAL (Read Only)
              _buildSummaryRow(
                'Subtotal',
                currencyFormat.format(_subtotalVal),
                effectiveScale,
              ),
              _buildSummaryRow(
                'Discount',
                '- ${currencyFormat.format(_subtotalVal * ((double.tryParse(_discount.text) ?? 0) / 100))}',
                effectiveScale,
                color: Colors.red,
              ),
              _buildSummaryRow(
                'Tax (${_taxRate.text}%)',
                currencyFormat.format(_taxVal),
                effectiveScale,
              ),
              SizedBox(height: 10),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color(0xffE673B2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL',
                      style: TextStyle(
                        fontSize: 16 * effectiveScale,
                        fontWeight: FontWeight.bold,
                        color: Color(0xffE673B2),
                      ),
                    ),
                    Text(
                      currencyFormat.format(_totalVal),
                      style: TextStyle(
                        fontSize: 18 * effectiveScale,
                        fontWeight: FontWeight.bold,
                        color: Color(0xffE673B2),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 30),

              // --- ACTIONS ---
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        foregroundColor: const Color(0xff5E5757),
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 24,
                          vertical: isMobile ? 12 : 20 * effectiveScale,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child: Text(
                        "CANCEL",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12 * effectiveScale,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveInvoice,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffE673B2),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 24,
                          vertical: isMobile ? 12 : 20 * effectiveScale,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child:
                          _isSaving
                              ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                "CREATE INVOICE",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12 * effectiveScale,
                                ),
                              ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---
  Widget _buildLabel(String text, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: TextStyle(fontSize: 14 * scale, color: Colors.black),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value,
    double scale, {
    Color color = Colors.black,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14 * scale, color: Colors.grey[600]),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14 * scale,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    String hint,
    double scale, {
    IconData? icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 14 * scale,
        color: const Color(0xffCBC5CF),
      ),
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      suffixIcon:
          icon != null
              ? Icon(icon, color: const Color(0xffE673B2), size: 16 * scale)
              : null, // Icon kecil di kanan
    );
  }
}
