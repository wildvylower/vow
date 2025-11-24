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
          searchQuery: searchQuery, // Kirim search query
          filter: selectedStatus, // Kirim filter status
        );
      case 1:
        return const invoices(); // Invoice bisa disesuaikan nanti jika butuh filter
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
          showDialog(
            context: context,
            builder:
                (context) => EditBudgets(
                  scale: scale,
                  isMobile: isMobile,
                  // Mode Add: Data kosong
                  budgetItem: {
                    'id': null,
                    'item_name': '',
                    'estimated_cost': 0,
                    'actual_cost': 0,
                    'description': 'OTHERS',
                    'status': 'pending',
                  },
                ),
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
                  projectId: widget.projectId, // Pass project ID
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
                      percentage > 1.0 ? Colors.red : const Color(0xff917492),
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
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFFAAAAAA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Set Total Budget Limit",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFD9D9D9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextFormField(
                controller: _controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: "Enter new budget limit",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "CANCEL",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveLimit,
                  child: const Text("SAVE"),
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
  final String projectId; // NEW

  const addInvoice({
    super.key,
    required this.scaleFactor,
    required this.isMobile,
    required this.projectId, // NEW
  });

  @override
  State<addInvoice> createState() => _addInvoiceState();
}

class _addInvoiceState extends State<addInvoice> {
  late TextEditingController _invoiceNumber;
  late TextEditingController _amount;
  budgetStatus _invoiceStatus = budgetStatus.DP;
  DateTime? _issueDate;
  DateTime? _dueDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _invoiceNumber = TextEditingController();
    _amount = TextEditingController();
  }

  @override
  void dispose() {
    _invoiceNumber.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _saveInvoice() async {
    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('invoices').insert({
        'project_id': widget.projectId,
        'invoice_number': _invoiceNumber.text,
        'total_amount': double.tryParse(_amount.text) ?? 0,
        'status': _invoiceStatus.name.toLowerCase(),
        'issue_date': _issueDate?.toIso8601String(),
        'due_date': _dueDate?.toIso8601String(),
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
              Center(
                child: Text(
                  'Create New Invoice',
                  style: TextStyle(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              // INVOICE NUMBER
              Text(
                'INVOICE NUMBER',
                style: TextStyle(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _invoiceNumber,
                decoration: InputDecoration(
                  hintText: 'Enter invoice number',
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              // DATES
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ISSUE DATE',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        DateTimeFormField(
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xffEFE8F3),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: const Icon(
                              Icons.calendar_today,
                              size: 16,
                            ),
                          ),
                          mode: DateTimeFieldPickerMode.date,
                          onChanged: (dt) => _issueDate = dt,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DUE DATE',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        DateTimeFormField(
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xffEFE8F3),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: const Icon(
                              Icons.calendar_today,
                              size: 16,
                            ),
                          ),
                          mode: DateTimeFieldPickerMode.date,
                          onChanged: (dt) => _dueDate = dt,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // AMOUNT & STATUS
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AMOUNT',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        TextFormField(
                          controller: _amount,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '0',
                            filled: true,
                            fillColor: const Color(0xffEFE8F3),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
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
                        Text(
                          'STATUS',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        Container(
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
                              onChanged:
                                  (v) => setState(() => _invoiceStatus = v!),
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
                      backgroundColor: const Color(0xffD5D4DF),
                    ),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(color: Color(0xff5E5757)),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveInvoice,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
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
    );
  }
}
