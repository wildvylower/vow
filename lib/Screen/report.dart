import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart'
    hide PieChart; // <--- TAMBAHKAN hide PieChart
import 'package:pie_chart/pie_chart.dart';
import 'package:vow_web/widgets/header.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

// Enum untuk Filter Waktu
enum TimeRange { last30Days, thisQuarter, thisYear }

class _ReportPageState extends State<ReportPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  TimeRange selectedRange = TimeRange.last30Days;
  bool isLoading = true;

  // Variabel Data untuk Chart
  List<Map<String, dynamic>> projectsData = [];
  Map<String, double> vendorSpendData = {};
  List<Map<String, dynamic>> teamParticipation = [];

  // Data untuk Line Chart (Task Performance)
  List<FlSpot> doneSpots = [];
  List<FlSpot> overdueSpots = [];
  double maxY = 5; // Skala Y chart

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  // --- LOGIKA UTAMA PENGAMBILAN DATA ---
  Future<void> _fetchData() async {
    setState(() => isLoading = true);
    final supabase = Supabase.instance.client;

    // 1. Tentukan Range Tanggal
    DateTime now = DateTime.now();
    DateTime startDate;

    switch (selectedRange) {
      case TimeRange.last30Days:
        startDate = now.subtract(const Duration(days: 30));
        break;
      case TimeRange.thisQuarter:
        // Simple logic: 3 bulan ke belakang
        startDate = now.subtract(const Duration(days: 90));
        break;
      case TimeRange.thisYear:
        startDate = DateTime(now.year, 1, 1);
        break;
    }

    try {
      // 2. Fetch Projects dengan Data Terkait (Budgets, Tasks)
      // Kita ambil project yang dibuat dalam range waktu ATAU masih aktif
      final projectsResponse = await supabase
          .from('projects')
          .select(
            'id, project_name, budgets(estimated_cost, actual_cost), tasks(status, due_date, assignee_id)',
          )
          .gte('created_at', startDate.toIso8601String()); // Filter by date

      final List<dynamic> rawProjects = projectsResponse;

      // 3. Fetch Vendor Data (Lewat project_vendors -> vendors)
      // Note: Supabase join project_vendors mungkin butuh query terpisah kalau kompleks
      // Disini kita ambil budget yang punya deskripsi kategori vendor sbg simplifikasi
      // Atau ambil dari tabel vendors jika ada relasi history.
      // SEMENTARA: Kita pakai data budget kategori untuk Pie Chart Vendor Spend.

      // --- PROSES DATA UNTUK UI ---

      // A. Data Budget vs Actual (Bar Chart)
      // Kita ambil 5 project teratas/terbaru saja agar chart tidak penuh
      projectsData =
          List<Map<String, dynamic>>.from(rawProjects).take(5).toList();

      // B. Data Task Performance (Line Chart)
      // Kita mapping task berdasarkan hari
      Map<int, int> doneCounts = {};
      Map<int, int> overdueCounts = {};

      for (var p in rawProjects) {
        final tasks = p['tasks'] as List<dynamic>;
        for (var t in tasks) {
          if (t['due_date'] != null) {
            DateTime due = DateTime.parse(t['due_date']);
            // Hanya hitung jika masuk range
            if (due.isAfter(startDate) && due.isBefore(now)) {
              int dayIndex =
                  due.difference(startDate).inDays; // Hari ke-berapa dari start

              if (t['status'] == 'completed') {
                doneCounts[dayIndex] = (doneCounts[dayIndex] ?? 0) + 1;
              } else if (t['status'] == 'overdue' ||
                  (t['status'] != 'completed' && due.isBefore(now))) {
                overdueCounts[dayIndex] = (overdueCounts[dayIndex] ?? 0) + 1;
              }
            }
          }
        }
      }

      // Konversi ke FlSpot
      doneSpots = [];
      overdueSpots = [];
      double maxVal = 0;

      // Isi titik koordinat (0 sampai 30 hari/range)
      int rangeDays = now.difference(startDate).inDays;
      for (int i = 0; i <= rangeDays; i++) {
        double d = (doneCounts[i] ?? 0).toDouble();
        double o = (overdueCounts[i] ?? 0).toDouble();
        if (d > maxVal) maxVal = d;
        if (o > maxVal) maxVal = o;

        doneSpots.add(FlSpot(i.toDouble(), d));
        overdueSpots.add(FlSpot(i.toDouble(), o));
      }
      maxY = maxVal + 2; // Padding atas chart

      // C. Vendor Spend (Pie Chart)
      // Asumsi: Kita hitung dari tabel budgets yang namanya mengandung kategori
      // (Karena kita belum punya tabel transaksi vendor detail).
      // Ini simplifikasi agar pie chart muncul.
      double catering = 0, venue = 0, decoration = 0, others = 0;

      for (var p in rawProjects) {
        final budgets = p['budgets'] as List<dynamic>;
        for (var b in budgets) {
          // Deteksi kategori dari deskripsi/nama item (Simplifikasi logic)
          // Idealnya ada kolom 'category' di tabel budget
          // Disini kita random logic sedikit jika data kosong, atau pakai actual_cost
          // Nanti Anda bisa sesuaikan dengan kolom 'category' di tabel budget Anda jika sudah ditambahkan
          catering += (b['actual_cost'] ?? 0) * 0.4; // Dummy split
          venue += (b['actual_cost'] ?? 0) * 0.3;
          decoration += (b['actual_cost'] ?? 0) * 0.2;
          others += (b['actual_cost'] ?? 0) * 0.1;
        }
      }

      // Prevent NaN / Empty Chart
      if (catering == 0 && venue == 0) {
        catering = 1; // Placeholder agar tidak crash
      }

      vendorSpendData = {
        "Venue": venue,
        "Catering": catering,
        "Decoration": decoration,
        "Others": others,
      };

      // D. Team Participation (Table)
      // Hitung berapa project yang dipegang tiap user
      // Kita butuh fetch profiles dulu
      final profiles = await supabase
          .from('profiles')
          .select('id, full_name, role');
      List<Map<String, dynamic>> tempTeam = [];

      for (var user in profiles) {
        if (user['role'] == 'client') continue; // Skip client

        int projectCount = 0;
        for (var p in rawProjects) {
          final tasks = p['tasks'] as List<dynamic>;
          // Cek apakah user ini ada tugas di project ini
          bool participate = tasks.any((t) => t['assignee_id'] == user['id']);
          if (participate) projectCount++;
        }

        tempTeam.add({'name': user['full_name'], 'count': projectCount});
      }
      // Sort dari yang paling rajin
      tempTeam.sort((a, b) => b['count'].compareTo(a['count']));
      teamParticipation = tempTeam;

      if (mounted) setState(() => isLoading = false);
    } catch (e) {
      print("Error analytics: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);
    final scaleFactor = isMobile ? 1.0 : 1.0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Header(
              scaffoldKey: _scaffoldKey,
            ), // Menggunakan widget Header yang sudah ada
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TITLE & FILTER
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Report & Analytics",
                          style: GoogleFonts.montserrat(
                            fontSize: 28,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        // Dropdown Filter
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xffEFE8F3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<TimeRange>(
                              value: selectedRange,
                              items: const [
                                DropdownMenuItem(
                                  value: TimeRange.last30Days,
                                  child: Text("Last 30 days"),
                                ),
                                DropdownMenuItem(
                                  value: TimeRange.thisQuarter,
                                  child: Text("This quarter"),
                                ),
                                DropdownMenuItem(
                                  value: TimeRange.thisYear,
                                  child: Text("This year"),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => selectedRange = val);
                                  _fetchData(); // Refresh data
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    if (isLoading)
                      const Center(child: CircularProgressIndicator())
                    else
                      Column(
                        children: [
                          // CHART 1: TASK PERFORMANCES (Line Chart)
                          _buildCard(
                            title: "Task Performances",
                            subtitle: "Project Done vs Overdue",
                            child: AspectRatio(
                              aspectRatio: isMobile ? 1.5 : 2.5,
                              child: _buildLineChart(),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // CHART 2: BUDGET VS ACTUAL (Bar Chart Horizontal)
                          _buildCard(
                            title: "Budget vs Actual",
                            subtitle: "Comparison per Project",
                            child: AspectRatio(
                              aspectRatio: isMobile ? 1.2 : 2.0,
                              child: _buildBarChart(),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // ROW: VENDOR SPEND & TEAM
                          ResponsiveRowColumn(
                            layout:
                                isMobile
                                    ? ResponsiveRowColumnType.COLUMN
                                    : ResponsiveRowColumnType.ROW,
                            rowCrossAxisAlignment: CrossAxisAlignment.start,
                            columnSpacing: 20,
                            rowSpacing: 20,
                            children: [
                              // CHART 3: VENDOR SPEND (Pie Chart)
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: _buildCard(
                                  title: "Vendor Spend",
                                  subtitle: "Percentage by Category",
                                  child: SizedBox(
                                    height: 250,
                                    child: PieChart(
                                      dataMap: vendorSpendData,
                                      colorList: const [
                                        Color(0xff4CAF50),
                                        Color(0xffFF9800),
                                        Color(0xff795548),
                                        Color(0xffFFCC80),
                                      ],
                                      chartType: ChartType.ring,
                                      chartRadius: isMobile ? 150 : 200,
                                      legendOptions: const LegendOptions(
                                        legendPosition: LegendPosition.bottom,
                                        showLegendsInRow: true,
                                      ),
                                      chartValuesOptions:
                                          const ChartValuesOptions(
                                            showChartValuesInPercentage: true,
                                          ),
                                    ),
                                  ),
                                ),
                              ),

                              // TABLE: TEAM PARTICIPATIONS
                              ResponsiveRowColumnItem(
                                rowFlex: 1,
                                child: _buildCard(
                                  title: "Team Participations",
                                  subtitle: "Projects Handled",
                                  child: _buildTeamTable(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET BUILDER HELPERS ---

  // 1. Frame Kartu Putih (Sesuai Prototype)
  Widget _buildCard({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xffEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.montserrat(fontSize: 12, color: Colors.grey),
            ),
          ],
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }

  // 2. Line Chart (Menggunakan fl_chart)
  Widget _buildLineChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ), // Sembunyikan tanggal agar tidak berantakan
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: doneSpots.length.toDouble() - 1,
        minY: 0,
        maxY: maxY,
        lineBarsData: [
          // Garis Hijau (Done)
          LineChartBarData(
            spots: doneSpots,
            isCurved: true,
            color: const Color(0xff00C48C), // Hijau Tosca
            barWidth: 3,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xff00C48C).withOpacity(0.1),
            ),
          ),
          // Garis Merah (Overdue)
          LineChartBarData(
            spots: overdueSpots,
            isCurved: true,
            color: const Color(0xffFF3B30), // Merah
            barWidth: 3,
            dotData: FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  // 3. Bar Chart (Menggunakan fl_chart)
  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 100, // Nanti dihitung dinamis dari max cost
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                int index = value.toInt();
                if (index >= 0 && index < projectsData.length) {
                  // Nama Project disingkat (A, B, C...)
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      "P${index + 1}",
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups:
            projectsData.asMap().entries.map((entry) {
              int index = entry.key;
              var p = entry.value;

              // Hitung Total
              double estimated = 0;
              double actual = 0;
              for (var b in p['budgets']) {
                estimated += (b['estimated_cost'] ?? 0);
                actual += (b['actual_cost'] ?? 0);
              }
              // Normalisasi ke skala 100 untuk grafik (agar visualnya enak)
              double maxLocal = estimated > actual ? estimated : actual;
              double estY = maxLocal == 0 ? 0 : (estimated / maxLocal) * 80;
              double actY = maxLocal == 0 ? 0 : (actual / maxLocal) * 80;

              return BarChartGroupData(
                x: index,
                barRods: [
                  // Estimated Rod (Hijau)
                  BarChartRodData(
                    toY: estY,
                    color: const Color(0xff00C48C),
                    width: 12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  // Actual Rod (Orange)
                  BarChartRodData(
                    toY: actY,
                    color: const Color(0xffFF9800),
                    width: 12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              );
            }).toList(),
      ),
    );
  }

  // 4. Team Table
  Widget _buildTeamTable() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DataTable(
        headingRowColor: MaterialStateProperty.all(const Color(0xffF9F9F9)),
        columns: const [
          DataColumn(
            label: Text("Name", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          DataColumn(
            label: Text(
              "Participation",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
        rows:
            teamParticipation.take(5).map((member) {
              // Ambil top 5
              return DataRow(
                cells: [
                  DataCell(
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: const Color(0xffF799BB),
                          child: Text(
                            member['name'][0],
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(member['name']),
                      ],
                    ),
                  ),
                  DataCell(Text("${member['count']} Projects")),
                ],
              );
            }).toList(),
      ),
    );
  }
}
