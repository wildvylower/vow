import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

// Import model & widget bantuan
import 'package:vow_web/models/budgetTable.dart';
import 'package:vow_web/widgets/edit_budget_limit_dialog.dart'; // Pastikan file ini sudah dibuat sesuai panduan sebelumnya

class Budgets extends StatefulWidget {
  final String projectId; // WAJIB: Menerima ID Project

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
  bool _isSaving = false; // Loading state untuk tombol save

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

  // --- FUNGSI SIMPAN DATA KE SUPABASE ---
  Future<void> _saveBudgetItem() async {
    if (itemName.text.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final double estim = double.tryParse(estimatedCost.text) ?? 0;
      final double actual = double.tryParse(actualCost.text) ?? 0;

      // Mapping Enum ke String untuk Database
      String statusDb = 'pending';
      if (selectedPaymentStatus == PaymentStatus.paid)
        statusDb = 'paid';
      else if (selectedPaymentStatus == PaymentStatus.DP)
        statusDb = 'planned'; // Sesuaikan dengan enum DB Anda

      await Supabase.instance.client.from('budgets').insert({
        'project_id': widget.projectId,
        'item_name': itemName.text,
        'estimated_cost': estim,
        'actual_cost': actual,
        'description': getCategoryText(
          selectedCategory,
        ), // Simpan kategori di deskripsi atau kolom category jika ada
        'status': statusDb,
      });

      if (mounted) {
        Navigator.pop(context); // Tutup Modal
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Item Budget Berhasil Ditambahkan!")),
        );
        // Reset Form
        itemName.clear();
        estimatedCost.clear();
        actualCost.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    // 1. STREAM BUILDER: Mengambil Data Project (Limit) & Budgets (Items)
    return StreamBuilder(
      stream: Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.projectId),
      builder: (context, snapshotProject) {
        // Default limit jika loading/error
        double limit = 100000000;
        if (snapshotProject.hasData && snapshotProject.data!.isNotEmpty) {
          limit =
              (snapshotProject.data!.first['total_budget_limit'] ?? 0)
                  .toDouble();
        }

        return StreamBuilder(
          stream: Supabase.instance.client
              .from('budgets')
              .stream(primaryKey: ['id'])
              .eq('project_id', widget.projectId)
              .order('created_at'),
          builder: (context, snapshotBudgets) {
            // Hitung Total Used
            double totalUsed = 0;
            List<Map<String, dynamic>> budgetList = [];

            if (snapshotBudgets.hasData) {
              budgetList = snapshotBudgets.data!;
              for (var item in budgetList) {
                totalUsed += (item['actual_cost'] ?? 0);
              }
            }

            // Hitung Persentase
            double percentage =
                limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0);

            return SizedBox(
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth;
                  final scaleFactor =
                      isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

                  return SingleChildScrollView(
                    // Agar bisa di-scroll jika tabel panjang
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- BAGIAN 1: BUDGET SUMMARY (HEADER) ---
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
                                  // TOMBOL EDIT LIMIT (Pensil)
                                  IconButton(
                                    icon: Icon(
                                      Icons.edit,
                                      size: 20 * scaleFactor,
                                    ),
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder:
                                            (context) => EditBudgetLimitDialog(
                                              projectId: widget.projectId,
                                              currentLimit: limit,
                                            ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 15),

                              // Teks Nominal (Rp ... / Rp ...)
                              Text(
                                "${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(totalUsed)} / ${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(limit)} Used",
                                style: GoogleFonts.montserrat(
                                  fontSize: 18 * scaleFactor,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Progress Bar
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

                        // --- BAGIAN 2: TABEL BUDGET ---
                        Container(
                          height: 600 * scaleFactor, // Tinggi area tabel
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

    // Kita gunakan getColumnList dari file models/budgetTable.dart
    final columnModel = getColumnList(
      effectiveScale,
    ); // Pastikan fungsi ini menerima parameter jika perlu

    // KONVERSI DATA SUPABASE KE ROW DATA TABLE
    // Menggantikan getBudgetTableData dummy dengan data asli
    List<RowWidgetModel> rows =
        data.map((item) {
          return RowWidgetModel(
            rowFieldList: [
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[0],
                value: item['item_name'] ?? '-',
              ),
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[1],
                value: item['description'] ?? '-',
              ), // Category
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[2],
                value: NumberFormat.currency(
                  locale: 'id',
                  symbol: 'Rp ',
                  decimalDigits: 0,
                ).format(item['estimated_cost'] ?? 0),
              ),
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[3],
                value: NumberFormat.currency(
                  locale: 'id',
                  symbol: 'Rp ',
                  decimalDigits: 0,
                ).format(item['actual_cost'] ?? 0),
              ),
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[4],
                value:
                    (item['estimated_cost'] - item['actual_cost']).toString(),
              ), // Diff
              RowFieldWidgetModel(
                columnHeaderModel: columnModel.columnsList[5],
                value: item['status'] ?? '-',
              ),
              // Tambahkan field lain sesuai definisi kolom Anda di models/budgetTable.dart
            ],
          );
        }).toList();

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
          // Tombol Add New di atas tabel (opsional, jika desain memintanya di sini)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => editBudget(scale, isMobile),
                  );
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text("Add New Item"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xffF799BB),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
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

  // --- MODAL ADD NEW ITEM (Sudah terintegrasi) ---
  Widget editBudget(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: isMobile ? double.infinity : 600 * scale,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Text(
                      'Add New Budget',
                      style: TextStyle(
                        fontSize: 16 * effectiveScale,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Form Inputs
                  _buildLabel('ITEM NAME', effectiveScale),
                  _buildInput(itemName, 'Enter item name', effectiveScale),

                  const SizedBox(height: 20),
                  _buildLabel('ESTIMATED COST', effectiveScale),
                  _buildInput(
                    estimatedCost,
                    '0',
                    effectiveScale,
                    isNumber: true,
                  ),

                  const SizedBox(height: 20),
                  _buildLabel('ACTUAL COST', effectiveScale),
                  _buildInput(actualCost, '0', effectiveScale, isNumber: true),

                  const SizedBox(height: 20),

                  // Dropdowns
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('CATEGORY', effectiveScale),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xffEFE8F3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<Category>(
                                  value: selectedCategory,
                                  isExpanded: true,
                                  items:
                                      Category.values.map((Category c) {
                                        return DropdownMenuItem<Category>(
                                          value: c,
                                          child: Text(getCategoryText(c)),
                                        );
                                      }).toList(),
                                  onChanged: (Category? newValue) {
                                    setDialogState(
                                      () => selectedCategory = newValue!,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('STATUS', effectiveScale),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xffEFE8F3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<PaymentStatus>(
                                  value: selectedPaymentStatus,
                                  isExpanded: true,
                                  items:
                                      PaymentStatus.values.map((
                                        PaymentStatus s,
                                      ) {
                                        return DropdownMenuItem<PaymentStatus>(
                                          value: s,
                                          child: Text(getStatusText(s)),
                                        );
                                      }).toList(),
                                  onChanged: (PaymentStatus? newValue) {
                                    setDialogState(
                                      () => selectedPaymentStatus = newValue!,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'CANCEL',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _saveBudgetItem,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffE673B2),
                          padding: EdgeInsets.symmetric(
                            horizontal: 24 * effectiveScale,
                            vertical: 16 * effectiveScale,
                          ),
                        ),
                        child:
                            _isSaving
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                )
                                : const Text(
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
      },
    );
  }

  Widget _buildLabel(String text, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildInput(
    TextEditingController controller,
    String hint,
    double scale, {
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xffEFE8F3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }

  String getCategoryText(Category option) => option.name.toUpperCase();
  String getStatusText(PaymentStatus option) => option.name.toUpperCase();
}
