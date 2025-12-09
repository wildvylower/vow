import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vow_web/widgets/header.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/main.dart';

class Progress extends StatefulWidget {
  const Progress({super.key});

  @override
  State<Progress> createState() => _ProgressState();
}

enum filterOptions { all, todo, inProgress, completed, overdue }

class _ProgressState extends State<Progress> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _allTasks = [];
  List<Map<String, dynamic>> _filteredTasks = [];
  bool _isLoading = true;

  filterOptions selectedSort = filterOptions.all;
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchTasks();
  }

  // --- LOGIKA UTAMA: FETCH DATA SESUAI ROLE ---
  Future<void> _fetchTasks() async {
    try {
      setState(() => _isLoading = true);

      final user = _supabase.auth.currentUser;
      if (user == null) return;

      // 1. Cek Role User
      final userProfile =
          await _supabase
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();

      final String userRole =
          (userProfile?['role'] ?? '').toString().toLowerCase();

      List<dynamic> projectsData = [];

      // 2. Ambil Daftar Project Berdasarkan Role
      if (userRole == 'client') {
        // A. JIKA CLIENT: Hanya ambil project miliknya sendiri
        projectsData = await _supabase
            .from('projects')
            .select('id, project_name')
            .eq('linked_client_id', user.id)
            .eq('status', 'on_going');
      } else {
        // B. JIKA MANAGER/TIM: Ambil semua project milik Manager
        final managerId = await getActiveManagerId();
        if (managerId.isEmpty) {
          setState(() => _isLoading = false);
          return;
        }

        projectsData = await _supabase
            .from('projects')
            .select('id, project_name')
            .eq('owner_id', managerId)
            .eq('status', 'on_going');
      }

      if (projectsData.isEmpty) {
        setState(() {
          _allTasks = [];
          _filteredTasks = [];
          _isLoading = false;
        });
        return;
      }

      // 3. Mapping Data Project
      final projectIds = projectsData.map((e) => e['id']).toList();
      final Map<String, String> projectNameMap = {
        for (var p in projectsData)
          p['id'].toString(): p['project_name'].toString(),
      };

      // 4. Ambil Tasks berdasarkan List Project ID
      final tasksData = await _supabase
          .from('tasks')
          .select()
          .filter('project_id', 'in', projectIds)
          .order('due_date', ascending: true);

      final List<Map<String, dynamic>> formattedTasks = [];

      for (var task in tasksData) {
        final t = Map<String, dynamic>.from(task);
        t['project_name'] = projectNameMap[t['project_id']] ?? '-';
        formattedTasks.add(t);
      }

      if (mounted) {
        setState(() {
          _allTasks = formattedTasks;
          _applyFilter();
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching tasks: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilter() {
    final now = DateTime.now();

    setState(() {
      _filteredTasks =
          _allTasks.where((task) {
            final title = (task['title'] ?? '').toString().toLowerCase();
            final project =
                (task['project_name'] ?? '').toString().toLowerCase();

            // Search Logic
            final matchesSearch =
                title.contains(_searchQuery.toLowerCase()) ||
                project.contains(_searchQuery.toLowerCase());

            if (!matchesSearch) return false;

            if (selectedSort == filterOptions.all) return true;

            // Status Logic
            final status = (task['status'] ?? '').toString().toLowerCase();
            final isCompleted = status == 'completed';
            final isTodo = status == 'to do' || status == 'todo';
            final isInProgress =
                status == 'in progress' ||
                status == 'on progress' ||
                status == 'in_progress';

            final dueDateStr = task['due_date'];
            bool isOverdue = false;
            if (dueDateStr != null && !isCompleted) {
              final due = DateTime.parse(dueDateStr);
              // Overdue jika deadline < hari ini (kemarin)
              isOverdue = due.isBefore(now.subtract(const Duration(days: 1)));
            }

            // Status Filter Mapping
            if (selectedSort == filterOptions.completed) return isCompleted;
            if (selectedSort == filterOptions.todo) return isTodo;
            if (selectedSort == filterOptions.inProgress) return isInProgress;
            if (selectedSort == filterOptions.overdue) return isOverdue;

            return true;
          }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final isTablet = ResponsiveBreakpoints.of(context).isTablet;
    final horizontalPadding = isMobile ? 20.0 : (isTablet ? 70.0 : 90.0);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

              return Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Header(scaffoldKey: _scaffoldKey),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Text(
                      "Active Project's Task",
                      style: TextStyle(
                        fontSize: isMobile ? 28 : 28 * scaleFactor,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 20 : 20 * scaleFactor),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                    ),
                    child: Row(
                      children: [
                        filterButton(scaleFactor, isMobile),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Container(
                            height: 45 * scaleFactor,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: const Color(0xffBCBCCB),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                _searchQuery = value;
                                _applyFilter();
                              },
                              style: TextStyle(fontSize: 14 * scaleFactor),
                              decoration: InputDecoration(
                                hintText: "Search task or project...",
                                hintStyle: TextStyle(
                                  color: const Color(0xffBCBCCB),
                                  fontSize: 14 * scaleFactor,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  size: 20 * scaleFactor,
                                  color: const Color(0xffBCBCCB),
                                ),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10 * scaleFactor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Expanded(
                    child:
                        _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: horizontalPadding,
                              ),
                              child: _buildTaskTable(scaleFactor),
                            ),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.all:
        return 'Filter : All';
      case filterOptions.todo:
        return 'Filter : To Do';
      case filterOptions.inProgress:
        return 'Filter : In Progress';
      case filterOptions.completed:
        return 'Filter : Completed';
      case filterOptions.overdue:
        return 'Filter : Overdue';
    }
  }

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterOptions>(
      selectedValue: selectedSort,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'All Tasks', value: filterOptions.all),
        FilterOption(label: 'To Do', value: filterOptions.todo),
        FilterOption(label: 'In Progress', value: filterOptions.inProgress),
        FilterOption(label: 'Completed', value: filterOptions.completed),
        FilterOption(label: 'Overdue', value: filterOptions.overdue),
      ],
      onChanged: (value) {
        setState(() {
          selectedSort = value;
          _applyFilter();
        });
      },
    );
  }

  Widget _buildTaskTable(double scale) {
    List<ColumnHeaderModel> columnList = [
      ColumnHeaderModel(
        id: 1,
        slug: "project",
        label: "Project",
        orderNumber: 1,
        columnType: RowFieldWidgetType.textWidget,
        fixedWidth: 40,
      ),
      ColumnHeaderModel(
        id: 2,
        slug: "task",
        label: "Task",
        orderNumber: 2,
        columnType: RowFieldWidgetType.textWidget,
        fixedWidth: 55,
      ),
      ColumnHeaderModel(
        id: 3,
        slug: "deadline",
        label: "Deadline",
        orderNumber: 3,
        columnType: RowFieldWidgetType.textWidget,
        fixedWidth: 25,
      ),
      ColumnHeaderModel(
        id: 4,
        slug: "status",
        label: "Status",
        orderNumber: 4,
        columnType: RowFieldWidgetType.textWidget,
        fixedWidth: 22,
      ),
    ];

    ColumnWidgetModel columnWidgetModel = ColumnWidgetModel(
      columnsList: columnList,
      backgroundColor: const Color(0xffF799BB),
      headerBorder: true,
      headerBorderColor: Colors.black,
      style: GoogleFonts.montserrat(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );

    List<RowWidgetModel> rows =
        _filteredTasks.map((task) {
          // --- LOGIC DISPLAY TEXT ---
          String rawStatus = (task['status'] ?? '-').toString();
          String displayStatus;

          // REVISI: Cek Overdue
          // Jika status to do DAN tanggal sudah lewat kemarin
          if (rawStatus.toLowerCase() == 'todo' && task['due_date'] != null) {
            final due = DateTime.parse(task['due_date']);
            if (due.isBefore(
              DateTime.now().subtract(const Duration(days: 1)),
            )) {
              displayStatus = 'OVERDUE';
              rawStatus = 'overdue'; // Override agar warna berubah
            } else {
              displayStatus = 'TO DO';
            }
          } else if (rawStatus.toLowerCase() == 'todo') {
            displayStatus = 'TO DO';
          } else {
            displayStatus =
                rawStatus
                    .replaceAll('-', ' ')
                    .replaceAll('_', ' ')
                    .toUpperCase();
          }

          final dueDateStr =
              task['due_date'] != null
                  ? DateFormat(
                    'dd MMM yyyy',
                  ).format(DateTime.parse(task['due_date']))
                  : '-';

          return RowWidgetModel(
            rowFieldList: [
              // 1. Project Name
              RowFieldWidgetModel(
                columnHeaderModel: columnList[0],
                value: task['project_name'] ?? '-',
                style: GoogleFonts.montserrat(
                  color: Colors.black,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),

              // 2. Task Name
              RowFieldWidgetModel(
                columnHeaderModel: columnList[1],
                value: task['title'] ?? 'Untitled',
                style: GoogleFonts.montserrat(
                  color: Colors.black,
                  fontSize: 12,
                ),
              ),

              // 3. Deadline
              RowFieldWidgetModel(
                columnHeaderModel: columnList[2],
                value: dueDateStr,
                style: GoogleFonts.montserrat(
                  color: Colors.black,
                  fontSize: 12,
                ),
              ),

              // 4. Status (Updated Logic & Colors)
              RowFieldWidgetModel(
                columnHeaderModel: columnList[3],
                value: displayStatus,
                style: GoogleFonts.montserrat(
                  // Warna disamakan dengan projectTaskTable
                  color: _getStatusColor(rawStatus, task['due_date']),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          );
        }).toList();

    if (rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xffA0A0A0), width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(child: Text("No tasks found matching filter")),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.hardEdge,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: FlutterDataTable(
          columnModel: columnWidgetModel,
          headerHeight: 50,
          tableDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
          ),
          rowsData: rows,
          colors: RowColor(color1: Colors.white, color2: Colors.white),
        ),
      ),
    );
  }

  // --- LOGIC WARNA STATUS (KONSISTEN dengan projectTaskTable) ---
  Color _getStatusColor(String status, String? dueDateStr) {
    // Normalisasi string status
    String st =
        status.toLowerCase().replaceAll('-', ' ').replaceAll('_', ' ').trim();

    // 1. Cek Status Eksplisit
    if (st == 'completed' || st == 'done') return const Color(0xffE673B2);
    if (st == 'cancelled') return Colors.grey;
    if (st == 'in progress' || st == 'on going' || st == 'on progress') {
      return const Color(0xffAF9FC1);
    }

    // PERBAIKAN: Jika status sudah di-override jadi 'overdue' atau logic tanggal
    if (st == 'overdue') return const Color(0xffDB6978);

    // 2. Cek Overdue Berdasarkan Tanggal (Jika status belum Done)
    if (dueDateStr != null) {
      final due = DateTime.parse(dueDateStr);
      // Jika deadline sudah lewat kemarin (H-1 dari sekarang)
      if (due.isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        return const Color(0xffDB6978); // Merah untuk Overdue
      }
    }

    // 3. Default (TO DO) -> Warna GREY sesuai permintaan
    if (st == 'to do' || st == 'todo') return const Color(0xffDDC1C1);

    return Colors.black;
  }
}
