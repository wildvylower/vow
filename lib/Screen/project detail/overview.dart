import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:pie_chart/pie_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vow_web/widgets/add_team_to_project_dialog.dart';

class Overview extends StatefulWidget {
  final String? projectId;
  const Overview({super.key, this.projectId});

  @override
  State<Overview> createState() => _OverviewState();
}

class _OverviewState extends State<Overview> {
  Future<List<Map<String, dynamic>>> _fetchActiveTeam(
    String projectId,
    String creatorId,
  ) async {
    final supabase = Supabase.instance.client;
    try {
      // 1. Ambil Member dari tabel project_members
      final members = await supabase
          .from('project_members')
          .select('user_id, profiles(full_name)')
          .eq('project_id', projectId);

      // 2. Ambil Creator (Manager)
      final project =
          await supabase
              .from('projects')
              .select('created_by, profiles:created_by(full_name)')
              .eq('id', projectId)
              .single();

      List<Map<String, dynamic>> result = [];

      // Masukkan Manager
      if (project['profiles'] != null) {
        result.add({'full_name': project['profiles']['full_name']});
      }

      // Masukkan Member Lain
      for (var m in members) {
        if (m['profiles'] != null) {
          // Cek duplikasi
          if (!result.any(
            (r) => r['full_name'] == m['profiles']['full_name'],
          )) {
            result.add({'full_name': m['profiles']['full_name']});
          }
        }
      }
      return result;
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    if (widget.projectId == null) {
      return const Center(child: Text("No project selected"));
    }

    return StreamBuilder(
      stream: Supabase.instance.client
          .from('projects')
          .stream(primaryKey: ['id'])
          .eq('id', widget.projectId!),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty)
          return const Center(child: Text("Data not found"));

        final project = snapshot.data!.first;
        final String creatorId = project['created_by'] ?? '';

        return StreamBuilder(
          stream: Supabase.instance.client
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
            double limit = (project['total_budget_limit'] ?? 0).toDouble();
            double percent =
                limit == 0 ? 0 : (totalUsed / limit).clamp(0.0, 1.0);

            return LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final scaleFactor =
                    isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);
                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                onEdit:
                                    () => showDialog(
                                      context: context,
                                      builder:
                                          (_) =>
                                              editEvent(projectData: project),
                                    ),
                                content: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildInfoRow(
                                      "Ceremony",
                                      "${project['ceremony_venue'] ?? '-'} \n${project['ceremony_time'] ?? '-'}",
                                      isMobile,
                                      scaleFactor,
                                    ),
                                    const SizedBox(height: 10),
                                    _buildInfoRow(
                                      "Reception",
                                      "${project['reception_venue'] ?? '-'} \n${project['reception_time'] ?? '-'}",
                                      isMobile,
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
                                    () => showDialog(
                                      context: context,
                                      builder:
                                          (_) =>
                                              clientInfo(projectData: project),
                                    ),
                                content: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildInfoRow(
                                      "Groom",
                                      "${project['groom_name'] ?? '-'} \nParents: ${project['groom_parents'] ?? '-'}",
                                      isMobile,
                                      scaleFactor,
                                    ),
                                    const SizedBox(height: 10),
                                    _buildInfoRow(
                                      "Bride",
                                      "${project['bride_name'] ?? '-'} \nParents: ${project['bride_parents'] ?? '-'}",
                                      isMobile,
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
                                content: SizedBox(
                                  height: 250,
                                  child: PieChart(
                                    chartRadius: 180 * scaleFactor,
                                    dataMap: const {
                                      "Done": 5,
                                      "On-Progress": 3,
                                      "To-Do": 2,
                                    },
                                    colorList: const [
                                      Colors.green,
                                      Colors.orange,
                                      Colors.grey,
                                    ],
                                    chartType: ChartType.ring,
                                    ringStrokeWidth: 30,
                                    legendOptions: const LegendOptions(
                                      legendPosition: LegendPosition.bottom,
                                      showLegendsInRow: true,
                                    ),
                                    chartValuesOptions:
                                        const ChartValuesOptions(
                                          showChartValues: false,
                                        ),
                                  ),
                                ),
                              ),
                            ),
                            ResponsiveRowColumnItem(
                              rowFlex: 1,
                              child: _buildCard(
                                title: 'Budget Summary',
                                scaleFactor: scaleFactor,
                                isMobile: isMobile,
                                content: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 80),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(totalUsed)} / ${NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0).format(limit)}",
                                        style: TextStyle(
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
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      _buildLatestActivitySection(
                        widget.projectId!,
                        isMobile,
                        scaleFactor,
                      ),

                      const SizedBox(height: 20),

                      _buildActiveTeamSection(
                        widget.projectId!,
                        creatorId,
                        isMobile,
                        scaleFactor,
                      ),

                      const SizedBox(height: 20),
                    ],
                  ),
                );
              },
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
      stream: Supabase.instance.client
          .from('tasks')
          .stream(primaryKey: ['id'])
          .eq('project_id', projectId)
          .order('updated_at')
          .limit(10),
      builder: (context, snapshot) {
        List<Widget> activityWidgets = [];

        if (snapshot.hasData && snapshot.data!.isNotEmpty) {
          final tasks = snapshot.data!;
          tasks.sort(
            (a, b) => (b['updated_at'] ?? '').compareTo(a['updated_at'] ?? ''),
          );

          final recentTasks = tasks.take(5);

          for (var task in recentTasks) {
            final date = DateTime.parse(task['updated_at']);
            final dateStr = DateFormat('dd MMM HH:mm').format(date);

            activityWidgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  "• Task '${task['title']}' status updated to '${task['status']}' ($dateStr)",
                  style: TextStyle(fontSize: 14 * scale, color: Colors.black87),
                ),
              ),
            );
          }
        } else {
          activityWidgets.add(
            Text(
              "No recent activity found.",
              style: TextStyle(color: Colors.grey, fontSize: 14 * scale),
            ),
          );
        }

        return _buildCard(
          title: "Latest Activity",
          scaleFactor: scale,
          isMobile: isMobile,
          content: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            constraints: const BoxConstraints(maxHeight: 150),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: activityWidgets,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveTeamSection(
    String projectId,
    String creatorId,
    bool isMobile,
    double scale,
  ) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchActiveTeam(projectId, creatorId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(); // Loading silent

        final teamMembers = snapshot.data!;

        return _buildCard(
          title: "Active Team",
          scaleFactor: scale,
          isMobile: isMobile,
          extraAction: IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () async {
              await showDialog(
                context: context,
                // Gunakan projectId dari parameter fungsi ini agar aman
                builder: (_) => AddTeamToProjectDialog(projectId: projectId),
              );
              setState(() {}); // Refresh UI
            },
          ),
          content: Wrap(
            spacing: 10,
            runSpacing: 10,
            children:
                teamMembers.map((member) {
                  return Chip(
                    avatar: CircleAvatar(
                      backgroundColor: const Color(0xffF799BB),
                      child: Text(
                        (member['full_name'] ?? 'U')[0].toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12 * scale,
                        ),
                      ),
                    ),
                    label: Text(
                      member['full_name'] ?? 'Unknown',
                      style: TextStyle(fontSize: 12 * scale),
                    ),
                    backgroundColor: const Color(0xffEFE8F3),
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
    VoidCallback? onEdit,
    Widget? extraAction,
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

  Widget _buildInfoRow(
    String label,
    String value,
    bool isMobile,
    double scale,
  ) {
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
                  _inputText(_ceremonyTime, 'Time (e.g. 08:00 - 10:00)', scale),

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffD5D4DF),
                          padding:
                              isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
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
                            fontSize: isMobile ? 12 : 12 * scale,
                            color: Color(0xff5E5757),
                          ),
                        ),
                      ),

                      SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffE673B2),
                          padding:
                              isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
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
                            fontSize: isMobile ? 12 : 12 * scale,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: _labelText('Edit Client Information', scale)),

                  SizedBox(height: 30),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffD5D4DF),
                          padding:
                              isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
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
                            fontSize: isMobile ? 12 : 12 * scale,
                            color: Color(0xff5E5757),
                          ),
                        ),
                      ),

                      SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xffE673B2),
                          padding:
                              isMobile
                                  ? EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  )
                                  : EdgeInsets.symmetric(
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
                            fontSize: isMobile ? 12 : 12 * scale,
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

// import 'package:flutter/material.dart';
// import 'package:responsive_framework/responsive_framework.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// import 'package:super_bullet_list/bullet_list.dart';
// import 'package:gap/gap.dart';
// import 'package:pie_chart/pie_chart.dart';
// import 'package:linear_progress_bar/linear_progress_bar.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:intl/intl.dart';
// import 'package:vow_web/widgets/searchBar.dart';

// import 'package:vow_web/widgets/edit_client_info_dialog.dart';
// import 'package:vow_web/widgets/edit_event_details_dialog.dart';
// // import 'package:vow_web/widgets/add_client_modal.dart';

// class Overview extends StatefulWidget {
//   // Tambahkan parameter projectId agar tahu data mana yang diambil
//   final String? projectId;
//   const Overview({super.key, this.projectId});

//   @override
//   State<Overview> createState() => _OverviewState();
// }

// class overviewState extends State<Overview> {
//   late TextEditingController eventDetails1;
//   late TextEditingController eventDetails2;

//   @override
//   void initState() {
//     super.initState();
//     eventDetails1 = TextEditingController();
//     eventDetails2 = TextEditingController();
//   }

//   @override
//   void dispose() {
//     eventDetails1.dispose();
//     eventDetails2.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isMobile = ResponsiveBreakpoints.of(context).isMobile;

//     return SizedBox(
//       width: double.infinity,
//       child: LayoutBuilder(
//         builder: (context, constraints) {
//           // Hitung scale factor berdasarkan lebar available
//           final availableWidth = constraints.maxWidth;
//           final scaleFactor =
//               isMobile
//                   ? 1.0 // Full size untuk mobile
//                   : (availableWidth / 1200).clamp(0.75, 1.0);
//           return SingleChildScrollView(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisAlignment: MainAxisAlignment.start,
//               children: [
//                 //supaya tinggi row sama
//                 IntrinsicHeight(
//                   child: ResponsiveRowColumn(
//                     layout:
//                         isMobile
//                             ? ResponsiveRowColumnType.COLUMN
//                             : ResponsiveRowColumnType.ROW,
//                     rowMainAxisAlignment: MainAxisAlignment.start,
//                     rowCrossAxisAlignment: CrossAxisAlignment.stretch,
//                     columnSpacing: 10,
//                     rowSpacing: 10,
//                     children: [
//                       //row atas
//                       ResponsiveRowColumnItem(
//                         rowFlex: 2,
//                         child: EventDetails(scaleFactor, isMobile),
//                       ),
//                       ResponsiveRowColumnItem(
//                         rowFlex: 3,
//                         child: ClientInfo(scaleFactor, isMobile),
//                       ),
//                     ],
//                   ),
//                 ),

//                 SizedBox(height: 10),
//                 // tengah
//                 IntrinsicHeight(
//                   child: ResponsiveRowColumn(
//                     layout:
//                         isMobile
//                             ? ResponsiveRowColumnType.COLUMN
//                             : ResponsiveRowColumnType.ROW,
//                     rowMainAxisAlignment: MainAxisAlignment.start,
//                     rowCrossAxisAlignment: CrossAxisAlignment.stretch,
//                     columnCrossAxisAlignment: CrossAxisAlignment.start,
//                     columnSpacing: 10,
//                     rowSpacing: 10,
//                     children: [
//                       ResponsiveRowColumnItem(
//                         rowFlex: 1,
//                         child: Progres(scaleFactor, isMobile),
//                       ),
//                       ResponsiveRowColumnItem(
//                         rowFlex: 2,
//                         child: budgetSummary(scaleFactor, isMobile),
//                       ),
//                     ],
//                   ),
//                 ),

//                 SizedBox(height: 10),
//                 //latest activity
//                 latestActivity(scaleFactor, isMobile),

//                 SizedBox(height: 10),
//                 //active team
//                 teamMember(scaleFactor, isMobile),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }

//   //event details
//   Widget EventDetails(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.start,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   'Event Details',
//                   style: TextStyle(
//                     fontSize: isMobile ? 12 : 14 * effectiveScale,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//               SizedBox(width: 10),
//               GestureDetector(
//                 onTap: () {
//                   showDialog(
//                     context: context,
//                     barrierDismissible: true,
//                     builder: (context) {
//                       return popupEventDdetails(scale, isMobile);
//                     },
//                   );
//                 },
//                 child: FaIcon(
//                   FontAwesomeIcons.pencil,
//                   size: isMobile ? 12 : 14 * effectiveScale,
//                 ),
//               ),
//             ],
//           ),

//           SizedBox(height: 20),
//           Text(
//             'Pemberkatan :',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//           ),
//           SizedBox(height: 8),
//           SuperBulletList(
//             isOrdered: false,
//             separator: SizedBox(height: 8 * scale),
//             items: [
//               Text(
//                 'Gereja Pantekosta di Indonesia, Magelang',
//                 style: TextStyle(fontSize: 14 * scale, color: Colors.black),
//               ),
//               Text(
//                 '18 Juni 2025 | 10:00 - 12:00',
//                 style: TextStyle(fontSize: 14 * scale, color: Colors.black),
//               ),
//             ],
//             iconColor: Colors.black,
//             iconSize: 6 * scale,
//           ),

//           SizedBox(height: 20),
//           Text(
//             'Resepsi :',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//           ),
//           SizedBox(height: 8),
//           SuperBulletList(
//             isOrdered: false,
//             separator: SizedBox(height: 8 * scale),
//             items: [
//               Text(
//                 'Gedung Serba Guna, Magelang',
//                 style: TextStyle(fontSize: 14 * scale, color: Colors.black),
//               ),
//               Text(
//                 '18 Juni 2025 | 13:00 - 15:00',
//                 style: TextStyle(fontSize: 14 * scale, color: Colors.black),
//               ),
//             ],
//             iconColor: Colors.black,
//             iconSize: 6 * scale,
//           ),
//         ],
//       ),
//     );
//   }

//   //client info
//   Widget ClientInfo(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.start,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   'Client Information',
//                   style: TextStyle(
//                     fontSize: isMobile ? 12 : 14 * effectiveScale,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),

//               SizedBox(width: 10),
//               FaIcon(
//                 FontAwesomeIcons.pencil,
//                 size: isMobile ? 12 : 14 * effectiveScale,
//               ),
//             ],
//           ),
//           SizedBox(height: 20),
//           Text(
//             'Mempelai Pria: Adam Adam \nAyah: Adam Ayah \nIbu: Adam Ibu \nAdik: Adam Adik',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//           ),
//           SizedBox(height: 10),
//           Text(
//             'Mempelai Wanita: Eve Vev \nAyah: Vev Ayah \nIbu: Vev Ibu \nKakak: Eve Vev Eve \nAdik: Vev Eve',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget Progres(double scale, bool isMobile) {
//     Map<String, double> dataMap = {"Done": 60, "On Progress": 30, "To Do": 10};
//     final effectiveScale = isMobile ? 1.0 : scale;
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Progress Summary',
//             style: TextStyle(
//               fontSize: isMobile ? 12 : 14 * effectiveScale,
//               fontWeight: FontWeight.bold,
//             ),
//             overflow: TextOverflow.ellipsis,
//           ),
//           SizedBox(height: 20),
//           SizedBox(
//             height: 250,
//             child: PieChart(
//               dataMap: dataMap,
//               chartRadius: 180 * effectiveScale,
//               colorList: [
//                 Color(0xffDDC1C1),
//                 Color(0xffAF9FC1),
//                 Color(0xffDB6978),
//               ],
//               initialAngleInDegree: 0,
//               chartType: ChartType.ring,
//               ringStrokeWidth: 30,
//               legendOptions: LegendOptions(
//                 legendShape: BoxShape.circle,
//                 legendPosition: LegendPosition.bottom,
//                 showLegendsInRow: true,
//                 legendTextStyle: TextStyle(
//                   fontSize: isMobile ? 12 : 14 * effectiveScale,
//                 ),
//               ),
//               chartValuesOptions: ChartValuesOptions(showChartValues: false),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   //budget summary
//   Widget budgetSummary(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;
//     /**untuk formating rupiah nnt kl udh disambungin database
//     * String formatCurrency(double value) {
//     final NumberFormat formatter = NumberFormat.currency(
//       locale: 'id_ID',
//       symbol: 'Rp ',
//       decimalDigits: 0,
//     );
//     return formatter.format(value);
//   }**/
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Budget Summary',
//             style: TextStyle(
//               fontSize: isMobile ? 12 : 14 * effectiveScale,
//               fontWeight: FontWeight.bold,
//             ),
//             overflow: TextOverflow.ellipsis,
//           ),
//           SizedBox(height: 80),
//           Center(
//             child: Column(
//               children: [
//                 Text(
//                   'Rp 80.000.000 / Rp 100.000.000',
//                   style: TextStyle(
//                     fontSize: isMobile ? 16 : 20 * effectiveScale,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//                 LinearProgressBar(
//                   maxSteps: 10,
//                   currentStep: 7,
//                   progressType: LinearProgressBar.progressTypeLinear,
//                   progressColor: Color(0xff917492),
//                   backgroundColor: Color(0xffEDEDED),
//                   minHeight: 10 * effectiveScale,
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ],
//             ),
//           ),
//           SizedBox(height: 60),
//           Text(
//             'Total Estimasi',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//             overflow: TextOverflow.ellipsis,
//           ),
//           Text(
//             'Total Pengeluaran',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//             overflow: TextOverflow.ellipsis,
//           ),
//           Text(
//             'Sisa Anggaran',
//             style: TextStyle(fontSize: isMobile ? 12 : 14 * effectiveScale),
//             overflow: TextOverflow.ellipsis,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget latestActivity(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       constraints: BoxConstraints(maxHeight: 200 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'Latest Activity',
//             style: TextStyle(
//               fontSize: isMobile ? 12 : 14 * effectiveScale,
//               fontWeight: FontWeight.bold,
//             ),
//             overflow: TextOverflow.ellipsis,
//           ),
//           Divider(color: Colors.grey, thickness: 1),
//           Expanded(
//             child: Scrollbar(
//               thumbVisibility: false,
//               child: SingleChildScrollView(
//                 child: SuperBulletList(
//                   isOrdered: false,
//                   separator: Gap(8 * scale),
//                   items: [
//                     Text(
//                       'Completed task "Design Homepage"',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       'Added new member to Project Alpha',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       'Updated deadline for Project Beta',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       'Commented on task "Fix Bug #123"',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       'Commented on task "Fix Bug #123"',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       'Commented on task "Fix Bug #123"',
//                       style: TextStyle(
//                         fontSize: 14 * scale,
//                         color: Colors.black,
//                       ),
//                     ),
//                   ],
//                   iconColor: Colors.black,
//                   iconSize: 6 * scale,
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget teamMember(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;
//     return Container(
//       padding: EdgeInsets.all(14 * effectiveScale),
//       constraints: BoxConstraints(minHeight: 150 * effectiveScale),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Color(0xffA0A0A0), width: 1),
//       ),
//       width: double.infinity,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Expanded(
//                 child: Text(
//                   'Active Team',
//                   style: TextStyle(
//                     fontSize: isMobile ? 12 : 14 * effectiveScale,
//                     fontWeight: FontWeight.bold,
//                   ),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//               SizedBox(width: 10),
//               GestureDetector(
//                 onTap: () {
//                   showDialog(
//                     context: context,
//                     barrierDismissible: true,
//                     builder: (context) {
//                       return popupProjectTeam(scale, isMobile);
//                     },
//                   );
//                 },
//                 child: FaIcon(
//                   FontAwesomeIcons.pencil,
//                   size: isMobile ? 12 : 14 * effectiveScale,
//                 ),
//               ),
//             ],
//           ),

//           Divider(color: Colors.grey, thickness: 1),
//           SuperBulletList(
//             isOrdered: false,
//             separator: Gap(8 * effectiveScale),
//             items: [
//               Text(
//                 'sumbul',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//               Text(
//                 'syahrul',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//               Text(
//                 'sambal',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//               Text(
//                 'joni',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//               Text(
//                 'jini',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//               Text(
//                 'jena',
//                 style: TextStyle(
//                   fontSize: 14 * effectiveScale,
//                   color: Colors.black,
//                 ),
//               ),
//             ],
//             iconColor: Colors.black,
//             iconSize: 6 * effectiveScale,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget popupEventDdetails(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;

//     return Dialog(
//       insetPadding:
//           isMobile
//               ? EdgeInsets.zero
//               : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
//       child: Container(
//         padding: EdgeInsets.all(20 * effectiveScale),
//         width: isMobile ? double.infinity : 600 * scale,
//         height: isMobile ? double.infinity : null,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius:
//               isMobile ? BorderRadius.zero : BorderRadius.circular(20),
//         ),
//         child: SafeArea(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Center(
//                 child: Text(
//                   'Edit Event Details',
//                   style: TextStyle(
//                     fontSize: 14 * effectiveScale,
//                     color: Colors.black,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),

//               SizedBox(height: 30),

//               Expanded(
//                 child: SingleChildScrollView(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Expanded(
//                             child: Text(
//                               'PEMBERKATAN',
//                               style: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Colors.black,
//                               ),
//                             ),
//                           ),

//                           FaIcon(
//                             FontAwesomeIcons.pencil,
//                             size: 14 * effectiveScale,
//                           ),
//                         ],
//                       ),

//                       SizedBox(height: 5),
//                       TextFormField(
//                         minLines: 6,
//                         maxLines: null,
//                         controller: eventDetails1,
//                         decoration: InputDecoration(
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),

//                           filled: true,
//                           fillColor: Color(0xffEFE8F3),
//                         ),
//                         onChanged: (value) {},
//                       ),

//                       SizedBox(height: 20),

//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Expanded(
//                             child: Text(
//                               'RESEPSI',
//                               style: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Colors.black,
//                               ),
//                             ),
//                           ),
//                           FaIcon(
//                             FontAwesomeIcons.pencil,
//                             size: 14 * effectiveScale,
//                           ),
//                         ],
//                       ),
//                       TextFormField(
//                         minLines: 6,
//                         maxLines: null,
//                         controller: eventDetails2,
//                         decoration: InputDecoration(
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),

//                           filled: true,
//                           fillColor: Color(0xffEFE8F3),
//                         ),
//                         onChanged: (value) {},
//                       ),

//                       SizedBox(height: 30),

//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.end,
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           ElevatedButton(
//                             onPressed: () {
//                               Navigator.pop(context);
//                             },
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Color(0xffD5D4DF),
//                               padding:
//                                   isMobile
//                                       ? EdgeInsets.symmetric(
//                                         horizontal: 12,
//                                         vertical: 12,
//                                       )
//                                       : EdgeInsets.symmetric(
//                                         vertical: 20 * effectiveScale,
//                                         horizontal: 16 * effectiveScale,
//                                       ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(5),
//                               ),
//                             ),
//                             child: Text(
//                               'CANCEL',
//                               style: TextStyle(
//                                 fontSize: isMobile ? 12 : 12 * effectiveScale,
//                                 color: Color(0xff5E5757),
//                               ),
//                             ),
//                           ),

//                           SizedBox(width: 10),
//                           ElevatedButton(
//                             onPressed: () {
//                               //tambahin logic utk simpan ke database
//                             },
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Color(0xffE673B2),
//                               padding:
//                                   isMobile
//                                       ? EdgeInsets.symmetric(
//                                         horizontal: 12,
//                                         vertical: 12,
//                                       )
//                                       : EdgeInsets.symmetric(
//                                         vertical: 20 * effectiveScale,
//                                         horizontal: 16 * effectiveScale,
//                                       ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(5),
//                               ),
//                             ),
//                             child: Text(
//                               'SAVE CHANGES',
//                               style: TextStyle(
//                                 fontSize: isMobile ? 12 : 12 * effectiveScale,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget popupEditClient(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;

//     return Dialog(
//       insetPadding:
//           isMobile
//               ? EdgeInsets.zero
//               : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
//       child: Container(
//         padding: EdgeInsets.all(20 * effectiveScale),
//         width: isMobile ? double.infinity : 600 * scale,
//         height: isMobile ? double.infinity : null,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius:
//               isMobile ? BorderRadius.zero : BorderRadius.circular(20),
//         ),
//         child: SafeArea(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Center(
//                 child: Text(
//                   'Edit Event Details',
//                   style: TextStyle(
//                     fontSize: 14 * effectiveScale,
//                     color: Colors.black,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),

//               SizedBox(height: 30),

//               Expanded(
//                 child: SingleChildScrollView(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Expanded(
//                             child: Text(
//                               'PEMBERKATAN',
//                               style: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Colors.black,
//                               ),
//                             ),
//                           ),

//                           FaIcon(
//                             FontAwesomeIcons.pencil,
//                             size: 14 * effectiveScale,
//                           ),
//                         ],
//                       ),

//                       SizedBox(height: 5),
//                       TextFormField(
//                         minLines: 6,
//                         maxLines: null,
//                         controller: eventDetails1,
//                         decoration: InputDecoration(
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),

//                           filled: true,
//                           fillColor: Color(0xffEFE8F3),
//                         ),
//                         onChanged: (value) {},
//                       ),

//                       SizedBox(height: 20),

//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Expanded(
//                             child: Text(
//                               'RESEPSI',
//                               style: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Colors.black,
//                               ),
//                             ),
//                           ),
//                           FaIcon(
//                             FontAwesomeIcons.pencil,
//                             size: 14 * effectiveScale,
//                           ),
//                         ],
//                       ),
//                       TextFormField(
//                         minLines: 6,
//                         maxLines: null,
//                         controller: eventDetails2,
//                         decoration: InputDecoration(
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(8),
//                             borderSide: BorderSide.none,
//                           ),

//                           filled: true,
//                           fillColor: Color(0xffEFE8F3),
//                         ),
//                         onChanged: (value) {},
//                       ),

//                       SizedBox(height: 30),

//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.end,
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           ElevatedButton(
//                             onPressed: () {
//                               Navigator.pop(context);
//                             },
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Color(0xffD5D4DF),
//                               padding:
//                                   isMobile
//                                       ? EdgeInsets.symmetric(
//                                         horizontal: 12,
//                                         vertical: 12,
//                                       )
//                                       : EdgeInsets.symmetric(
//                                         vertical: 20 * effectiveScale,
//                                         horizontal: 16 * effectiveScale,
//                                       ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(5),
//                               ),
//                             ),
//                             child: Text(
//                               'CANCEL',
//                               style: TextStyle(
//                                 fontSize: isMobile ? 12 : 12 * effectiveScale,
//                                 color: Color(0xff5E5757),
//                               ),
//                             ),
//                           ),

//                           SizedBox(width: 10),
//                           ElevatedButton(
//                             onPressed: () {
//                               //tambahin logic utk simpan ke database
//                             },
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: Color(0xffE673B2),
//                               padding:
//                                   isMobile
//                                       ? EdgeInsets.symmetric(
//                                         horizontal: 12,
//                                         vertical: 12,
//                                       )
//                                       : EdgeInsets.symmetric(
//                                         vertical: 20 * effectiveScale,
//                                         horizontal: 16 * effectiveScale,
//                                       ),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(5),
//                               ),
//                             ),
//                             child: Text(
//                               'SAVE CHANGES',
//                               style: TextStyle(
//                                 fontSize: isMobile ? 12 : 12 * effectiveScale,
//                                 color: Colors.white,
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget popupProjectTeam(double scale, bool isMobile) {
//     final effectiveScale = isMobile ? 1.0 : scale;

//     return Dialog(
//       insetPadding:
//           isMobile
//               ? EdgeInsets.zero
//               : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
//       child: Container(
//         padding: EdgeInsets.all(20 * effectiveScale),
//         width: isMobile ? double.infinity : 600 * scale,
//         height: isMobile ? double.infinity : 600 * scale,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius:
//               isMobile ? BorderRadius.zero : BorderRadius.circular(20),
//         ),
//         child: SafeArea(
//           child: SingleChildScrollView(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Center(
//                   child: Text(
//                     "Manage Project' Team",
//                     style: TextStyle(
//                       fontSize: 14 * effectiveScale,
//                       color: Colors.black,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),

//                 SizedBox(height: 30),

//                 Text(
//                   'ADD TEAM MEMBERS TO THIS PROJECT',
//                   style: TextStyle(
//                     fontSize: 14 * effectiveScale,
//                     color: Colors.black,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),

//                 searchBar(
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(5),
//                     boxShadow: [
//                       BoxShadow(
//                         color: Color(0x10000000),
//                         spreadRadius: 0.3,
//                         blurRadius: 5,
//                         offset: Offset(1, 4),
//                       ),
//                     ],
//                   ),
//                   hintText: 'Search for team members....',
//                 ),

//                 //suggestion nnt deh nunggu database ak malas ganti ganti
//                 SizedBox(height: 30),

//                 Text(
//                   'MEMBER CURRENTLY ON THIS PROJECT',
//                   style: TextStyle(
//                     fontSize: 14 * effectiveScale,
//                     color: Colors.black,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),

//                 member(
//                   effectiveScale,
//                   isMobile,
//                   'images/silly kitty.jpg',
//                   'Syahrul',
//                 ),
//                 member(
//                   effectiveScale,
//                   isMobile,
//                   'images/profile.jpg',
//                   'Sumbul',
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget member(double scale, bool isMobile, String imagePath, String title) {
//     final effectiveScale = isMobile ? 1.0 : scale;

//     return Container(
//       margin: EdgeInsets.symmetric(vertical: 10),
//       padding: EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(5),
//         boxShadow: [
//           BoxShadow(
//             color: Color(0x10000000),
//             spreadRadius: 0.3,
//             blurRadius: 5,
//             offset: Offset(1, 2),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           ClipRRect(
//             borderRadius: BorderRadius.circular(5),
//             child: Image.asset(
//               imagePath,
//               width: 28 * effectiveScale,
//               height: 28 * effectiveScale,
//             ),
//           ),

//           SizedBox(width: 10),
//           Expanded(
//             child: Text(title, style: TextStyle(fontSize: 14 * effectiveScale)),
//           ),

//           ElevatedButton(
//             onPressed: () {
//               //tambahin logic utk simpan ke database
//             },
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Color(0xffE673B2),
//               padding:
//                   isMobile
//                       ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
//                       : EdgeInsets.symmetric(
//                         vertical: 20 * effectiveScale,
//                         horizontal: 16 * effectiveScale,
//                       ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(5),
//               ),
//             ),
//             child: Text(
//               'Remove',
//               style: TextStyle(
//                 fontSize: isMobile ? 12 : 12 * effectiveScale,
//                 color: Colors.white,
//               ),
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
