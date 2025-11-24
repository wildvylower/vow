import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/models/projectTaskTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';

class Task extends StatefulWidget {
  final String projectId; // Tambahkan projectId agar bisa filter data

  // Update constructor
  const Task({super.key, this.projectId = ''});

  @override
  State<Task> createState() => taskState();
}

enum filterOptions { todo, inProgress, completed, overdue }

enum priorityOptions { high, medium, low }

enum statusOptions { toDo, inProgress, completed, overdue }

class taskState extends State<Task> {
  filterOptions selectedSort = filterOptions.todo;
  priorityOptions selectedPriority = priorityOptions.high;
  statusOptions selectedStatus = statusOptions.toDo;

  late TextEditingController taskName;
  late TextEditingController assignedTo;

  @override
  void initState() {
    super.initState();
    taskName = TextEditingController();
    assignedTo = TextEditingController();
  }

  @override
  void dispose() {
    taskName.dispose();
    assignedTo.dispose();
    super.dispose();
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  filterButton(scaleFactor, isMobile),
                  if (!isMobile) ...{
                    SizedBox(width: 10),
                    Expanded(
                      child: searchBar(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: Color(0xffBCBCCB),
                            width: 1,
                          ),
                        ),
                        scaleFactor: scaleFactor,
                        width: 500 * scaleFactor,
                      ),
                    ),
                  },

                  SizedBox(width: 10),
                  addButton(scaleFactor, isMobile),
                ],
              ),
              SizedBox(height: 20),
              Expanded(child: taskTable(scaleFactor, isMobile)),
            ],
          );
        },
      ),
    );
  }

  String getFilterText(filterOptions option) {
    switch (option) {
      case filterOptions.todo:
        return 'Filter : All Projects';
      case filterOptions.inProgress:
        return 'Filter : On-Going';
      case filterOptions.completed:
        return 'Filter : Completed';
      case filterOptions.overdue:
        return 'Filter : Overdue';
    }
  }

  String getPriorityText(priorityOptions option) {
    switch (option) {
      case priorityOptions.high:
        return 'High';
      case priorityOptions.medium:
        return 'Medium';
      case priorityOptions.low:
        return 'Low';
    }
  }

  String getStatusText(statusOptions option) {
    switch (option) {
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

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<filterOptions>(
      selectedValue: selectedSort,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: getFilterText,
      options: const [
        FilterOption(label: 'All Projects', value: filterOptions.todo),
        FilterOption(label: 'On Going', value: filterOptions.inProgress),
        FilterOption(label: 'Completed', value: filterOptions.completed),
        FilterOption(label: 'Overdue', value: filterOptions.overdue),
      ],
      onChanged: (value) {
        setState(() {
          selectedSort = value;
        });
      },
    );
  }

  Widget addButton(double scale, bool isMobile) {
    return CustomButton(
      label: 'New Task',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (context) => popupAddTask(scale, isMobile),
        );
      },
      scale: scale,
      isMobile: isMobile,
    );
  }

  Widget taskTable(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    final columnModel = getColumnList(effectiveScale);
    final rowData = getTaskTableData(
      context: context,
      effectiveScale: effectiveScale,
      onEdit: (item) {
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (context) {
            return popupEditTask(scale, isMobile);
          },
        );
      },
      onDuplicate: (item) {
        // Handle duplicate action
        print('Duplicate: ${item['task']}');
      },
      onDelete: (item) {
        // Handle delete action
        print('Delete: ${item['task']}');
      },
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: Color(0xffA0A0A0), width: 1),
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

  Widget popupAddTask(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Add New Task',
                      style: GoogleFonts.montserrat(
                        fontSize: 16 * effectiveScale,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 30),

                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // TASK NAME
                          Text(
                            'TASK NAME',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: taskName,
                            decoration: InputDecoration(
                              hintText: 'Enter task name',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                          ),
                          SizedBox(height: 20),

                          // ROW: ASSIGNED TO & DEADLINE
                          Text(
                            'ASSIGNED TO',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: assignedTo,
                            decoration: InputDecoration(
                              hintText: 'Team Member Name',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                          ),

                          SizedBox(width: 20),

                          Text(
                            'DEADLINE',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          DateTimeFormField(
                            decoration: InputDecoration(
                              hintText: 'Select deadline',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                              suffixIcon: Icon(
                                Icons.calendar_month_rounded,
                                color: Color(0xffE673B2),
                                size: 20 * effectiveScale,
                              ),
                            ),
                            mode: DateTimeFieldPickerMode.date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            initialPickerDateTime: DateTime.now().add(
                              const Duration(days: 7),
                            ),
                            dateFormat: DateFormat('dd MMM yyyy'),
                          ),

                          SizedBox(height: 20),

                          // ROW: PRIORITY & STATUS
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // PRIORITY DROPDOWN
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PRIORITY',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Color(0xffEFE8F3),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: PopupMenuButton<priorityOptions>(
                                        color: Colors.white,
                                        offset: Offset(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        itemBuilder:
                                            (context) => [
                                              priorityMenuItem(
                                                'High',
                                                priorityOptions.high,
                                                setDialogState,
                                              ),
                                              priorityMenuItem(
                                                'Medium',
                                                priorityOptions.medium,
                                                setDialogState,
                                              ),
                                              priorityMenuItem(
                                                'Low',
                                                priorityOptions.low,
                                                setDialogState,
                                              ),
                                            ],
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                getPriorityText(
                                                  selectedPriority,
                                                ),
                                                style: GoogleFonts.montserrat(
                                                  fontSize: 14 * effectiveScale,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              Icon(
                                                Icons.arrow_drop_down,
                                                color: Color(0xffCBC5CF),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 20),

                              // STATUS DROPDOWN
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'STATUS',
                                      style: GoogleFonts.montserrat(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                    SizedBox(height: 5),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Color(0xffEFE8F3),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: PopupMenuButton<statusOptions>(
                                        color: Colors.white,
                                        offset: Offset(0, 40),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        itemBuilder:
                                            (context) => [
                                              statusMenuItem(
                                                'To Do',
                                                statusOptions.toDo,
                                                setDialogState,
                                              ),
                                              statusMenuItem(
                                                'In Progress',
                                                statusOptions.inProgress,
                                                setDialogState,
                                              ),
                                              statusMenuItem(
                                                'Completed',
                                                statusOptions.completed,
                                                setDialogState,
                                              ),
                                              statusMenuItem(
                                                'Overdue',
                                                statusOptions.overdue,
                                                setDialogState,
                                              ),
                                            ],
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                getStatusText(selectedStatus),
                                                style: GoogleFonts.montserrat(
                                                  fontSize: 14 * effectiveScale,
                                                  color: Colors.black,
                                                ),
                                              ),
                                              Icon(
                                                Icons.arrow_drop_down,
                                                color: Color(0xffCBC5CF),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 30),

                          // BUTTONS
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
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
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'CANCEL',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 12 * effectiveScale,
                                    color: Color(0xff5E5757),
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xffE673B2),
                                  padding:
                                      isMobile
                                          ? EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          )
                                          : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'SAVE',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 12 * effectiveScale,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PopupMenuItem<priorityOptions> priorityMenuItem(
    String title,
    priorityOptions option,
    StateSetter setDialogState,
  ) {
    return PopupMenuItem<priorityOptions>(
      value: option,
      child: Text(
        title,
        style: GoogleFonts.montserrat(color: Colors.black, fontSize: 14),
      ),
      onTap: () {
        setDialogState(() {
          selectedPriority = option;
        });
      },
    );
  }

  PopupMenuItem<statusOptions> statusMenuItem(
    String title,
    statusOptions option,
    StateSetter setDialogState,
  ) {
    return PopupMenuItem<statusOptions>(
      value: option,
      child: Text(
        title,
        style: GoogleFonts.montserrat(color: Colors.black, fontSize: 14),
      ),
      onTap: () {
        setDialogState(() {
          selectedStatus = option;
        });
      },
    );
  }

  Widget popupEditTask(double scale, bool isMobile) {
    final effectiveScale = isMobile ? 1.0 : scale;

    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Dialog(
          insetPadding:
              isMobile
                  ? EdgeInsets.zero
                  : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Container(
            padding: EdgeInsets.all(20 * effectiveScale),
            width: isMobile ? double.infinity : 600 * scale,
            height: isMobile ? double.infinity : null,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:
                  isMobile ? BorderRadius.zero : BorderRadius.circular(20),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Update Task Details',
                      style: GoogleFonts.montserrat(
                        fontSize: 16 * effectiveScale,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 30),

                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // TASK NAME
                          Text(
                            'TASK NAME',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: taskName,
                            decoration: InputDecoration(
                              hintText: 'Enter task name',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                          ),
                          SizedBox(height: 20),

                          // ROW: ASSIGNED TO & DEADLINE
                          Text(
                            'ASSIGNED TO',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          TextFormField(
                            controller: assignedTo,
                            decoration: InputDecoration(
                              hintText: 'Team Member Name',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                          ),

                          SizedBox(height: 20),

                          Text(
                            'DEADLINE',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          DateTimeFormField(
                            decoration: InputDecoration(
                              hintText: 'Select deadline',
                              hintStyle: GoogleFonts.montserrat(
                                fontSize: 14 * effectiveScale,
                                color: Color(0xffCBC5CF),
                              ),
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
                              suffixIcon: Icon(
                                Icons.calendar_month_rounded,
                                color: Color(0xffE673B2),
                                size: 20 * effectiveScale,
                              ),
                            ),
                            mode: DateTimeFieldPickerMode.date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            initialPickerDateTime: DateTime.now().add(
                              const Duration(days: 7),
                            ),
                            dateFormat: DateFormat('dd MMM yyyy'),
                          ),

                          SizedBox(height: 20),

                          Text(
                            'PRIORITY',
                            style: GoogleFonts.montserrat(
                              fontSize: 14 * effectiveScale,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 5),
                          Container(
                            decoration: BoxDecoration(
                              color: Color(0xffEFE8F3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: PopupMenuButton<priorityOptions>(
                              color: Colors.white,
                              offset: Offset(0, 40),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              itemBuilder:
                                  (context) => [
                                    priorityMenuItem(
                                      'High',
                                      priorityOptions.high,
                                      setDialogState,
                                    ),
                                    priorityMenuItem(
                                      'Medium',
                                      priorityOptions.medium,
                                      setDialogState,
                                    ),
                                    priorityMenuItem(
                                      'Low',
                                      priorityOptions.low,
                                      setDialogState,
                                    ),
                                  ],
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      getPriorityText(selectedPriority),
                                      style: GoogleFonts.montserrat(
                                        fontSize: 14 * effectiveScale,
                                        color: Colors.black,
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_drop_down,
                                      color: Color(0xffCBC5CF),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 30),

                          // BUTTONS
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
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
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'CANCEL',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 12 * effectiveScale,
                                    color: Color(0xff5E5757),
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Color(0xffE673B2),
                                  padding:
                                      isMobile
                                          ? EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          )
                                          : EdgeInsets.symmetric(
                                            vertical: 20 * effectiveScale,
                                            horizontal: 16 * effectiveScale,
                                          ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  'SAVE',
                                  style: GoogleFonts.montserrat(
                                    fontSize: 12 * effectiveScale,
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
