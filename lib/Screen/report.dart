import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  // Variabel Data untuk Chart
  int taskDone = 0;
  int taskOverdue = 0;
  double totalBudgetEstimated = 0;
  double totalBudgetActual = 0;

  // Loading state
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    final supabase = Supabase.instance.client;

    try {
      // 1. Fetch Data Tasks (Performances)
      final tasks = await supabase.from('tasks').select('status, due_date');
      int done = 0;
      int overdue = 0;
      final now = DateTime.now();

      for (var t in tasks) {
        if (t['status'] == 'completed') done++;
        // Logika Overdue: Belum selesai DAN tanggal lewat
        if (t['status'] != 'completed' && t['due_date'] != null) {
          final due = DateTime.parse(t['due_date']);
          if (due.isBefore(now)) overdue++;
        }
      }

      // 2. Fetch Data Budget (Budget vs Actual)
      final budgets = await supabase
          .from('budgets')
          .select('estimated_cost, actual_cost');
      double est = 0;
      double act = 0;

      for (var b in budgets) {
        est += (b['estimated_cost'] ?? 0);
        act += (b['actual_cost'] ?? 0);
      }

      if (mounted) {
        setState(() {
          taskDone = done;
          taskOverdue = overdue;
          totalBudgetEstimated = est;
          totalBudgetActual = act;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching report: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Report & Analytics",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // --- WIDGET UNTUK TEMAN ANDA ISI CHART ---
            _buildChartContainer(
              "Task Performances",
              child: Text(
                "Done: $taskDone, Overdue: $taskOverdue",
              ), // Ganti dengan Line Chart
            ),

            _buildChartContainer(
              "Budget vs Actual",
              child: Text(
                "Est: ${formatRupiah(totalBudgetEstimated)} vs Act: ${formatRupiah(totalBudgetActual)}",
              ), // Ganti dengan Bar Chart
            ),

            _buildChartContainer(
              "Vendor Spend",
              child: const Text(
                "Pie Chart Data Here",
              ), // Gunakan library pie_chart
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartContainer(String title, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Center(child: child),
        ],
      ),
    );
  }

  String formatRupiah(double value) {
    return NumberFormat.currency(
      locale: 'id',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(value);
  }
}
