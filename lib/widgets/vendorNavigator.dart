import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vow_web/Screen/project detail/vendor/vendor.dart';
import 'package:vow_web/Screen/project detail/vendor/documents.dart';
import 'package:vow_web/widgets/addButton.dart';
import 'package:vow_web/widgets/filterDropdown.dart';
import 'package:vow_web/widgets/searchBar.dart';

class Vendornavigator extends StatefulWidget {
  final String projectId; // WAJIB: Terima Project ID

  const Vendornavigator({super.key, required this.projectId});

  @override
  State<Vendornavigator> createState() => VendorState();
}

enum FilterVendor { noFilter, venue, catering, decoration, others }

class VendorState extends State<Vendornavigator> {
  FilterVendor selectedCategory = FilterVendor.noFilter;
  int vendorIndex = 0; // 0 = Documents, 1 = Selected Vendors

  final List<Map<String, dynamic>> _navItems = [
    {'title': 'Project Documents', 'index': 0},
    {'title': 'Selected Vendors', 'index': 1},
  ];

  // Helper untuk konten tabs
  Widget _buildContent() {
    switch (vendorIndex) {
      case 0:
        return DocumentsPage(projectId: widget.projectId);
      case 1:
        return VendorPage(projectId: widget.projectId);
      default:
        return Container();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;
    final scaleFactor = isMobile ? 1.0 : 0.8;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Navbar (Horizontal)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildNavbarRow(scaleFactor, isMobile),
                    const Divider(
                      thickness: 3,
                      height: 0,
                      color: Color(0xffF799BB),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Filter & Search & Add Button
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Filter (Hanya muncul di tab Vendor)
                      if (vendorIndex == 1)
                        filterButton(scaleFactor, isMobile)
                      else
                        const Spacer(), // Placeholder biar layout ga geser

                      if (!isMobile) ...[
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
                          ),
                        ),
                      ],
                      const SizedBox(width: 10),

                      // Tombol Add New
                      addButton(scaleFactor, isMobile),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Content Area
                _buildContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavbarRow(double scaleFactor, bool isMobile) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children:
          _navItems.map((item) {
            bool isActive = vendorIndex == item['index'];
            return GestureDetector(
              onTap: () => setState(() => vendorIndex = item['index']),
              child: Container(
                width: 200 * scaleFactor,
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 12 : 20 * scaleFactor,
                  vertical: 12 * scaleFactor,
                ),
                decoration: BoxDecoration(
                  color:
                      isActive ? const Color(0xffF799BB) : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
                child: Text(
                  item['title'],
                  style: TextStyle(
                    fontSize: isMobile ? 12 : 14 * scaleFactor,
                    fontWeight: FontWeight.w500,
                    color: isActive ? Colors.white : Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }).toList(),
    );
  }

  Widget filterButton(double scale, bool isMobile) {
    return FilterDropdown<FilterVendor>(
      selectedValue: selectedCategory,
      scale: scale,
      isMobile: isMobile,
      getDisplayText: (opt) => 'Filter: ${opt.name.toUpperCase()}',
      options:
          FilterVendor.values
              .map((e) => FilterOption(label: e.name, value: e))
              .toList(),
      onChanged: (value) => setState(() => selectedCategory = value),
    );
  }

  Widget addButton(double scale, bool isMobile) {
    return CustomButton(
      label: vendorIndex == 0 ? 'Upload Doc' : 'Add Vendor',
      icon: FontAwesomeIcons.plus,
      onPressed: () {
        if (vendorIndex == 1) {
          // Show Dialog Add Vendor
          showDialog(
            context: context,
            builder:
                (context) =>
                    AddVendorToProjectDialog(projectId: widget.projectId),
          );
        } else {
          // TODO: Show Dialog Upload Document
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Fitur Upload Document belum tersedia"),
            ),
          );
        }
      },
      scale: scale,
      isMobile: isMobile,
    );
  }
}

class AddVendorToProjectDialog extends StatefulWidget {
  final String projectId;
  const AddVendorToProjectDialog({super.key, required this.projectId});

  @override
  State<AddVendorToProjectDialog> createState() =>
      _AddVendorToProjectDialogState();
}

class _AddVendorToProjectDialogState extends State<AddVendorToProjectDialog> {
  String? selectedVendorId;
  List<Map<String, dynamic>> availableVendors = [];
  bool isLoading = true;
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchGlobalVendors();
  }

  Future<void> _fetchGlobalVendors() async {
    try {
      final res = await Supabase.instance.client
          .from('vendors')
          .select('id, name, category');
      if (mounted) {
        setState(() {
          availableVendors = List<Map<String, dynamic>>.from(res);
          isLoading = false;
        });
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _save() async {
    if (selectedVendorId == null) return;
    try {
      await Supabase.instance.client.from('project_vendors').insert({
        'project_id': widget.projectId,
        'vendor_id': selectedVendorId,
        'notes': _notesController.text,
      });
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Vendor added to project!")),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Add Vendor to Project",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text("Select Vendor from Database"),
            const SizedBox(height: 8),
            isLoading
                ? const LinearProgressIndicator()
                : Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xffEFE8F3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedVendorId,
                      hint: const Text("Choose Vendor..."),
                      isExpanded: true,
                      items:
                          availableVendors.map((v) {
                            return DropdownMenuItem(
                              value: v['id'] as String,
                              child: Text("${v['name']} (${v['category']})"),
                            );
                          }).toList(),
                      onChanged:
                          (val) => setState(() => selectedVendorId = val),
                    ),
                  ),
                ),
            const SizedBox(height: 20),
            const Text("Notes (Optional)"),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xffEFE8F3),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CANCEL"),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: selectedVendorId == null ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text("ADD TO PROJECT"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

//   Widget addVendor(double scale, bool isMobile){
//     final effectiveScale = isMobile ? 1.0 : scale;
    
//     return StatefulBuilder(
//       builder: (context, setDialogState) {
//         return Dialog(
//           insetPadding: isMobile 
//               ? EdgeInsets.zero 
//               : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
//           child: Container(
//             padding: EdgeInsets.all(20 * effectiveScale),
//             width: isMobile ? double.infinity : 600 * scale,
//             height: isMobile ? double.infinity : null,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: isMobile 
//                   ? BorderRadius.zero 
//                   : BorderRadius.circular(20),
//             ),
//             child: SafeArea(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     children: [
//                       searchBar(
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(5),
//                           border: Border.all(color: Color(0xffBCBCCB), width: 1),
//                         ),
//                         scaleFactor: effectiveScale,
//                         width: double.infinity,
//                       ),

//                       SizedBox(width: 10,),

//                       filterButton(effectiveScale, isMobile)
//                     ],
//                   ),

//                   SizedBox(height: 10,),

//                   Text('Recents',
//                     style: TextStyle(
//                       fontSize: 14 * effectiveScale,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),

//                   SizedBox(height: 10,),
                  

//                 ],
//             ),
//           ),
//         ),
                
//               );
//       }
//             );
      
  
//   }

//    String getCategoryText(category option) {
//     switch (option) {
//       case category.catering:
//         return 'Catering';
//       case category.decoration:
//         return 'Decoration';
//       case category.venue:
//         return 'Venue';
//       case category.others:
//         return 'Others';
      
//     }
//   }

//   String getStatusText(VendorStatus option) {
//     switch (option) {
//       case VendorStatus.DP:
//         return 'DP';
//       case VendorStatus.paid:
//         return 'Paid';
//       case VendorStatus.pending:
//         return 'Pending';
//     }
//   }

//    PopupMenuItem<category> categoryMenu(
//     String title, 
//     category option, 
//     StateSetter setDialogState
//   ) {
//     return PopupMenuItem<category>(
//       value: option,
//       child: Text(
//         title,
//         style: TextStyle(
//           color: Colors.black,
//           fontSize: 14,
//         ),
//       ),
//       onTap: () {
//         setDialogState(() {
//           selectedPriority = option;
//         });
//       },
//     );
//   }

//   PopupMenuItem<VendorStatus> statusMenuItem(
//     String title, 
//     VendorStatus option, 
//     StateSetter setDialogState
//   ) {
//     return PopupMenuItem<VendorStatus>(
//       value: option,
//       child: Text(
//         title,
//         style: TextStyle(
//           color: Colors.black,
//           fontSize: 14,
//         ),
//       ),
//       onTap: () {
//         setDialogState(() {
//           selectedVendorStatus = option;
//         });
//       },
//     );
//   }

//   Widget VendorSummary(double scale, bool isMobile){
//   final effectiveScale = isMobile ? 1.0 : scale;
//    /**untuk formating rupiah nnt kl udh disambungin database
//     * String formatCurrency(double value) {
//     final NumberFormat formatter = NumberFormat.currency(
//       locale: 'id_ID',
//       symbol: 'Rp ',
//       decimalDigits: 0,
//     );
//     return formatter.format(value);
//   }**/
//   return Container(
//       width: double.infinity,
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//         Text('Vendor Summary',
//           style: TextStyle(
//                 fontSize: 14 * effectiveScale,
//                 fontWeight: FontWeight.bold,),
//                 overflow: TextOverflow.ellipsis,
//           ),
//           SizedBox(height: 20,),
//         Center(
          
//           child: Column(children: [
//           Text('Rp 80.000.000 / Rp 100.000.000 used',
//           style: TextStyle(
//                 fontSize:  20 * effectiveScale,
//                 fontWeight: FontWeight.bold,),
//                 overflow: TextOverflow.ellipsis,
//           ),
//           LinearProgressBar(
//                 maxSteps: 10,
//                 currentStep: 7,
//                 progressType: LinearProgressBar.progressTypeLinear,
//                 progressColor: Color(0xff917492),
//                 backgroundColor: Color(0xffEDEDED),
//                 minHeight: 15 * effectiveScale,
//                 borderRadius: BorderRadius.circular(10),
//               ),
            

//           ],),
          
//         )
//         ,
//         SizedBox(height: 60,),
        
//         Row(
//           children: [
//           Expanded(
//             child: Container(
//               padding: EdgeInsets.all(10),
//               height: 100 * effectiveScale,
//               decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Color(0xffA0A0A0), width: 1),
//               ),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                 Text('99',
//                 style: TextStyle(
//                   fontSize:  20 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 ),
//                 SizedBox(height: 20,),
//                 Text('Total estimasi',
//                 style: TextStyle(
//                   fontSize:  10 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 )
//               ],),
//               )
//           ),
//           SizedBox(width: 10,),
//           Expanded(
//             child: Container(
//               padding: EdgeInsets.all(10),
//               height: 100 * effectiveScale,
//               decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Color(0xffA0A0A0), width: 1),
//               ),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                 Text('99',
//                 style: TextStyle(
//                   fontSize:  20 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 ),
//                 SizedBox(height: 20,),
//                 Text('Total pengeluaran',
//                 style: TextStyle(
//                   fontSize:  10 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 )
//               ],),
//               )
//           ),
//           SizedBox(width: 10,),
//           Expanded(
//             child: Container(
//               padding: EdgeInsets.all(10),
//               height: 100 * effectiveScale,
//               decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: Color(0xffA0A0A0), width: 1),
//               ),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                 Text('99',
//                 style: TextStyle(
//                   fontSize:  20 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 ),
//                 SizedBox(height: 20,),
//                 Text('Sisa anggaran',
//                 style: TextStyle(
//                   fontSize:  10 * effectiveScale,
//                   fontWeight: FontWeight.bold,),
//                   overflow: TextOverflow.ellipsis,
                
//                 )
//               ],),
//               )
//           )
//         ],)
//         ]
//       )

//   );
// }

// Widget addInvoice(double scale, bool isMobile){
//     final effectiveScale = isMobile ? 1.0 : scale;
    
//     return StatefulBuilder(
//       builder: (context, setDialogState) {
//         return Dialog(
//           insetPadding: isMobile 
//               ? EdgeInsets.zero 
//               : EdgeInsets.symmetric(horizontal: 40, vertical: 24),
//           child: Container(
//             padding: EdgeInsets.all(20 * effectiveScale),
//             width: isMobile ? double.infinity : 600 * scale,
//             height: isMobile ? double.infinity : null,
//             decoration: BoxDecoration(
//               color: Colors.white,
//               borderRadius: isMobile 
//                   ? BorderRadius.zero 
//                   : BorderRadius.circular(20),
//             ),
//             child: SafeArea(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Center(
//                     child: Text(
//                       'Create New Invoice',
//                       style: TextStyle(
//                         fontSize: 16 * effectiveScale,
//                         color: Colors.black,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ),
//                   SizedBox(height: 30),
                  
//                   Expanded(
//                     child: SingleChildScrollView(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             'TO',
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                             ),
//                           ),
//                           SizedBox(height: 5),
//                           TextFormField(
//                             controller: recepient,
//                             decoration: InputDecoration(
//                               hintText: 'Enter recepient name',
//                               hintStyle: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Color(0xffCBC5CF),
//                               ),
//                               enabledBorder: OutlineInputBorder(
//                                 borderRadius: BorderRadius.circular(8),
//                                 borderSide: BorderSide.none,
//                               ),
//                               focusedBorder: OutlineInputBorder(
//                                 borderRadius: BorderRadius.circular(8),
//                                 borderSide: BorderSide.none,
//                               ),
//                               filled: true,
//                               fillColor: Color(0xffEFE8F3),
//                             ),
//                           ),
//                           SizedBox(height: 20),
                          
//                           Text(
//                             'DATE ISSUED',
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                             ),
//                           ),
//                           SizedBox(height: 5),
//                           DateTimeFormField(
//                           decoration: InputDecoration(
//                             enabledBorder: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(8),
//                               borderSide: BorderSide.none,
//                             ),
//                             focusedBorder: OutlineInputBorder(
//                               borderRadius: BorderRadius.circular(8),
//                               borderSide: BorderSide.none,
//                             ),
//                             filled: true,
//                             fillColor: Color(0xffEFE8F3),
//                             suffixIcon:  Icon(
//                               Icons.calendar_month_rounded,
//                               color: Color(0xffE673B2),
//                               size: 20 * effectiveScale,
//                             ),
//                           ),
//                           mode: DateTimeFieldPickerMode.date,
//                           firstDate: DateTime.now(),
//                           lastDate: DateTime.now().add(const Duration(days: 365)),
//                           initialPickerDateTime: DateTime.now().add(const Duration(days: 30)),
//                           dateFormat: DateFormat('dd MMMM yyyy'),
//                         ),

//                         SizedBox(height: 20),
                          
//                         Text(
//                           'DUE DATE',
//                           style: TextStyle(
//                             fontSize: 14 * effectiveScale,
//                             color: Colors.black,
//                           ),
//                         ),
//                         SizedBox(height: 5),
//                         DateTimeFormField(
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
//                           suffixIcon:  Icon(
//                             Icons.calendar_month_rounded,
//                             color: Color(0xffE673B2),
//                             size: 20 * effectiveScale,
//                           ),
//                         ),
//                         mode: DateTimeFieldPickerMode.date,
//                         firstDate: DateTime.now(),
//                         lastDate: DateTime.now().add(const Duration(days: 365)),
//                         initialPickerDateTime: DateTime.now().add(const Duration(days: 30)),
//                         dateFormat: DateFormat('dd MMMM yyyy'),
//                        ),

//                        SizedBox(height: 20),

//                        Text(
//                             'INVOICE NUMBER',
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                             ),
//                           ),
//                           SizedBox(height: 5),
//                           TextFormField(
//                             controller: invoiceNumber,
//                             decoration: InputDecoration(
//                               hintText: 'Enter invoice number',
//                               hintStyle: TextStyle(
//                                 fontSize: 14 * effectiveScale,
//                                 color: Color(0xffCBC5CF),
//                               ),
//                               enabledBorder: OutlineInputBorder(
//                                 borderRadius: BorderRadius.circular(8),
//                                 borderSide: BorderSide.none,
//                               ),
//                               focusedBorder: OutlineInputBorder(
//                                 borderRadius: BorderRadius.circular(8),
//                                 borderSide: BorderSide.none,
//                               ),
//                               filled: true,
//                               fillColor: Color(0xffEFE8F3),
//                             ),
//                           ),
//                           SizedBox(height: 30),
                          
//                         Center(
//                           child: Text(
//                             'Item Bills',
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 20),

//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
                            
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'ITEM DESCRIPTION',
//                                     style: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Colors.black,
//                                     ),
//                                   ),
//                                   SizedBox(height: 5),
//                                   TextFormField(
//                                   controller: itemDescription,
//                                   decoration: InputDecoration(
//                                     hintText: 'Enter item description',
//                                     hintStyle: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Color(0xffCBC5CF),
//                                     ),
//                                     enabledBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     focusedBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     filled: true,
//                                     fillColor: Color(0xffEFE8F3),
//                                   ),
//                                 ),
                                  
                                          
//                                 ],
//                               ),
//                             ),
//                             SizedBox(width: 20),

//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'AMOUNT',
//                                     style: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Colors.black,
//                                     ),
//                                   ),
//                                   SizedBox(height: 5),
//                                   TextFormField(
//                                   controller: amount,
//                                   decoration: InputDecoration(
//                                     hintText: 'Enter amount',
//                                     hintStyle: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Color(0xffCBC5CF),
//                                     ),
//                                     enabledBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     focusedBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     filled: true,
//                                     fillColor: Color(0xffEFE8F3),
//                                   ),
//                                 ),
                                  
                                          
//                                 ],
//                               ),
//                             ),

//                             SizedBox(width: 20),
                            
//                             // STATUS DROPDOWN
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'PAYMENT STATUS',
//                                     style: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Colors.black,
//                                     ),
//                                   ),
//                                   SizedBox(height: 5),
//                                   Container(
//                                     decoration: BoxDecoration(
//                                       color: Color(0xffEFE8F3),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: PopupMenuButton<VendorStatus>(
//                                       color: Colors.white,
//                                       offset: Offset(0, 40),
//                                       shape: RoundedRectangleBorder(
//                                         borderRadius: BorderRadius.circular(10),
//                                       ),
//                                       itemBuilder: (context) => [
//                                         statusMenuItem('DP', VendorStatus.DP, setDialogState),
//                                         statusMenuItem('Paid', VendorStatus.paid, setDialogState),
//                                         statusMenuItem('Pending', VendorStatus.pending, setDialogState),
//                                       ],
//                                       child: Container(
//                                         padding: EdgeInsets.symmetric(
//                                           horizontal: 12,
//                                           vertical: 14,
//                                         ),
//                                         child: Row(
//                                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                                           children: [
//                                             Text(
//                                               getStatusText(selectedVendorStatus),
//                                               style: TextStyle(
//                                                 fontSize: 14 * effectiveScale,
//                                                 color: Colors.black,
//                                               ),
//                                             ),
//                                             Icon(
//                                               Icons.arrow_drop_down,
//                                               color: Color(0xffCBC5CF),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                           SizedBox(height: 30),
//                           SizedBox(
//                             width: double.infinity,
//                             child:
//                           CustomButton(
//                             label: 'Add New',
//                             icon: FontAwesomeIcons.plus,
//                             onPressed: () {
                              
//                             },
//                             scale: effectiveScale,
//                             isMobile: isMobile,
//                           ),
//                           ),

//                           SizedBox(height: 30),

//                         Center(
//                           child: Text(
//                             'Total',
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),

//                         SizedBox(height: 20),

//                         Row(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
                            
//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'SUBTOTAL',
//                                     style: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Colors.black,
//                                     ),
//                                   ),
//                                   SizedBox(height: 5),
//                                   TextFormField(
//                                   controller: itemDescription,
//                                   decoration: InputDecoration(
//                                     hintText: 'Enter subtotal',
//                                     hintStyle: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Color(0xffCBC5CF),
//                                     ),
//                                     enabledBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     focusedBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     filled: true,
//                                     fillColor: Color(0xffEFE8F3),
//                                   ),
//                                 ),
                                  
                                          
//                                 ],
//                               ),
//                             ),
//                             SizedBox(width: 20),

//                             Expanded(
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'TAX %',
//                                     style: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Colors.black,
//                                     ),
//                                   ),
//                                   SizedBox(height: 5),
//                                   TextFormField(
//                                   controller: amount,
//                                   decoration: InputDecoration(
//                                     hintText: 'Enter tax',
//                                     hintStyle: TextStyle(
//                                       fontSize: 14 * effectiveScale,
//                                       color: Color(0xffCBC5CF),
//                                     ),
//                                     enabledBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     focusedBorder: OutlineInputBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                       borderSide: BorderSide.none,
//                                     ),
//                                     filled: true,
//                                     fillColor: Color(0xffEFE8F3),
//                                   ),
//                                 ),
                                  
                                          
//                                 ],
//                               ),
//                             ),
                           
//                           ],
//                         ),
//                         SizedBox(height: 20),
//                          Text(
//                           'FINAL TOTAL',
//                           style: TextStyle(
//                             fontSize: 14 * effectiveScale,
//                             color: Colors.black,
//                           ),
//                         ),
//                         SizedBox(height: 5),

//                         Container(
//                           padding: EdgeInsets.all(14),
//                           width: double.infinity,
//                           decoration: BoxDecoration(
//                             color: Color(0xffEFE8F3),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Text(
//                             'Rp 0', // nanti masukin function untuk hitung total 
//                             style: TextStyle(
//                               fontSize: 14 * effectiveScale,
//                               color: Colors.black,
//                             ),
//                           ),
//                         ),
//                       SizedBox(height: 30),

//                             // BUTTONS
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.end,
//                               children: [
//                                 ElevatedButton(
//                                   onPressed: () {
//                                     Navigator.pop(context);
//                                   },
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Color(0xffD5D4DF),
//                                     padding: isMobile
//                                         ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
//                                         : EdgeInsets.symmetric(
//                                             vertical: 20 * effectiveScale,
//                                             horizontal: 16 * effectiveScale,
//                                           ),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(5),
//                                     ),
//                                   ),
//                                   child: Text(
//                                     'CANCEL',
//                                     style: TextStyle(
//                                       fontSize: 12 * effectiveScale,
//                                       color: Color(0xff5E5757),
//                                     ),
//                                   ),
//                                 ),
//                                 SizedBox(width: 10),
//                                 ElevatedButton(
//                                   onPressed: () {
//                                   },
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Color(0xffE673B2),
//                                     padding: isMobile
//                                         ? EdgeInsets.symmetric(horizontal: 12, vertical: 12)
//                                         : EdgeInsets.symmetric(
//                                             vertical: 20 * effectiveScale,
//                                             horizontal: 16 * effectiveScale,
//                                           ),
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(5),
//                                     ),
//                                   ),
//                                   child: Text(
//                                     'SAVE',
//                                     style: TextStyle(
//                                       fontSize: 12 * effectiveScale,
//                                       color: Colors.white,
//                                     ),
//                                   ),
//                                 )
//                             ],
//                           )
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }


// }