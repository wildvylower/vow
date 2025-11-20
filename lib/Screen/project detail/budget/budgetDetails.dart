import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

// Import model & widget bantuan
import 'package:vow_web/models/budgetTable.dart';
import 'package:vow_web/widgets/edit_budget_limit_dialog.dart';

class Budgets extends StatefulWidget {
  final String projectId;

  const Budgets({super.key, required this.projectId});

  @override
  State<Budgets> createState() => BudgetsState();
}

enum Category { venue, catering, decoration, others }

enum PaymentStatus { DP, paid, pending }

class BudgetsState extends State<Budgets> {
  Category selectedCategory = Category.others;
  PaymentStatus selectedPaymentStatus = PaymentStatus.DP;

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
        double limit = 100000000;
        if (snapshotProject.hasData && snapshotProject.data!.isNotEmpty) {
          limit = (snapshotProject.data!.first['total_budget_limit'] ?? 0).toDouble();
        }

        return StreamBuilder(
          stream: Supabase.instance.client
              .from('budgets')
              .stream(primaryKey: ['id'])
              .eq('project_id', widget.projectId)
              .order('created_at'),
          builder: (context, snapshotBudgets) {
            double totalUsed = 0;
            List<Map<String, dynamic>> budgetList = [];

            if (snapshotBudgets.hasData) {
              budgetList = snapshotBudgets.data!;
              
              // PENTING: Transform data dari Supabase ke format yang diharapkan
              budgetList = budgetList.map((item) {
                totalUsed += (item['actual_cost'] ?? 0);
                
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

            double percentage = limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0);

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
                        // --- BUDGET SUMMARY HEADER ---
                        Container(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "Budget Summary",
                                    style: GoogleFonts.montserrat(
                                      fontSize: 20 * scaleFactor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  IconButton(
                                    icon: Icon(
                                      Icons.edit,
                                      size: 20 * scaleFactor,
                                    ),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => EditBudgetLimitDialog(
                                          projectId: widget.projectId,
                                          currentLimit: limit,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),

                              Text(
                                "${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(totalUsed)} / ${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(limit)} Used",
                                style: GoogleFonts.montserrat(
                                  fontSize: 18 * scaleFactor,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 10),

                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: percentage,
                                  minHeight: 20 * scaleFactor,
                                  backgroundColor: Colors.grey[300],
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    percentage > 1.0
                                        ? Colors.red
                                        : const Color(0xffF799BB),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),
                        Container(
                          height: 600 * scaleFactor,
                          child: BudgetTable(scaleFactor, isMobile, budgetList),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget BudgetTable(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> data,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;

    // GUNAKAN fungsi getBudgetTableData() dari budgetTable.dart
    // yang sudah handle konversi status dengan benar
    List<RowWidgetModel> rows = getBudgetTableData(
      context: context,
      effectiveScale: effectiveScale,
      budgetData: data, // Pass data dari Supabase
      onEdit: (item) {
        print('Edit item: ${item['item']}');
        // TODO: Implementasi edit dialog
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

    final columnModel = getColumnList(effectiveScale);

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