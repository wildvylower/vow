import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vow_web/main.dart';
import 'package:vow_web/widgets/header.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

enum DateRangeFilter { days30, months6, year1 }

class _ReportPageState extends State<ReportPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isLoading = true;
  final supabase = Supabase.instance.client;

  // Filter State
  DateRangeFilter _selectedFilter = DateRangeFilter.days30;

  // Data Variables
  int _totalTask = 0;
  int _completedTask = 0;
  int _onProgressTask = 0;

  // Data Grafik Budget per Project
  List<Map<String, dynamic>> _projectBudgetStats = [];

  // Data Grafik Frekuensi
  List<Map<String, dynamic>> _monthlyProjects = [];

  // Data Team
  List<Map<String, dynamic>> _teamMembers = [];

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    setState(() => _isLoading = true);
    try {
      final managerId = await getActiveManagerId();
      if (managerId.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      // 1. TENTUKAN BATAS WAKTU (FILTER)
      DateTime now = DateTime.now();
      DateTime startDate;
      switch (_selectedFilter) {
        case DateRangeFilter.days30:
          startDate = now.subtract(const Duration(days: 30));
          break;
        case DateRangeFilter.months6:
          startDate = DateTime(now.year, now.month - 6, now.day);
          break;
        case DateRangeFilter.year1:
          startDate = DateTime(now.year - 1, now.month, now.day);
          break;
      }
      final startDateStr = startDate.toIso8601String();

      // 2. FETCH PROJECT SESUAI FILTER
      final projects = await supabase
          .from('projects')
          .select('id, project_name, event_date')
          .eq('owner_id', managerId)
          .gte('created_at', startDateStr) // Filter waktu
          .order(
            'event_date',
            ascending: false,
          ); // Urutkan dari yang terbaru (pelaksanaan)

      final projectIds = (projects as List).map((e) => e['id']).toList();

      // --- A. TASK PERFORMANCE (Pie Chart) ---
      if (projectIds.isNotEmpty) {
        final tasks = await supabase
            .from('tasks')
            .select(
              'status, completed_by, project_id',
            ) // Ambil completed_by & project_id utk hitungan tim
            .filter('project_id', 'in', projectIds);

        _totalTask = tasks.length;
        _completedTask = tasks.where((t) => t['status'] == 'completed').length;
        _onProgressTask = tasks.where((t) => t['status'] == 'in_progress').length;

        // --- B. TEAM PARTICIPATION LOGIC ---
        // Fetch Team Members
        final teams = await supabase
            .from('team_members')
            .select()
            .eq('manager_id', managerId)
            .order('name');

        List<Map<String, dynamic>> tempTeams = [];

        for (var member in teams) {
          final memberName = (member['name'] ?? '').toString().toLowerCase();

          // Hitung di berapa project unik nama dia muncul sebagai 'completed_by'
          // Logic: Filter tasks yg completed_by == nama dia, lalu ambil unique project_id
          final participatedProjectIds =
              tasks
                  .where(
                    (t) =>
                        (t['completed_by'] ?? '').toString().toLowerCase() ==
                        memberName,
                  )
                  .map((t) => t['project_id'])
                  .toSet(); // Set menghilangkan duplikat

          tempTeams.add({
            ...member,
            'event_count': participatedProjectIds.length, // Jumlah Event
          });
        }
        // Sort by event count (rajin paling atas)
        tempTeams.sort((a, b) => b['event_count'].compareTo(a['event_count']));
        _teamMembers = tempTeams;
      } else {
        _totalTask = 0;
        _completedTask = 0;
        _onProgressTask = 0;
        _teamMembers = [];
      }

      // --- C. BUDGET VS ACTUAL (PER PROJECT - LAST 3) ---
      // Ambil 3 project terakhir dari list yang sudah difilter
      final topProjects = projects.take(3).toList();
      List<Map<String, dynamic>> budgetStats = [];

      for (var p in topProjects) {
        final budgets = await supabase
            .from('budgets')
            .select('estimated_cost, actual_cost')
            .eq('project_id', p['id']);

        double totalEst = 0;
        double totalAct = 0;
        for (var b in budgets) {
          totalEst += (b['estimated_cost'] ?? 0);
          totalAct += (b['actual_cost'] ?? 0);
        }

        budgetStats.add({
          'name': p['project_name'],
          'budget': totalEst,
          'actual': totalAct,
        });
      }
      _projectBudgetStats = budgetStats;

      // --- D. MONTHLY FREQUENCY (Untuk Grafik Garis) ---
      // Kita hitung dari project yang sudah di-fetch
      Map<int, int> monthCounts = {};
      for (var p in projects) {
        if (p['event_date'] != null) {
          final date = DateTime.parse(p['event_date']);
          monthCounts[date.month] = (monthCounts[date.month] ?? 0) + 1;
        }
      }
      // Generate data 12 bulan
      _monthlyProjects = List.generate(12, (index) {
        return {
          'month': DateFormat('MMM').format(DateTime(2024, index + 1)),
          'count': monthCounts[index + 1] ?? 0,
        };
      });

      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      debugPrint("Error fetching report: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);
    final scaleFactor = isMobile ? 1.0 : 0.9;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white, // Background Putih Polos
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Header(scaffoldKey: _scaffoldKey),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Analytics Report",
                          style: TextStyle(
                            fontSize: isMobile ? 28 : 28 * scaleFactor,
                            fontWeight: FontWeight.bold,
                            color: const Color.fromARGB(255, 0, 0, 0),
                          ),
                        ),

                        // DROPDOWN FILTER
                        // Container(
                        //   padding: const EdgeInsets.symmetric(horizontal: 12),
                        //   decoration: BoxDecoration(
                        //     color: Colors.white,
                        //     borderRadius: BorderRadius.circular(8),
                        //     border: Border.all(color: Colors.grey.shade300),
                        //     boxShadow: [
                        //       BoxShadow(
                        //         color: Colors.black.withOpacity(0.05),
                        //         blurRadius: 10,
                        //         offset: const Offset(0, 4),
                        //       ),
                        //     ],
                        //   ),
                        //   child: DropdownButtonHideUnderline(
                        //     child: DropdownButton<DateRangeFilter>(
                        //       value: _selectedFilter,
                        //       icon: const Icon(
                        //         Icons.keyboard_arrow_down,
                        //         size: 18,
                        //       ),
                        //       style: TextStyle(
                        //         fontSize: 12,
                        //         color: Colors.black,
                        //         fontWeight: FontWeight.w600,
                        //       ),
                        //       items: const [
                        //         DropdownMenuItem(
                        //           value: DateRangeFilter.days30,
                        //           child: Text("Last 30 Days"),
                        //         ),
                        //         DropdownMenuItem(
                        //           value: DateRangeFilter.months6,
                        //           child: Text("Last 6 Months"),
                        //         ),
                        //         DropdownMenuItem(
                        //           value: DateRangeFilter.year1,
                        //           child: Text("Last 1 Year"),
                        //         ),
                        //       ],
                        //       onChanged: (val) {
                        //         if (val != null) {
                        //           setState(() => _selectedFilter = val);
                        //           _fetchReportData();
                        //         }
                        //       },
                        //     ),
                        //   ),
                        // ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ROW 1: Charts
                    isMobile
                        ? Column(
                          children: [
                            _buildTaskChart(scaleFactor),
                            const SizedBox(height: 20),
                            _buildProjectBudgetChart(
                              scaleFactor,
                            ), // Updated Chart
                          ],
                        )
                        : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildTaskChart(scaleFactor),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 3,
                              child: _buildProjectBudgetChart(scaleFactor),
                            ), // Updated Chart
                          ],
                        ),

                    const SizedBox(height: 20),

                    // ROW 2: Monthly Projects
                    _buildMonthlyProjectChart(scaleFactor),

                    const SizedBox(height: 20),

                    // ROW 3: Team Participants (Updated Data)
                    _buildTeamList(scaleFactor),
                  ],
                ),
              ),
    );
  }

  // --- WIDGET 1: TASK PERFORMANCE ---
  Widget _buildTaskChart(double scale) {
    double donePercent = 0;
    double todoPercent = 0;
    double onProgressPercent = 0;
    if (_totalTask > 0) {
      donePercent = (_completedTask / _totalTask) * 100;
      onProgressPercent = (_onProgressTask/_totalTask) *100;
      todoPercent = 100 - donePercent;
    }

    return Container(
      height: 320 * scale, // Sedikit lebih tinggi agar seragam
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            spreadRadius: 0.3,
            blurRadius: 5,
            offset: Offset(1, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Task Performance",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: const Color.fromARGB(255, 0, 0, 0),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child:
                _totalTask == 0
                    ? Center(
                      child: Text(
                        "No tasks found",
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                    )
                    : Row(
                      children: [
                        Expanded(
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 0,
                              centerSpaceRadius: 30,
                              sections: [
                                PieChartSectionData(
                                  color: const Color(0xffE673B2),
                                  value: donePercent,
                                  title: "${donePercent.toStringAsFixed(0)}%",
                                  titleStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,),
                                  radius: 45,
                                ),
                                PieChartSectionData(
                                  color: const Color(0xffAF9FC1),
                                  value: onProgressPercent,
                                  title: "${onProgressPercent.toStringAsFixed(0)}%",
                                  titleStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,),
                                  radius: 45,
                                ),
                                PieChartSectionData(
                                  color: const Color(0xffDDC1C1),
                                  value: todoPercent,
                                  title: "${todoPercent.toStringAsFixed(0)}%",
                                  titleStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,),
                                  radius: 45,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _legendItem(
                              const Color(0xffE673B2),
                              "Completed",
                              "$_completedTask Tasks",
                            ),
                            const SizedBox(height: 10),
                            _legendItem(
                              const Color(0xffAF9FC1),
                              "On - Progress",
                              "${_totalTask - _completedTask} Tasks",
                            ),
                            const SizedBox(height: 10),
                            _legendItem(
                              const Color(0xffDDC1C1),
                              "To Do",
                              "${_totalTask - _completedTask} Tasks",
                            ),
                          ],
                        ),
                      ],
                    ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET 2: BUDGET vs ACTUAL (PER PROJECT) ---
  Widget _buildProjectBudgetChart(double scale) {
    return Container(
      height: 320 * scale, // Tambah tinggi sedikit
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            spreadRadius: 0.3,
            blurRadius: 5,
            offset: Offset(1, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Budget vs Actual (Recent Projects)",
                style: TextStyle(
                  fontSize: 16 * scale,
                  fontWeight: FontWeight.bold,
                  color: const Color.fromARGB(255, 0, 0, 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            "Comparison for the last 3 active projects",
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 20),

          Expanded(
            child:
                _projectBudgetStats.isEmpty
                    ? Center(
                      child: Text(
                        "No budget data available",
                        style: TextStyle(color: Colors.grey[400]),
                      ),
                    )
                    : BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceEvenly,
                        maxY: _getMaxBudget() * 1.2,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              String label =
                                  rodIndex == 0 ? "Budget" : "Actual";
                              return BarTooltipItem(
                                "$label\n",
                                const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                children: [
                                  TextSpan(
                                    text: NumberFormat.compactCurrency(
                                      symbol: 'Rp',
                                    ).format(rod.toY),
                                    style: const TextStyle(
                                      color: Colors.yellow,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ), // Hide Y Axis Numbers for clean look
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                int index = value.toInt();
                                if (index >= 0 &&
                                    index < _projectBudgetStats.length) {
                                  String name =
                                      _projectBudgetStats[index]['name'];
                                  // Truncate name if too long
                                  if (name.length > 20)
                                    name = "${name.substring(0, 8)}..";
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  );
                                }
                                return const Text("");
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        barGroups:
                            _projectBudgetStats.asMap().entries.map((e) {
                              int index = e.key;
                              var data = e.value;
                              double budget =
                                  (data['budget'] as num).toDouble();
                              double actual =
                                  (data['actual'] as num).toDouble();
                              bool isOver = actual > budget;

                              return BarChartGroupData(
                                x: index,
                                barRods: [
                                  // Budget Bar (Blue)
                                  BarChartRodData(
                                    toY: budget,
                                    color: const Color(0xff4318FF),
                                    width: 15,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  // Actual Bar (Light Blue / Red if Over)
                                  BarChartRodData(
                                    toY: actual,
                                    color:
                                        isOver
                                            ? Colors.redAccent
                                            : const Color(0xff6AD2FF),
                                    width: 15,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ],
                              );
                            }).toList(),
                      ),
                    ),
          ),

          // Legend for Budget Chart
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _simpleLegend(const Color(0xff4318FF), "Budget"),
              const SizedBox(width: 15),
              _simpleLegend(const Color(0xff6AD2FF), "Actual (Safe)"),
              const SizedBox(width: 15),
              _simpleLegend(Colors.redAccent, "Actual (Over)"),
            ],
          ),
        ],
      ),
    );
  }

  double _getMaxBudget() {
    double max = 0;
    for (var i in _projectBudgetStats) {
      double b = (i['budget'] as num).toDouble();
      double a = (i['actual'] as num).toDouble();
      if (b > max) max = b;
      if (a > max) max = a;
    }
    return max == 0 ? 100 : max;
  }

  // --- WIDGET 3: MONTHLY PROJECTS ---
  Widget _buildMonthlyProjectChart(double scale) {
    return Container(
      height: 300 * scale,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            spreadRadius: 0.3,
            blurRadius: 5,
            offset: Offset(1, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Event Frequency",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: const Color.fromARGB(255, 0, 0, 0),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            "Projects per Month",
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index >= 0 && index < _monthlyProjects.length) {
                          // Tampilkan label singkatan bulan
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              _monthlyProjects[index]['month'][0], // J, F, M...
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        }
                        return const Text("");
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots:
                        _monthlyProjects.asMap().entries.map((e) {
                          return FlSpot(
                            e.key.toDouble(),
                            (e.value['count'] as int).toDouble(),
                          );
                        }).toList(),
                    isCurved: true,
                    color: const Color(0xffE673B2),
                    barWidth: 4,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xffE673B2).withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- WIDGET 4: TEAM PARTICIPANTS (With Event Count) ---
  Widget _buildTeamList(double scale) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Color(0x10000000),
            spreadRadius: 0.3,
            blurRadius: 5,
            offset: Offset(1, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Team Participants",
            style: TextStyle(
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
              color: const Color.fromARGB(255, 0, 0, 0),
            ),
          ),
          const SizedBox(height: 15),

          if (_teamMembers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: Text(
                  "No team members found.",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _teamMembers.length,
              separatorBuilder:
                  (ctx, i) => const Divider(color: Color(0xffF4F7FE)),
              itemBuilder: (context, index) {
                final member = _teamMembers[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xffEFF4FB),
                    backgroundImage:
                        member['photo_url'] != null
                            ? NetworkImage(member['photo_url'])
                            : null,
                    child:
                        member['photo_url'] == null
                            ? const Icon(
                              Icons.person,
                              color: Color.fromARGB(255, 0, 0, 0),
                            )
                            : null,
                  ),
                  title: Text(
                    member['name'] ?? 'Unknown',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    member['role'] ?? 'Staff',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  // MENAMPILKAN JUMLAH PROJECT YANG DIIKUTI
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffE6F7FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.event_available,
                          size: 14,
                          color: Color(0xff0095FF),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "${member['event_count']} Events",
                          style: TextStyle(
                            fontSize: 11,
                            color: const Color(0xff0095FF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label, String value) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color.fromARGB(255, 0, 0, 0),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _simpleLegend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}
