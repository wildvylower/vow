import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/models/projectTaskTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class TaskTab extends StatefulWidget {
  final String projectId;
  const TaskTab({super.key, required this.projectId});

  @override
  State<TaskTab> createState() => _TaskTabState();
}

enum filterOptions { all, todo, inProgress, completed, overdue }

enum priorityOptions { high, medium, low }

enum statusOptions { toDo, inProgress, completed, overdue }

class _TaskTabState extends State<TaskTab> {
  filterOptions selectedSort = filterOptions.all;
  String searchQuery = "";
  String currentUserRole = 'TIM_INTERNAL_WO';

  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final data =
          await supabase
              .from('profiles')
              .select('role')
              .eq('id', user.id)
              .maybeSingle();
      if (mounted && data != null) {
        setState(() {
          currentUserRole = data['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
  }

  // --- CRUD ACTIONS ---

  // 1. ADD / UPDATE TASK
  Future<void> _saveTask({
    String? id,
    required String title,
    required String description, // Input deskripsi tugas
    required DateTime? dueDate,
    required String status,
    required String priority,
  }) async {
    try {
      final data = {
        'project_id': widget.projectId,
        'title': title,
        'description': description,
        'due_date': dueDate?.toIso8601String(),
        'status': _mapStatusToDb(status),
        // 'priority': priority // Uncomment jika kolom priority sudah ada di DB
      };

      if (id == null) {
        await supabase.from('tasks').insert(data);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Task added!")));
      } else {
        await supabase.from('tasks').update(data).eq('id', id);
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Task updated!")));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // 2. DELETE TASK
  Future<void> _deleteTask(String id) async {
    try {
      await supabase.from('tasks').delete().eq('id', id);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Task deleted!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // 3. DUPLICATE TASK
  Future<void> _duplicateTask(Map<String, dynamic> item) async {
    try {
      await supabase.from('tasks').insert({
        'project_id': widget.projectId,
        'title': "${item['task']} (Copy)",
        'description': item['description'],
        'due_date': item['deadline_raw'],
        'status': 'todo',
      });
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Task duplicated!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // 4. COMPLETE TASK
  Future<void> _completeTask(String id, String picName) async {
    try {
      await supabase
          .from('tasks')
          .update({'status': 'completed', 'completed_by': picName})
          .eq('id', id);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Task Completed!")));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // Helper Mappings
  String _mapStatusToDb(String uiStatus) {
    switch (uiStatus) {
      case 'To Do':
        return 'todo';
      case 'In Progress':
        return 'in_progress';
      case 'Completed':
        return 'completed';
      case 'Overdue':
        return 'overdue';
      default:
        return 'todo';
    }
  }

  String _mapStatusToUi(String? dbStatus) {
    switch (dbStatus) {
      case 'todo':
        return 'To Do';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'overdue':
        return 'Overdue';
      default:
        return 'To Do';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          final scaleFactor =
              isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

          return Column(
            children: [
              // HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  filterButton(scaleFactor, isMobile),
                  if (!isMobile) ...{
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
                        onChanged: (val) => setState(() => searchQuery = val),
                      ),
                    ),
                  },
                  const SizedBox(width: 10),
                  addButton(scaleFactor, isMobile),
                ],
              ),
              const SizedBox(height: 20),

              // TABLE CONTENT
              Expanded(
                child: StreamBuilder(
                  stream: supabase
                      .from('tasks')
                      .stream(primaryKey: ['id'])
                      .eq('project_id', widget.projectId)
                      .order('created_at'),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());

                    final rawData = snapshot.data!;
                    final processedData =
                        rawData.map((t) {
                          String? dateRaw = t['due_date'];
                          String dateUi = '-';
                          if (dateRaw != null) {
                            dateUi = DateFormat(
                              'dd MMM yyyy',
                            ).format(DateTime.parse(dateRaw));
                          }

                          return {
                            'id': t['id'],
                            'task': t['title'] ?? '',
                            'description': t['description'] ?? '-',
                            'completed_by': t['completed_by'] ?? '-',
                            'deadline': dateUi,
                            'deadline_raw': dateRaw,
                            'priority': 'High',
                            'status': _mapStatusToUi(t['status']),
                          };
                        }).toList();

                    // Filtering
                    final filteredData =
                        processedData.where((item) {
                          final title = item['task'].toString().toLowerCase();
                          final desc =
                              item['description'].toString().toLowerCase();
                          final query = searchQuery.toLowerCase();

                          // Search by Title OR Description
                          final matchSearch =
                              title.contains(query) || desc.contains(query);

                          bool matchFilter = true;
                          final st = item['status'];
                          if (selectedSort == filterOptions.todo)
                            matchFilter = st == 'To Do';
                          if (selectedSort == filterOptions.inProgress)
                            matchFilter = st == 'In Progress';
                          if (selectedSort == filterOptions.completed)
                            matchFilter = st == 'Completed';
                          if (selectedSort == filterOptions.overdue)
                            matchFilter = st == 'Overdue';

                          return matchSearch && matchFilter;
                        }).toList();

                    if (filteredData.isEmpty)
                      return const Center(child: Text("No tasks found."));

                    return taskTable(scaleFactor, isMobile, filteredData);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.all:
        return 'Filter : All Tasks';
      case filterOptions.todo:
        return 'Filter : To Do';
      case filterOptions.inProgress:
        return 'Filter : On-Going';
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
        FilterOption(label: 'On Going', value: filterOptions.inProgress),
        FilterOption(label: 'Completed', value: filterOptions.completed),
        FilterOption(label: 'Overdue', value: filterOptions.overdue),
      ],
      onChanged: (value) => setState(() => selectedSort = value),
    );
  }

  Widget addButton(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Task',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        showDialog(
          context: context,
          builder:
              (context) => TaskDialog(
                scale: scale,
                isMobile: isMobile,
                onSave: _saveTask,
              ),
        );
      },
      scale: scale,
      isMobile: isMobile,
    );
  }

  Widget taskTable(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> data,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;
    final columnModel = getColumnList(effectiveScale);

    final rowData = getTaskTableData(
      context: context,
      effectiveScale: effectiveScale,
      taskData: data,
      userRole: currentUserRole,
      onEdit: (item) {
        showDialog(
          context: context,
          builder:
              (context) => TaskDialog(
                scale: scale,
                isMobile: isMobile,
                initialData: item,
                onSave: _saveTask,
              ),
        );
      },
      onDuplicate: (item) => _duplicateTask(item),
      onDelete: (item) {
        showDialog(
          context: context,
          builder:
              (ctx) => AlertDialog(
                title: const Text("Delete Task?"),
                content: Text("Delete '${item['task']}'?"),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel"),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _deleteTask(item['id']);
                    },
                    child: const Text(
                      "Delete",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
        );
      },
      onComplete: (item) {
        showDialog(
          context: context,
          builder:
              (context) => CompleteTaskDialog(
                scale: scale,
                isMobile: isMobile,
                onConfirm: (picName) => _completeTask(item['id'], picName),
              ),
        );
      },
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      clipBehavior: Clip.hardEdge,
      child: FlutterDataTable(
        columnModel: columnModel,
        headerHeight: 50,
        tableDecoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        rowsData: rowData,
        colors: RowColor(color1: Colors.white, color2: Colors.white),
      ),
    );
  }
}

// --- MODAL ADD & EDIT TASK (Dengan Field Description) ---
class TaskDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Map<String, dynamic>? initialData;

  final Function({
    String? id,
    required String title,
    required String description,
    required DateTime? dueDate,
    required String status,
    required String priority,
  })
  onSave;

  const TaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    this.initialData,
    required this.onSave,
  });

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  late TextEditingController taskName;
  late TextEditingController taskDescription;
  statusOptions selectedStatus = statusOptions.toDo;
  priorityOptions selectedPriority = priorityOptions.high;
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    taskName = TextEditingController(text: widget.initialData?['task'] ?? '');

    // Load Description
    String desc = widget.initialData?['description'] ?? '';
    if (desc == '-') desc = '';
    taskDescription = TextEditingController(text: desc);

    if (widget.initialData != null) {
      if (widget.initialData!['deadline_raw'] != null) {
        selectedDate = DateTime.tryParse(widget.initialData!['deadline_raw']);
      }
      String st = widget.initialData!['status'] ?? 'To Do';
      if (st == 'In Progress')
        selectedStatus = statusOptions.inProgress;
      else if (st == 'Completed')
        selectedStatus = statusOptions.completed;
      else if (st == 'Overdue')
        selectedStatus = statusOptions.overdue;
    }
  }

  @override
  void dispose() {
    taskName.dispose();
    taskDescription.dispose();
    super.dispose();
  }

  void _submit() {
    if (taskName.text.isEmpty) return;

    String statusStr = 'To Do';
    if (selectedStatus == statusOptions.inProgress) statusStr = 'In Progress';
    if (selectedStatus == statusOptions.completed) statusStr = 'Completed';
    if (selectedStatus == statusOptions.overdue) statusStr = 'Overdue';

    widget.onSave(
      id: widget.initialData?['id'],
      title: taskName.text,
      description: taskDescription.text,
      dueDate: selectedDate,
      status: statusStr,
      priority: 'High',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: widget.isMobile ? double.infinity : 600 * widget.scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  isEdit ? 'Update Task' : 'Add New Task',
                  style: GoogleFonts.montserrat(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              _buildLabel('TASK NAME', effectiveScale),
              _buildInput(taskName, 'Enter task name', effectiveScale),
              SizedBox(height: 20),

              // --- DESKRIPSI TUGAS (MENGGANTIKAN ASSIGNED TO) ---
              _buildLabel('DESCRIPTION', effectiveScale),
              TextFormField(
                controller: taskDescription,
                maxLines: 3, // Multi-line agar muat banyak teks
                decoration: InputDecoration(
                  hintText: 'Enter task description',
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              // ---------------------------------------------------
              SizedBox(height: 20),

              _buildLabel('DEADLINE', effectiveScale),
              DateTimeFormField(
                initialValue: selectedDate,
                decoration: InputDecoration(
                  hintText: 'Select deadline',
                  hintStyle: GoogleFonts.montserrat(
                    fontSize: 14 * effectiveScale,
                    color: const Color(0xffCBC5CF),
                  ),
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: Icon(
                    Icons.calendar_month_rounded,
                    color: const Color(0xffE673B2),
                    size: 20 * effectiveScale,
                  ),
                ),
                mode: DateTimeFieldPickerMode.date,
                onChanged: (dt) => selectedDate = dt,
              ),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('PRIORITY', effectiveScale),
                        _buildDropdown(
                          DropdownButtonHideUnderline(
                            child: DropdownButton<priorityOptions>(
                              value: selectedPriority,
                              isExpanded: true,
                              items:
                                  priorityOptions.values
                                      .map(
                                        (p) => DropdownMenuItem(
                                          value: p,
                                          child: Text(p.name.toUpperCase()),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(() => selectedPriority = v!),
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
                        _buildLabel('STATUS', effectiveScale),
                        _buildDropdown(
                          DropdownButtonHideUnderline(
                            child: DropdownButton<statusOptions>(
                              value: selectedStatus,
                              isExpanded: true,
                              items:
                                  statusOptions.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(_getStatusLabel(s)),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(() => selectedStatus = v!),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        color: const Color(0xff5E5757),
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * widget.scale,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'SAVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * widget.scale,
                      ),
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

  String _getStatusLabel(statusOptions s) {
    switch (s) {
      case statusOptions.toDo:
        return 'To Do';
      case statusOptions.inProgress:
        return 'In Progress';
      case statusOptions.completed:
        return 'Completed';
      case statusOptions.overdue:
        return 'Overdue';
    }
  }

  Widget _buildLabel(String text, double scale) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(text, style: GoogleFonts.montserrat(fontSize: 14 * scale)),
  );
  Widget _buildInput(TextEditingController c, String h, double s) =>
      TextFormField(
        controller: c,
        decoration: InputDecoration(
          hintText: h,
          filled: true,
          fillColor: const Color(0xffEFE8F3),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      );
  Widget _buildDropdown(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: const Color(0xffEFE8F3),
      borderRadius: BorderRadius.circular(8),
    ),
    child: child,
  );
}

class CompleteTaskDialog extends StatefulWidget {
  final double scale;
  final bool isMobile;
  final Function(String) onConfirm;

  const CompleteTaskDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.onConfirm,
  });

  @override
  State<CompleteTaskDialog> createState() => _CompleteTaskDialogState();
}

class _CompleteTaskDialogState extends State<CompleteTaskDialog> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scale;
    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor:
          Colors.transparent, // Transparan agar radius container terlihat
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: widget.isMobile ? double.infinity : 400 * widget.scale,
        // Height dihapus agar menyesuaikan konten (wrap content)
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20), // Radius Modal
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize:
                MainAxisSize.min, // Agar tidak memenuhi layar vertikal
            crossAxisAlignment: CrossAxisAlignment.start, // Rata kiri agar rapi
            children: [
              Center(
                child: Text(
                  "Complete Task",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    fontSize: 16 * effectiveScale,
                  ),
                ),
              ),
              SizedBox(height: 30),

              Text(
                "WHO EXECUTED THIS TASK?",
                style: GoogleFonts.montserrat(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  hintText: "Enter Name",
                  hintStyle: GoogleFonts.montserrat(
                    fontSize: 14 * effectiveScale,
                    color: const Color(0xffCBC5CF),
                  ),
                  filled: true,
                  fillColor: const Color(0xffEFE8F3),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (v) => v!.isEmpty ? "Required" : null,
              ),
              SizedBox(height: 30),

              // --- BUTTONS (Updated Design) ---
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
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          5,
                        ), // Radius kotak 5
                      ),
                    ),
                    child: Text(
                      "CANCEL",
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * effectiveScale,
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // TOMBOL CONFIRM
                  ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        widget.onConfirm(_nameController.text);
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2), // Pink Vow
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          5,
                        ), // Radius kotak 5
                      ),
                    ),
                    child: Text(
                      "CONFIRM",
                      style: GoogleFonts.montserrat(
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
      ),
    );
  }
}
