import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  String searchQuery = ""; //default kl user gk search apa apa 
  int budget_index = 0;

  // state utk stream dan refresh
  Stream<List<Map<String, dynamic>>>? _projectStream;
  Stream<List<Map<String, dynamic>>>? _budgetStream;
  int _refreshKey = 0; //key utk refresh child widget 

//nav items
  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Details', 'index': 0},
    {'title': 'Invoice', 'index': 1},
  ];

  @override
  void initState() {
    super.initState();
    _initStream(); 
  }

  // refresh stream
  void _initStream() {
    setState(() {
      _projectStream = Supabase.instance.client //ambil data project
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.projectId);

      _budgetStream = Supabase.instance.client //ambil data budget
          .from('budgets')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId);

      // increment key agar widget dianggap baru dan direbuild & reset semua state child sehingga terlihat spt refresh
      _refreshKey++;
    });
  }
//menu navigasi
  Widget _buildContent() {
    switch (budget_index) {
      case 0:
        return Budgets(
          key: ValueKey("budget_$_refreshKey"),
          projectId: widget.projectId,
          searchQuery: searchQuery,
          filter: selectedStatus,
        );
      case 1:
        return Invoices(
          key: ValueKey("invoice_$_refreshKey"),
          projectId: widget.projectId,
          searchQuery: searchQuery,
          filter: selectedStatus,
        );
      default:
        return Container();
    }
  }


//ui budget navigator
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

              
              return StreamBuilder(
                stream: _projectStream, //listen ke perubahan data dan ambil data project terbaru 
                builder: (context, snapshotProject) { //rebuild ui saat data berubah
                  double limit = 0;
                  if (snapshotProject.hasData &&
                      snapshotProject.data!.isNotEmpty) {
                    limit =
                        (snapshotProject.data!.first['total_budget_limit'] ?? 0) //ambil limit budget
                            .toDouble();
                  }

                  return StreamBuilder( //listen ke perubahan data budget
                    stream: _budgetStream,
                    builder: (context, snapshotBudgets) { //rebuild ui saat data berubah
                      double totalUsed = 0;
                      double totalPaid = 0;

                      if (snapshotBudgets.hasData) {
                        final budgetList = snapshotBudgets.data!;
                        for (var budget in budgetList) {
                          double cost = (budget['actual_cost'] ?? 0).toDouble();
                          totalUsed += cost; // total used ditambah actual cost

                          String status =
                              (budget['status'] ?? '').toString().toLowerCase();
                          if (status == 'paid') {
                            totalPaid += cost; // total paid ditambah actual cost jika status paid
                          }
                        }
                      }

                      double percentage =
                          limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0); 
                      // single child scroll view utk bungkus semua konten spy bs scroll
                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // budget summary cards
                            _budgetSummary(
                              scaleFactor: scaleFactor,
                              isMobile: isMobile,
                              totalUsed: totalUsed,
                              totalPaid: totalPaid,
                              limit: limit,
                              percentage: percentage,
                              projectId: widget.projectId,
                              // refresh callback
                              onRefresh: _initStream,
                            ),
                            const SizedBox(height: 30),

                            // navigator details dan invoice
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

                            // search, filter, dan add button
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
                                        border: Border.all(
                                          color: const Color(0xffBCBCCB),
                                          width: 1,
                                        ),
                                      ),
                                      scaleFactor: scaleFactor,
                                      width: 500 * scaleFactor,
                                      onChanged: (value) {
                                        setState(() {
                                          searchQuery = value;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 10),
                                addButton(scaleFactor, isMobile, budget_index),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // konten sesuai navigasi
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
//row navbar 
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

//filter button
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

//add button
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
                (context) => AddBudgetDialog(scale: scale, isMobile: isMobile), //kalo details page dialognya budget dialog
          ).then((result) async {
            if (result != null && result is Map) {
              try {
                await Supabase.instance.client.from('budgets').insert({ //insert data ke budgets database
                  ...result,
                  'project_id': widget.projectId,
                });

                
                _initStream(); //trigger refresh 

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
        } else { //kalo pilih invoice
          showDialog( 
            context: context,
            builder:
                (context) => InvoiceDialog(
                  scaleFactor: scale,
                  isMobile: isMobile,
                  projectId: widget.projectId,
                  initialData: null,
                ),
          ).then((_) {
            // trigger refresh
            _initStream();
          });
        }
      },
      scale: effectiveScale,
      isMobile: isMobile,
    );
  }
}

//budget summary 
class _budgetSummary extends StatelessWidget {
  final double scaleFactor;
  final bool isMobile;
  final double totalUsed;
  final double totalPaid;
  final double limit;
  final double percentage;
  final String projectId;
  final VoidCallback onRefresh; 

  const _budgetSummary({
    required this.scaleFactor,
    required this.isMobile,
    required this.totalUsed,
    required this.totalPaid,
    required this.limit,
    required this.percentage,
    required this.projectId,
    required this.onRefresh,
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

//card card kcil summary
    final cardEstimated = _buildDetailBox(
      formatter.format(limit),
      'Total Estimated',
      effectiveScale,
      Color(0xff917492),
    );
    final cardActual = _buildDetailBox(
      formatter.format(totalUsed),
      'Total Actual',
      effectiveScale,
      Color(0xffAF9FC1),
    );
    final cardPaid = _buildDetailBox(
      formatter.format(totalPaid),
      'Paid Amount',
      effectiveScale,
      Color(0xffE673B2),
    );
    final cardRemaining = _buildDetailBox(
      formatter.format(remaining),
      'Remaining Budget',
      effectiveScale,
      remaining >= 0 ? Color(0xffF799BB) : Color(0xffDB6978),
    );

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
              //utk edit limit
              IconButton(
                onPressed: () async {
                  final result = await showDialog(
                    context: context,
                    builder:
                        (context) => editBudgetLimit(
                          projectId: projectId,
                          currentLimit: limit,
                        ),
                  );
                  //refresg jika limit update
                  if (result == true) {
                    onRefresh();
                  }
                },
                icon: Icon(
                  Icons.edit,
                  size: 14 * effectiveScale,
                ),
                tooltip: 'Edit Budget Limit',
              ),
            ],
          ),
          const SizedBox(height: 20),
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
          if (isMobile) //kl mobile dibuat row 2 tumpuk
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: cardEstimated),
                    const SizedBox(width: 10),
                    Expanded(child: cardActual),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: cardPaid),
                    const SizedBox(width: 10),
                    Expanded(child: cardRemaining),
                  ],
                ),
              ],
            )
          else //kl `desktop dibuat 1  row
            Row(
              children: [
                Expanded(child: cardEstimated),
                const SizedBox(width: 10),
                Expanded(child: cardActual),
                const SizedBox(width: 10),
                Expanded(child: cardPaid),
                const SizedBox(width: 10),
                Expanded(child: cardRemaining),
              ],
            ),
        ],
      ),
    );
  }
//template card kecil kecil 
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

// dialog edit budget limit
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

//save limit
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
       if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to update budget limit")),
          );
        }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale =
            isMobile ? 1.0 : (constraints.maxWidth / 1200).clamp(0.75, 1.0);
        final effectiveScale = isMobile ? 1.0 : scale;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            width: isMobile ? double.infinity : 400 * scale,
            padding: EdgeInsets.all(24 * effectiveScale),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Set Total Budget Limit",
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 15 * effectiveScale,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 30 * effectiveScale),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xffEFE8F3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextFormField(
                    controller: _controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(fontSize: 14 * effectiveScale),
                    decoration: InputDecoration(
                      hintText: "Enter new budget limit",
                      hintStyle: TextStyle(
                        color: const Color(0xffCBC5CF),
                        fontSize: 14 * effectiveScale,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14 * effectiveScale,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 30 * effectiveScale),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffD5D4DF),
                        foregroundColor: const Color(0xff5E5757),
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: 24 * effectiveScale,
                          vertical: 20 * effectiveScale,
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
                      onPressed: _isLoading ? null : _saveLimit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffE673B2),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(
                          horizontal: 24 * effectiveScale,
                          vertical: 20 * effectiveScale,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      child:
                          _isLoading
                              ? SizedBox(
                                width: 20 * effectiveScale,
                                height: 20 * effectiveScale,
                                child: const CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                "SAVE",
                                style: TextStyle(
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
      },
    );
  }
}
