import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/models/invoiceTable.dart';
import 'package:flutter_data_table/flutter_data_table.dart';
import 'package:date_field/date_field.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/utility/pdf_generator.dart';
import 'package:vow_web/models/enumBudget.dart';
import 'package:google_fonts/google_fonts.dart';

// Enum Status Invoice
enum paymentStatus { DP, paid, pending }

class Invoices extends StatefulWidget {
  final String projectId;
  final String searchQuery;
  final filterBudget filter;

  const Invoices({
    super.key,
    required this.projectId,
    required this.searchQuery,
    required this.filter,
  });

  @override
  State<Invoices> createState() => _InvoicesState();
}

class _InvoicesState extends State<Invoices> {
  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final dateFormat = DateFormat('dd MMM yyyy');

  // 1. Variabel Stream
  Stream<List<Map<String, dynamic>>>? _invoiceStream;

  @override
  void initState() {
    super.initState();
    _initStream(); // Init awal
  }

  // 2. Fungsi Refresh Stream
  void _initStream() {
    setState(() {
      _invoiceStream = Supabase.instance.client
          .from('invoices')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId)
          .order('created_at', ascending: false);
    });
  }

  Future<void> _deleteInvoice(String id) async {
    try {
      await Supabase.instance.client.from('invoices').delete().eq('id', id);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Invoice deleted!")));

      // Refresh setelah delete
      _initStream();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      await Supabase.instance.client
          .from('invoices')
          .update({'status': newStatus.toLowerCase()})
          .eq('id', id);

      // Refresh setelah update status
      _initStream();
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  Future<void> _generatePdf(Map<String, dynamic> invoiceData) async {
    try {
      final projectRes =
          await Supabase.instance.client
              .from('projects')
              .select('client_name, client_email, project_name, owner_id')
              .eq('id', invoiceData['project_id'])
              .single();

      Map<String, dynamic> companySettings = {};
      if (projectRes['owner_id'] != null) {
        final settingsRes =
            await Supabase.instance.client
                .from('company_settings')
                .select()
                .eq('owner_id', projectRes['owner_id'])
                .maybeSingle();
        if (settingsRes != null) {
          companySettings = settingsRes;
        }
      }

      final Map<String, dynamic> fullData = {
        ...invoiceData,
        'projects': projectRes,
        'company': companySettings,
      };

      await PdfInvoiceApi.generate(fullData);
    } catch (e) {
      debugPrint("PDF Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed to generate PDF: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return StreamBuilder(
      stream: _invoiceStream, // Gunakan variable stream
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final rawList = snapshot.data!;
        final processedList =
            rawList.map((item) {
              String issue =
                  item['issue_date'] != null
                      ? dateFormat.format(DateTime.parse(item['issue_date']))
                      : '-';

              // Parse JSON Item untuk Display
              String displayItem = item['item_name'] ?? '-';
              try {
                final desc = item['item_description'];
                if (desc != null && desc.toString().startsWith('[')) {
                  List<dynamic> list = jsonDecode(desc);
                  if (list.isNotEmpty) {
                    if (list.length > 1) {
                      displayItem =
                          "${list[0]['name']} (+${list.length - 1} items)";
                    } else {
                      displayItem = list[0]['name'];
                    }
                  }
                }
              } catch (_) {}

              return {
                'id': item['id'],
                'invoice_number': item['invoice_number'] ?? '-',
                'item_name': displayItem,
                'issue_date': issue,
                'amount': currencyFormat.format(item['total_amount'] ?? 0),
                'status': item['status'] ?? 'pending',
                'full_data': item,
              };
            }).toList();

        final filteredList =
            processedList.where((item) {
              final searchLower = widget.searchQuery.toLowerCase();
              final matchSearch =
                  item['invoice_number'].toString().toLowerCase().contains(
                    searchLower,
                  ) ||
                  item['item_name'].toString().toLowerCase().contains(
                    searchLower,
                  );

              bool matchFilter = true;
              if (widget.filter != filterBudget.noFilter) {
                final status = item['status'].toString().toLowerCase();
                final filterStr = widget.filter.name.toLowerCase();
                matchFilter = status == filterStr;
              }
              return matchSearch && matchFilter;
            }).toList();

        if (filteredList.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(40),
            width: double.infinity,
            child: const Text(
              "No invoices found.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return SizedBox(
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scaleFactor =
                  isMobile
                      ? 1.0
                      : (constraints.maxWidth / 1200).clamp(0.75, 1.0);
              return Container(
                height: 900 * scaleFactor,
                child: invoiceTable(scaleFactor, isMobile, filteredList),
              );
            },
          ),
        );
      },
    );
  }

  Widget invoiceTable(
    double scale,
    bool isMobile,
    List<Map<String, dynamic>> data,
  ) {
    final effectiveScale = isMobile ? 1.0 : scale;

    final rowData = getInvoiceTableData(
      context: context,
      effectiveScale: effectiveScale,
      invoiceData: data,
      onEdit: (item) async {
        // 3. Await Dialog lalu Refresh
        await showDialog(
          context: context,
          barrierDismissible: true,
          builder:
              (context) => InvoiceDialog(
                scaleFactor: scale,
                isMobile: isMobile,
                projectId: widget.projectId,
                initialData: item['full_data'],
              ),
        );
        _initStream(); // Refresh setelah Edit
      },
      onGeneratePdf: (item) => _generatePdf(item['full_data']),
      onDelete: (item) {
        showDialog(
          context: context,
          builder:
              (context) => DeleteInvoiceDialog(
                scale: scale,
                isMobile: isMobile,
                invoiceNumber: item['invoice_number'],
                onConfirm: () => _deleteInvoice(item['id']),
              ),
        );
      },
      onStatusChange: (item, newStatus) => _updateStatus(item['id'], newStatus),
    );

    final columnModel = getInvoiceColumnList(context, effectiveScale);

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

// --- DELETE DIALOG ---
class DeleteInvoiceDialog extends StatelessWidget {
  final double scale;
  final bool isMobile;
  final String invoiceNumber;
  final VoidCallback onConfirm;

  const DeleteInvoiceDialog({
    super.key,
    required this.scale,
    required this.isMobile,
    required this.invoiceNumber,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveScale = isMobile ? 1.0 : scale;
    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(24 * effectiveScale),
        width: isMobile ? double.infinity : 400 * scale,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                "Delete Invoice?",
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w600,
                  fontSize: 16 * effectiveScale,
                ),
              ),
            ),
            SizedBox(height: 30),
            RichText(
              text: TextSpan(
                style: GoogleFonts.montserrat(
                  fontSize: 14 * effectiveScale,
                  color: Colors.black87,
                ),
                children: [
                  const TextSpan(
                    text: "Are you sure you want to delete invoice ",
                  ),
                  TextSpan(
                    text: invoiceNumber,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const TextSpan(text: "?"),
                ],
              ),
            ),
            SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffD5D4DF),
                    foregroundColor: const Color(0xff5E5757),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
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
                ElevatedButton(
                  onPressed: () {
                    onConfirm();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffDE6060),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    "DELETE",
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
    );
  }
}

// --- MODAL 4 SECTIONS ---
class InvoiceDialog extends StatefulWidget {
  final double scaleFactor;
  final bool isMobile;
  final String projectId;
  final Map<String, dynamic>? initialData;

  const InvoiceDialog({
    super.key,
    required this.scaleFactor,
    required this.isMobile,
    required this.projectId,
    this.initialData,
  });

  @override
  State<InvoiceDialog> createState() => _InvoiceDialogState();
}

class _InvoiceDialogState extends State<InvoiceDialog> {
  final _invoiceNumber = TextEditingController();
  final _discount = TextEditingController();
  final _taxRate = TextEditingController();

  DateTime? _invoiceDate;
  paymentStatus _selectedStatus = paymentStatus.DP;
  bool _isSaving = false;

  List<Map<String, dynamic>> _items = [];

  double _subtotalVal = 0;
  double _taxVal = 0;
  double _totalVal = 0;

  bool get isEditMode => widget.initialData != null;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;

    if (data != null) {
      _invoiceNumber.text = data['invoice_number'] ?? '';
      num dbDisc = data['discount'] ?? 0;
      _discount.text = dbDisc == 0 ? '' : dbDisc.toString();

      num dbTax = data['tax_rate'] ?? 0;
      _taxRate.text = dbTax == 0 ? '' : dbTax.toString();

      if (data['issue_date'] != null) {
        _invoiceDate = DateTime.parse(data['issue_date']);
      }

      String st = (data['status'] ?? 'pending').toString().toLowerCase();
      if (st == 'paid')
        _selectedStatus = paymentStatus.paid;
      else if (st == 'pending')
        _selectedStatus = paymentStatus.pending;
      else
        _selectedStatus = paymentStatus.DP;

      try {
        final desc = data['item_description'];
        if (desc != null && desc.toString().startsWith('[')) {
          List<dynamic> jsonList = jsonDecode(desc);
          _items = jsonList.map((e) => Map<String, dynamic>.from(e)).toList();
        } else {
          _items.add({
            'name': data['item_name'] ?? '',
            'desc': data['item_description'] ?? '',
            'qty': (data['quantity'] ?? 1).toString(),
            'price': (data['price'] ?? 0).toString(),
          });
        }
      } catch (e) {
        // Initialize empty strings for manual correction/hint visibility
        _items.add({'name': '', 'desc': '', 'qty': '', 'price': ''});
      }
    } else {
      // New Invoice: Initialize empty strings so hints show up
      _items.add({'name': '', 'desc': '', 'qty': '', 'price': ''});
      _invoiceDate = DateTime.now();
    }

    _calculate();
    _discount.addListener(_calculate);
    _taxRate.addListener(_calculate);
  }

  void _addItem() {
    setState(() {
      _items.add({'name': '', 'desc': '', 'qty': '', 'price': ''});
    });
  }

  void _calculate() {
    double tempSubtotal = 0;
    for (var item in _items) {
      double q = double.tryParse(item['qty'].toString()) ?? 0;
      double p =
          double.tryParse(
            item['price'].toString().replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;
      tempSubtotal += (q * p);
    }

    double disc = double.tryParse(_discount.text) ?? 0;
    double tax = double.tryParse(_taxRate.text) ?? 0;
    double discAmount = tempSubtotal * (disc / 100);
    double taxable = tempSubtotal - discAmount;
    double taxAmount = taxable * (tax / 100);
    double total = taxable + taxAmount;

    setState(() {
      _subtotalVal = tempSubtotal;
      _taxVal = taxAmount;
      _totalVal = total;
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
      _calculate();
    });
  }

  Future<void> _saveInvoice() async {
    setState(() => _isSaving = true);
    try {
      String mainItemName = _items.isNotEmpty ? _items[0]['name'] : 'Invoice';
      if (_items.length > 1) mainItemName += " (+${_items.length - 1} others)";

      final dataToSave = {
        'project_id': widget.projectId,
        'invoice_number': _invoiceNumber.text,
        'issue_date': _invoiceDate?.toIso8601String(),
        'due_date': _invoiceDate?.toIso8601String(),
        'status': _selectedStatus.name.toLowerCase(),
        'item_name': mainItemName,
        'item_description': jsonEncode(_items),
        'quantity': 1,
        'price': _subtotalVal,
        'subtotal': _subtotalVal,
        'discount': double.tryParse(_discount.text) ?? 0,
        'tax_rate': double.tryParse(_taxRate.text) ?? 0,
        'tax_amount': _taxVal,
        'total_amount': _totalVal,
      };

      if (isEditMode) {
        await Supabase.instance.client
            .from('invoices')
            .update(dataToSave)
            .eq('id', widget.initialData!['id']);
      } else {
        await Supabase.instance.client.from('invoices').insert(dataToSave);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditMode ? "Invoice Updated!" : "Invoice Created!"),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveScale = widget.isMobile ? 1.0 : widget.scaleFactor;

    return Dialog(
      insetPadding:
          widget.isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: widget.isMobile ? double.infinity : 700 * widget.scaleFactor,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  isEditMode ? 'Edit Invoice' : 'Create New Invoice',
                  style: GoogleFonts.montserrat(
                    fontSize: 16 * effectiveScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              //  1: Invoice Info
              _buildSectionTitle("1. Invoice Information", effectiveScale),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('INVOICE NUMBER', effectiveScale),
                        TextFormField(
                          controller: _invoiceNumber,
                          decoration: _inputDeco('INV-001', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('DATE', effectiveScale),
                        // --- UPDATED: THEME CALENDAR ---
                        Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xffE673B2),
                              onPrimary: Colors.white,
                              onSurface: Colors.black,
                              surface: Colors.white,
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xffE673B2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                            dialogTheme: DialogTheme(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          child: DateTimeFormField(
                            initialValue: _invoiceDate,
                            decoration: _inputDeco(
                              '',
                              effectiveScale,
                              icon: Icons.calendar_today,
                            ),
                            mode: DateTimeFieldPickerMode.date,
                            onChanged: (dt) => _invoiceDate = dt,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              //  2: Items (Multi-row)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle("2. Items", effectiveScale),
                  TextButton.icon(
                    onPressed: _addItem,
                    icon: Icon(
                      Icons.add,
                      size: 14 * effectiveScale,
                      color: Color(0xffE673B2),
                    ),
                    label: Text(
                      "Add Item",
                      style: TextStyle(
                        color: Color(0xffE673B2),
                        fontSize: 12 * effectiveScale,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              ..._items.asMap().entries.map((entry) {
                int idx = entry.key;
                Map<String, dynamic> item = entry.value;
                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              initialValue: item['name'],
                              onChanged: (v) => item['name'] = v,
                              decoration: _inputDeco(
                                'Item Name',
                                effectiveScale,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 1,
                            child: TextFormField(
                              initialValue: item['qty'],
                              onChanged: (v) {
                                item['qty'] = v;
                                _calculate();
                              },
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco('Qty', effectiveScale),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              initialValue: item['price'],
                              onChanged: (v) {
                                item['price'] = v;
                                _calculate();
                              },
                              keyboardType: TextInputType.number,
                              decoration: _inputDeco('Price', effectiveScale),
                            ),
                          ),
                          if (_items.length > 1)
                            IconButton(
                              icon: Icon(
                                Icons.delete,
                                color: Colors.red,
                                size: 20 * effectiveScale,
                              ),
                              onPressed: () => _removeItem(idx),
                            ),
                        ],
                      ),
                      SizedBox(height: 5),
                      TextFormField(
                        initialValue: item['desc'],
                        onChanged: (v) => item['desc'] = v,
                        maxLines: null, // Allow unlimited lines
                        keyboardType: TextInputType.multiline, // Enable Enter
                        decoration: _inputDeco(
                          'Description (Optional)',
                          effectiveScale,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              SizedBox(height: 20),

              //  3: Summary
              _buildSectionTitle("3. Summary", effectiveScale),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('DISCOUNT (%)', effectiveScale),
                        TextFormField(
                          controller: _discount,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco('0', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('TAX RATE (%)', effectiveScale),
                        TextFormField(
                          controller: _taxRate,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco('0', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 15),
              Container(
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xffE673B2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _summaryRow("Subtotal", _subtotalVal, effectiveScale),
                    _summaryRow("Tax", _taxVal, effectiveScale),
                    Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'TOTAL',
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 16 * effectiveScale,
                            color: Color(0xffE673B2),
                          ),
                        ),
                        Text(
                          NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp ',
                            decimalDigits: 0,
                          ).format(_totalVal),
                          style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.bold,
                            fontSize: 16 * effectiveScale,
                            color: Color(0xffE673B2),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              //  4: Payment Details
              _buildSectionTitle("4. Payment Details", effectiveScale),
              SizedBox(height: 10),
              _buildLabel('STATUS', effectiveScale),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xffEFE8F3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<paymentStatus>(
                    value: _selectedStatus,
                    isExpanded: true,
                    // --- UPDATED: DROPDOWN BACKGROUND ---
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    items:
                        paymentStatus.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.name.toUpperCase()),
                              ),
                            )
                            .toList(),
                    onChanged: (v) => setState(() => _selectedStatus = v!),
                  ),
                ),
              ),

              SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffD5D4DF),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'CANCEL',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.bold,
                        color: Color(0xff5E5757),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveInvoice,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child:
                        _isSaving
                            ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              'SAVE',
                              style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.bold,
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
  }

  Widget _buildSectionTitle(String title, double scale) {
    return Text(
      title,
      style: GoogleFonts.montserrat(
        fontSize: 14 * scale,
        fontWeight: FontWeight.bold,
        color: Colors.grey[700],
      ),
    );
  }

  Widget _summaryRow(String label, double val, double scale) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.montserrat(fontSize: 12 * scale)),
          Text(
            NumberFormat.currency(
              locale: 'id_ID',
              symbol: 'Rp ',
              decimalDigits: 0,
            ).format(val),
            style: GoogleFonts.montserrat(
              fontSize: 12 * scale,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text, double scale) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12 * scale,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, double scale, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 12 * scale,
        color: const Color(0xffCBC5CF),
      ),
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      suffixIcon:
          icon != null
              ? Icon(icon, size: 16 * scale, color: const Color(0xffE673B2))
              : null,
    );
  }
}
