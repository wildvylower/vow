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

  // --- FUNGSI CRUD ---
  Future<void> _deleteInvoice(String id) async {
    try {
      await Supabase.instance.client.from('invoices').delete().eq('id', id);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Invoice deleted!")));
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
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  Future<void> _generatePdf(Map<String, dynamic> invoiceData) async {
    try {
      // 1. Ambil data project (Client Name & Owner ID)
      final projectRes =
          await Supabase.instance.client
              .from('projects')
              .select(
                'client_name, client_email, project_name, owner_id',
              ) // Ambil owner_id juga
              .eq('id', invoiceData['project_id'])
              .single();

      // 2. Ambil Company Settings berdasarkan Owner ID project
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

      // 3. Gabungkan semua data
      final Map<String, dynamic> fullData = {
        ...invoiceData,
        'projects': projectRes,
        'company':
            companySettings, // Data Company (Name, Logo, Bank, Footer) masuk sini
      };

      // 4. Panggil Generator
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
      stream: Supabase.instance.client
          .from('invoices')
          .stream(primaryKey: ['id'])
          .eq('project_id', widget.projectId)
          .order('created_at', ascending: false),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final rawList = snapshot.data!;

        // Mapping Data ke Format Tabel
        final processedList =
            rawList.map((item) {
              String issue =
                  item['issue_date'] != null
                      ? dateFormat.format(DateTime.parse(item['issue_date']))
                      : '-';
              String due =
                  item['due_date'] != null
                      ? dateFormat.format(DateTime.parse(item['due_date']))
                      : '-';

              return {
                'id': item['id'],
                'invoice_number': item['invoice_number'] ?? '-',
                'item_name':
                    item['item_name'] ?? '-', // Tambahkan ini utk search
                'issue_date': issue,
                'due_date': due,
                'amount': currencyFormat.format(item['total_amount'] ?? 0),
                'status': item['status'] ?? 'pending',
                'full_data': item,
              };
            }).toList();

        // 2. Filter & Search Logic
        final filteredList =
            processedList.where((item) {
              // Search: Cek Invoice Number ATAU Item Name
              final searchLower = widget.searchQuery.toLowerCase();
              final matchSearch =
                  item['invoice_number'].toString().toLowerCase().contains(
                    searchLower,
                  ) ||
                  item['item_name'].toString().toLowerCase().contains(
                    searchLower,
                  );

              // Filter: Cek Status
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
              final availableWidth = constraints.maxWidth;
              final scaleFactor =
                  isMobile ? 1.0 : (availableWidth / 1200).clamp(0.75, 1.0);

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
    final columnModel = getInvoiceColumnList(effectiveScale);

    final rowData = getInvoiceTableData(
      context: context,
      effectiveScale: effectiveScale,
      invoiceData: data,
      onEdit: (item) {
        showDialog(
          context: context,
          barrierDismissible: true,
          builder: (context) {
            return InvoiceDialog(
              scaleFactor: scale,
              isMobile: isMobile,
              projectId: widget.projectId,
              initialData: item['full_data'],
            );
          },
        );
      },
      onGeneratePdf: (item) => _generatePdf(item['full_data']),
      // --- UPDATE: Menggunakan DeleteInvoiceDialog ---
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

// --- DIALOG BARU: DELETE INVOICE (Style Consistent) ---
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

// --- MODAL ADD INVOICE ---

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
  late TextEditingController _invoiceNumber;
  late TextEditingController _itemName;
  late TextEditingController _itemDescription;
  late TextEditingController _quantity;
  late TextEditingController _price;
  late TextEditingController _discount;
  late TextEditingController _taxRate;

  paymentStatus selectedPaymentStatus = paymentStatus.DP;
  DateTime? _issueDate;
  DateTime? _dueDate;
  bool _isSaving = false;

  double _subtotalVal = 0;
  double _taxVal = 0;
  double _totalVal = 0;

  final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  bool get isEditMode => widget.initialData != null;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData;

    _invoiceNumber = TextEditingController(
      text: data != null ? (data['invoice_number'] ?? '') : '',
    );
    _itemName = TextEditingController(
      text: data != null ? (data['item_name'] ?? '') : '',
    );
    _itemDescription = TextEditingController(
      text: data != null ? (data['item_description'] ?? '') : '',
    );
    _quantity = TextEditingController(
      text: data != null ? (data['quantity'] ?? 1).toString() : '1',
    );
    _price = TextEditingController(
      text: data != null ? (data['price'] ?? 0).toString() : '0',
    );
    _discount = TextEditingController(
      text: data != null ? (data['discount'] ?? 0).toString() : '0',
    );
    _taxRate = TextEditingController(
      text: data != null ? (data['tax_rate'] ?? 0).toString() : '0',
    );

    if (data != null) {
      if (data['issue_date'] != null)
        _issueDate = DateTime.parse(data['issue_date']);
      if (data['due_date'] != null) _dueDate = DateTime.parse(data['due_date']);

      String st = (data['status'] ?? 'pending').toString().toLowerCase();
      if (st == 'paid')
        selectedPaymentStatus = paymentStatus.paid;
      else if (st == 'pending')
        selectedPaymentStatus = paymentStatus.pending;
      else
        selectedPaymentStatus = paymentStatus.DP;

      _calculate();
    }

    _quantity.addListener(_calculate);
    _price.addListener(_calculate);
    _discount.addListener(_calculate);
    _taxRate.addListener(_calculate);
  }

  void _calculate() {
    double qty = double.tryParse(_quantity.text) ?? 0;
    double price =
        double.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    double disc = double.tryParse(_discount.text) ?? 0;
    double taxRate = double.tryParse(_taxRate.text) ?? 0;

    double sub = qty * price;
    double discAmount = sub * (disc / 100);
    double taxable = sub - discAmount;
    double taxAmount = taxable * (taxRate / 100);
    double total = taxable + taxAmount;

    setState(() {
      _subtotalVal = sub;
      _taxVal = taxAmount;
      _totalVal = total;
    });
  }

  @override
  void dispose() {
    _invoiceNumber.dispose();
    _itemName.dispose();
    _itemDescription.dispose();
    _quantity.dispose();
    _price.dispose();
    _discount.dispose();
    _taxRate.dispose();
    super.dispose();
  }

  Future<void> _saveInvoice() async {
    setState(() => _isSaving = true);
    try {
      final dataToSave = {
        'project_id': widget.projectId,
        'invoice_number': _invoiceNumber.text,
        'issue_date': _issueDate?.toIso8601String(),
        'due_date': _dueDate?.toIso8601String(),
        'status': getStatusText(selectedPaymentStatus).toLowerCase(),
        'item_name': _itemName.text,
        'item_description': _itemDescription.text,
        'quantity': int.tryParse(_quantity.text) ?? 1,
        'price':
            double.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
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
    final isMobile = widget.isMobile;

    return Dialog(
      insetPadding:
          isMobile
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(20 * effectiveScale),
        width: isMobile ? double.infinity : 600 * widget.scaleFactor,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              isMobile ? BorderRadius.zero : BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  isEditMode ? 'Edit Invoice' : 'Create New Invoice',
                  style: TextStyle(
                    fontSize: 16 * effectiveScale,
                    color: Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 30),

              Text(
                'INVOICE NUMBER',
                style: TextStyle(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _invoiceNumber,
                decoration: _inputDeco('Enter invoice number', effectiveScale),
              ),
              SizedBox(height: 20),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ISSUE DATE',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        DateTimeFormField(
                          initialValue: _issueDate,
                          decoration: _inputDeco(
                            '',
                            effectiveScale,
                            icon: Icons.calendar_today,
                          ),
                          mode: DateTimeFieldPickerMode.date,
                          onChanged: (dt) => _issueDate = dt,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DUE DATE',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        DateTimeFormField(
                          initialValue: _dueDate,
                          decoration: _inputDeco(
                            '',
                            effectiveScale,
                            icon: Icons.calendar_today,
                          ),
                          mode: DateTimeFieldPickerMode.date,
                          onChanged: (dt) => _dueDate = dt,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Text(
                'ITEM NAME',
                style: TextStyle(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _itemName,
                decoration: _inputDeco('e.g., Wedding Package', effectiveScale),
              ),
              SizedBox(height: 20),

              Text(
                'ITEM DESCRIPTION',
                style: TextStyle(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _itemDescription,
                maxLines: 3,
                decoration: _inputDeco(
                  'Enter item description',
                  effectiveScale,
                ),
              ),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'QUANTITY',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        TextFormField(
                          controller: _quantity,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco('1', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PRICE',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco('0', effectiveScale),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Text('SUBTOTAL', style: TextStyle(fontSize: 14 * effectiveScale)),
              SizedBox(height: 5),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  currencyFormat.format(_subtotalVal),
                  style: TextStyle(fontSize: 14 * effectiveScale),
                ),
              ),
              SizedBox(height: 20),

              Text(
                'DISCOUNT (%)',
                style: TextStyle(fontSize: 14 * effectiveScale),
              ),
              SizedBox(height: 5),
              TextFormField(
                controller: _discount,
                keyboardType: TextInputType.number,
                decoration: _inputDeco(
                  '0',
                  effectiveScale,
                  icon: FontAwesomeIcons.percent,
                ),
              ),

              SizedBox(height: 30),
              Center(
                child: Text(
                  'Payment Details',
                  style: TextStyle(
                    fontSize: 14 * effectiveScale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TAX RATE (%)',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        TextFormField(
                          controller: _taxRate,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco(
                            '0',
                            effectiveScale,
                            icon: FontAwesomeIcons.percent,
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
                        Text(
                          'STATUS',
                          style: TextStyle(fontSize: 14 * effectiveScale),
                        ),
                        SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xffEFE8F3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<paymentStatus>(
                              value: selectedPaymentStatus,
                              isExpanded: true,
                              items:
                                  paymentStatus.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(getStatusText(s)),
                                        ),
                                      )
                                      .toList(),
                              onChanged:
                                  (v) => setState(
                                    () => selectedPaymentStatus = v!,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              Container(
                padding: EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xffE673B2).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'FINAL TOTAL',
                      style: TextStyle(
                        fontSize: 16 * effectiveScale,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xffE673B2),
                      ),
                    ),
                    Text(
                      currencyFormat.format(_totalVal),
                      style: TextStyle(
                        fontSize: 18 * effectiveScale,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xffE673B2),
                      ),
                    ),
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
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 24,
                        vertical: isMobile ? 12 : 20 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * effectiveScale,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveInvoice,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffE673B2),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 24,
                        vertical: isMobile ? 12 : 20 * effectiveScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child:
                        _isSaving
                            ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Text(
                              'SAVE',
                              style: TextStyle(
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

  InputDecoration _inputDeco(String hint, double scale, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 14 * scale,
        color: const Color(0xffCBC5CF),
      ),
      filled: true,
      fillColor: const Color(0xffEFE8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

  String getStatusText(paymentStatus option) {
    switch (option) {
      case paymentStatus.DP:
        return 'DP';
      case paymentStatus.paid:
        return 'Paid';
      case paymentStatus.pending:
        return 'Pending';
    }
  }
}
