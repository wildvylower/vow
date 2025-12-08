import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

// Import Widget Eksternal
import 'package:vow_web/widgets/add_team_to_project_dialog.dart';

class Overview extends StatefulWidget {
  final String? projectId;
  const Overview({super.key, this.projectId});

  @override
  State<Overview> createState() => _OverviewState();
}

class _OverviewState extends State<Overview> {
  final supabase = Supabase.instance.client;
  String _userRole =
      'TIM_INTERNAL_WO'; // Default ke level terendah untuk keamanan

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
          _userRole = data['role'] ?? 'TIM_INTERNAL_WO';
        });
      }
    }
  }

  // --- HELPER: Fetch Team ---
  Future<List<Map<String, dynamic>>> _fetchActiveTeam(String projectId) async {
    try {
      final response = await supabase
          .from('project_members')
          .select('team_members(name, role, photo_url)')
          .eq('project_id', projectId);

      List<Map<String, dynamic>> teamList = [];

      for (var item in response) {
        final memberData = item['team_members'];
        if (memberData != null) {
          teamList.add({
            'name': memberData['name'],
            'role': memberData['role'] ?? 'Staff',
            'photo_url': memberData['photo_url'],
          });
        }
      }

      // Sort Abjad
      teamList.sort(
        (a, b) => (a['name'] as String).compareTo(b['name'] as String),
      );

      return teamList;
    } catch (e) {
      debugPrint('Error fetching team: $e');
      return [];
    }
  }

  Widget _legendItem(Color color, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    // Cek permission: Hanya MANAJEMEN_WO yang boleh edit/add
    final bool canEdit = _userRole == 'MANAJEMEN_WO';

    if (widget.projectId == null) {
      return const Center(child: Text("No project selected"));
    }

    return StreamBuilder(
      stream: supabase
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.projectId!),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty)
          return const Center(child: Text("Data not found"));

        final project = snapshot.data!.first;

        return LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final scaleFactor =
                isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- BARIS 1: EVENT & CLIENT ---
                  IntrinsicHeight(
                    child: ResponsiveRowColumn(
                      layout:
                          isMobile
                              ? ResponsiveRowColumnType.COLUMN
                              : ResponsiveRowColumnType.ROW,
                      rowCrossAxisAlignment: CrossAxisAlignment.start,
                      columnSpacing: 10,
                      rowSpacing: 20,
                      children: [
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Event Details',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            // LOGIC: Jika canEdit true, pass fungsi. Jika false, pass null (tombol hilang).
                            onEdit:
                                canEdit
                                    ? () => showDialog(
                                      context: context,
                                      builder:
                                          (_) =>
                                              editEvent(projectData: project),
                                    )
                                    : null,
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(
                                  "Ceremony",
                                  "${project['ceremony_venue'] ?? '-'} \n${project['ceremony_time'] ?? '-'}",
                                  scaleFactor,
                                ),
                                const SizedBox(height: 10),
                                _buildInfoRow(
                                  "Reception",
                                  "${project['reception_venue'] ?? '-'} \n${project['reception_time'] ?? '-'}",
                                  scaleFactor,
                                ),
                              ],
                            ),
                          ),
                        ),
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Client Information',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            onEdit:
                                canEdit
                                    ? () => showDialog(
                                      context: context,
                                      builder:
                                          (_) =>
                                              clientInfo(projectData: project),
                                    )
                                    : null,
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(
                                  "Groom",
                                  "${project['groom_name'] ?? '-'} \nParents: ${project['groom_parents'] ?? '-'}",
                                  scaleFactor,
                                ),
                                const SizedBox(height: 10),
                                _buildInfoRow(
                                  "Bride",
                                  "${project['bride_name'] ?? '-'} \nParents: ${project['bride_parents'] ?? '-'}",
                                  scaleFactor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- BARIS 2: PROGRESS & BUDGET ---
                  IntrinsicHeight(
                    child: ResponsiveRowColumn(
                      layout:
                          isMobile
                              ? ResponsiveRowColumnType.COLUMN
                              : ResponsiveRowColumnType.ROW,
                      rowCrossAxisAlignment: CrossAxisAlignment.start,
                      columnSpacing: 10,
                      rowSpacing: 20,
                      children: [
                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Progress Summary',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            content: StreamBuilder(
                              stream: supabase
                                  .from('tasks')
                                  .stream(primaryKey: ['id'])
                                  .eq('project_id', widget.projectId!),
                              builder: (context, taskSnapshot) {
                                if (taskSnapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const SizedBox(
                                    height: 250,
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }

                                final tasks = taskSnapshot.data ?? [];
                                int total = tasks.length;
                                int completed = 0;
                                int progress = 0;
                                int todo = 0;

                                for (var t in tasks) {
                                  String status = (t['status'] ?? '')
                                      .toString()
                                      .toLowerCase()
                                      .trim()
                                      .replaceAll(' ', '_');
                                  if (status == 'completed' || status == 'done')
                                    completed++;
                                  else if (status == 'in_progress' ||
                                      status == 'ongoing')
                                    progress++;
                                  else
                                    todo++;
                                }

                                double completedPercent =
                                    total == 0 ? 0 : (completed / total) * 100;
                                double onProgressPercent =
                                    total == 0 ? 0 : (progress / total) * 100;
                                double todoPercent =
                                    total == 0 ? 100 : (todo / total) * 100;

                                return Column(
                                  children: [
                                    SizedBox(
                                      height: 200,
                                      child:
                                          total == 0
                                              ? Center(
                                                child: Text(
                                                  "No Data",
                                                  style: TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 12 * scaleFactor,
                                                  ),
                                                ),
                                              )
                                              : PieChart(
                                                PieChartData(
                                                  sectionsSpace: 0,
                                                  centerSpaceRadius: 40,
                                                  sections: [
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffE673B2,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 0
                                                              : completedPercent,
                                                      title:
                                                          "${completedPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffAF9FC1,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 0
                                                              : onProgressPercent,
                                                      title:
                                                          "${onProgressPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                    PieChartSectionData(
                                                      color: const Color(
                                                        0xffDDC1C1,
                                                      ),
                                                      value:
                                                          total == 0
                                                              ? 1
                                                              : todoPercent,
                                                      title:
                                                          "${todoPercent.toStringAsFixed(0)}%",
                                                      titleStyle:
                                                          const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                      radius: 45,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                    ),
                                    const SizedBox(height: 20),
                                    Wrap(
                                      spacing: 16,
                                      runSpacing: 10,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        _legendItem(
                                          const Color(0xffE673B2),
                                          "Completed",
                                          "$completed",
                                        ),
                                        _legendItem(
                                          const Color(0xffAF9FC1),
                                          "On Progress",
                                          "$progress",
                                        ),
                                        _legendItem(
                                          const Color(0xffDDC1C1),
                                          "To Do",
                                          "$todo",
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        ResponsiveRowColumnItem(
                          rowFlex: 1,
                          child: _buildCard(
                            title: 'Budget Summary',
                            scaleFactor: scaleFactor,
                            isMobile: isMobile,
                            content: StreamBuilder(
                              stream: supabase
                                  .from('budgets')
                                  .stream(primaryKey: ['id'])
                                  .eq('project_id', widget.projectId!),
                              builder: (context, budgetSnapshot) {
                                double totalUsed = 0;
                                if (budgetSnapshot.hasData) {
                                  for (var item in budgetSnapshot.data!) {
                                    totalUsed += (item['actual_cost'] ?? 0);
                                  }
                                }
                                double limit =
                                    (project['total_budget_limit'] ?? 0)
                                        .toDouble();
                                double percent =
                                    limit == 0
                                        ? 0
                                        : (totalUsed / limit).clamp(0.0, 1.0);

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 40,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(totalUsed)} / ${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(limit)}",
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: LinearProgressIndicator(
                                          value: percent,
                                          minHeight: 15,
                                          backgroundColor: Colors.grey[200],
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                percent > 1.0
                                                    ? Colors.red
                                                    : const Color(0xffF799BB),
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        "Used: ${(percent * 100).toStringAsFixed(1)}%",
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // --- BARIS 3: LATEST ACTIVITY ---
                  _buildLatestActivitySection(
                    widget.projectId!,
                    isMobile,
                    scaleFactor,
                  ),

                  const SizedBox(height: 20),

                  // --- BARIS 4: ACTIVE TEAM ---
                  _buildActiveTeamSection(
                    widget.projectId!,
                    isMobile,
                    scaleFactor,
                    canEdit,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLatestActivitySection(
    String projectId,
    bool isMobile,
    double scale,
  ) {
    return StreamBuilder(
      stream: supabase
          .from('tasks')
          .stream(primaryKey: ['id'])
          .eq('project_id', projectId)
          .order('updated_at')
          .limit(5),
      builder: (context, snapshot) {
        List<Widget> activityWidgets = [];
        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          final tasks = snapshot.data!;
          tasks.sort(
            (a, b) => (b['updated_at'] ?? '').compareTo(a['updated_at'] ?? ''),
          );
          for (var task in tasks) {
            final dateStr =
                task['updated_at'] != null
                    ? DateFormat(
                      'dd MMM HH:mm',
                    ).format(DateTime.parse(task['updated_at']))
                    : '-';

            // --- PERBAIKAN LOGIC DISPLAY STATUS ---
            String rawStatus = (task['status'] ?? '').toString();
            String displayStatus;

            // Jika status 'todo', paksa jadi 'TO DO' (pakai spasi)
            if (rawStatus.toLowerCase() == 'todo') {
              displayStatus = 'TO DO';
            } else {
              // Sisanya (in_progress, completed, dll) replace underscore & uppercase
              displayStatus = rawStatus.replaceAll('_', ' ').toUpperCase();
            }

            activityWidgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  "• Task ${task['title']} status is updated to $displayStatus ($dateStr)",
                  style: TextStyle(fontSize: 14 * scale, color: Colors.black87),
                ),
              ),
            );
          }
        } else {
          activityWidgets.add(
            Text(
              "No recent activity.",
              style: TextStyle(color: Colors.grey, fontSize: 14 * scale),
            ),
          );
        }
        return _buildCard(
          title: "Latest Activity",
          scaleFactor: scale,
          isMobile: isMobile,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: activityWidgets,
          ),
        );
      },
    );
  }

  // UPDATE: Active Team (Ada parameter canEdit)
  Widget _buildActiveTeamSection(
    String projectId,
    bool isMobile,
    double scale,
    bool canEdit,
  ) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchActiveTeam(projectId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        final teamMembers = snapshot.data!;
        return _buildCard(
          title: "Active Team",
          scaleFactor: scale,
          isMobile: isMobile,
          // LOGIC: Tombol tambah (+) hanya muncul jika canEdit = true
          extraAction:
              canEdit
                  ? IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () async {
                      await showDialog(
                        context: context,
                        builder:
                            (_) => AddTeamToProjectDialog(projectId: projectId),
                      );
                      setState(() {});
                    },
                  )
                  : null,
          content:
              teamMembers.isEmpty
                  ? Text(
                    "- No team members yet -",
                    style: TextStyle(color: Colors.grey, fontSize: 14 * scale),
                  )
                  : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children:
                        teamMembers.map((member) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "• ",
                                  style: TextStyle(
                                    fontSize: 16 * scale,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xff2B3674),
                                  ),
                                ),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: "${member['name']} ",
                                          style: TextStyle(
                                            fontSize: 14 * scale,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                            fontFamily:
                                                GoogleFonts.montserrat()
                                                    .fontFamily,
                                          ),
                                        ),
                                        TextSpan(
                                          text: "(${member['role']})",
                                          style: TextStyle(
                                            fontSize: 12 * scale,
                                            color: Colors.grey,
                                            fontFamily:
                                                GoogleFonts.montserrat()
                                                    .fontFamily,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                  ),
        );
      },
    );
  }

  Widget _buildCard({
    required String title,
    required double scaleFactor,
    required bool isMobile,
    required Widget content,
    VoidCallback? onEdit, // Jika null, tombol tidak muncul
    Widget? extraAction, // Jika null, widget tidak muncul
  }) {
    return Container(
      padding: EdgeInsets.all(20 * scaleFactor),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xffA0A0A0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 4,
            offset: Offset(0, 2),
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
                title,
                style: TextStyle(
                  fontSize: 16 * scaleFactor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  if (extraAction != null) extraAction,
                  if (onEdit != null)
                    IconButton(
                      icon: const Icon(
                        Icons.edit,
                        size: 18,
                        color: Colors.grey,
                      ),
                      onPressed: onEdit,
                    ),
                ],
              ),
            ],
          ),
          const Divider(height: 20, color: Colors.grey),
          content,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, double scale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            fontSize: 12 * scale,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(fontSize: 14 * scale, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

// --- INTERNAL CLASS 1: Edit Event ---
class editEvent extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const editEvent({super.key, required this.projectData});
  @override
  State<editEvent> createState() => _editEventState();
}

class _editEventState extends State<editEvent> {
  final _ceremonyVenue = TextEditingController();
  final _ceremonyTime = TextEditingController();
  final _receptionVenue = TextEditingController();
  final _receptionTime = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ceremonyVenue.text =
        widget.projectData['ceremony_venue'] ??
        widget.projectData['venue_location'] ??
        '';
    _ceremonyTime.text = widget.projectData['ceremony_time'] ?? '';
    _receptionVenue.text = widget.projectData['reception_venue'] ?? '';
    _receptionTime.text = widget.projectData['reception_time'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'ceremony_venue': _ceremonyVenue.text,
            'ceremony_time': _ceremonyTime.text,
            'reception_venue': _receptionVenue.text,
            'reception_time': _receptionTime.text,
          })
          .eq('id', widget.projectData['id']);

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = MediaQuery.of(context).size.width;
        final scale = isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * scale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: _labelText('Edit Project Details', scale)),
                    SizedBox(height: 30),
                    _labelText('HOLY MATRIMONY / AKAD', scale),
                    SizedBox(height: 5),
                    _inputText(_ceremonyVenue, 'Venue', scale),
                    SizedBox(height: 10),
                    _inputText(
                      _ceremonyTime,
                      'Time (e.g. 08:00 - 10:00)',
                      scale,
                    ),
                    SizedBox(height: 20),
                    _labelText('RECEPTION', scale),
                    SizedBox(height: 5),
                    _inputText(_receptionVenue, 'Venue', scale),
                    SizedBox(height: 10),
                    _inputText(
                      _receptionTime,
                      'Time (e.g. 11:00 - 13:00)',
                      scale,
                    ),
                    SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xffD5D4DF),
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * scale,
                              horizontal: 16 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            'CANCEL',
                            style: TextStyle(
                              fontSize: 12 * scale,
                              color: Color(0xff5E5757),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xffE673B2),
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * scale,
                              horizontal: 16 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            'SAVE CHANGES',
                            style: TextStyle(
                              fontSize: 12 * scale,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Color(0xffEFE8F3),
      ),
    );
  }
}

// --- INTERNAL CLASS 2: Client Info ---
class clientInfo extends StatefulWidget {
  final Map<String, dynamic> projectData;
  const clientInfo({super.key, required this.projectData});
  @override
  State<clientInfo> createState() => _clientInfoState();
}

class _clientInfoState extends State<clientInfo> {
  final _groomName = TextEditingController();
  final _brideName = TextEditingController();
  final _groomParents = TextEditingController();
  final _brideParents = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _groomName.text = widget.projectData['groom_name'] ?? '';
    _brideName.text = widget.projectData['bride_name'] ?? '';
    _groomParents.text = widget.projectData['groom_parents'] ?? '';
    _brideParents.text = widget.projectData['bride_parents'] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client
          .from('projects')
          .update({
            'groom_name': _groomName.text,
            'bride_name': _brideName.text,
            'groom_parents': _groomParents.text,
            'bride_parents': _brideParents.text,
          })
          .eq('id', widget.projectData['id']);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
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
            isMobile
                ? 1.0
                : (MediaQuery.of(context).size.width / 1200).clamp(0.75, 1.0);
        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * scale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(child: _labelText('Edit Client Information', scale)),
                    SizedBox(height: 30),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _labelText('Groom Name', scale),
                              _inputText(_groomName, 'Groom Name', scale),
                            ],
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _labelText('Bride Name', scale),
                              _inputText(_brideName, 'Bride Name', scale),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 30),
                    _labelText('GROOM PARENTS', scale),
                    SizedBox(height: 5),
                    _inputText(_groomParents, 'Groom Parents', scale),
                    SizedBox(height: 30),
                    _labelText('BRIDE PARENTS', scale),
                    SizedBox(height: 5),
                    _inputText(_brideParents, 'Bride Parents', scale),
                    SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xffD5D4DF),
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * scale,
                              horizontal: 16 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            'CANCEL',
                            style: TextStyle(
                              fontSize: 12 * scale,
                              color: Color(0xff5E5757),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xffE673B2),
                            padding: EdgeInsets.symmetric(
                              vertical: 20 * scale,
                              horizontal: 16 * scale,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: Text(
                            'SAVE CHANGES',
                            style: TextStyle(
                              fontSize: 12 * scale,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _labelText(String text, double scale) {
    return Text(
      text,
      style: TextStyle(fontSize: 14 * scale, color: Colors.black),
    );
  }

  Widget _inputText(
    TextEditingController controller,
    String hintText,
    double scale,
  ) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey, fontSize: 14 * scale),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Color(0xffEFE8F3),
      ),
    );
  }
}
