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
          filter: selectedStatus,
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
                                      width: 500 * scaleFactor,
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
          // 1. PANGGIL AddBudgetDialog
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
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Item added successfully!")),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("Error: $e")));
                }
              }
            }
          });
        } else {
          // 2. PANGGIL InvoiceDialog (REVISI TERBARU)
          showDialog(
            context: context,
            builder:
                (context) => InvoiceDialog(
                  // Menggunakan InvoiceDialog yang sudah direvisi
                  scaleFactor: scale,
                  isMobile: isMobile,
                  projectId: widget.projectId,
                  initialData: null, // null menandakan Mode Add New
                ),
          ).then((_) {
            // Tidak perlu handle insert manual di sini karena InvoiceDialog sudah menanganinya
            setState(() {});
          });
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
          const SizedBox(height: 20),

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
                const SizedBox(height: 10),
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
          const SizedBox(height: 60),

          // 4 KARTU SUMMARY (Sesuai Request)
          Row(
            children: [
              Expanded(
                child: _buildDetailBox(
                  formatter.format(limit),
                  'Total Estimated',
                  effectiveScale,
                  Color(0xff917492),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(totalUsed),
                  'Total Actual',
                  effectiveScale,
                  Color(0xffAF9FC1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(totalPaid),
                  'Paid Amount',
                  effectiveScale,
                  Color(0xffE673B2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDetailBox(
                  formatter.format(remaining),
                  'Remaining Budget',
                  effectiveScale,
                  remaining >= 0 ? Color(0xffF799BB) : Color(0xffDB6978),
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
      padding: const EdgeInsets.all(10),
      height: 100 * scale,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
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
          const SizedBox(height: 10),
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
