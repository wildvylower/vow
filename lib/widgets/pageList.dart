// File: lib/widgets/page_list_widget.dart

import 'package:flutter/material.dart';
import 'package:vow_web/models/guidebookModels.dart';

class PageList extends StatefulWidget {
  final double scaleFactor;
  final String projectId;

  const PageList({
    super.key, 
    required this.scaleFactor,
    required this.projectId 
  });

  @override
  State<PageList> createState() => _PageListState();
}

class _PageListState extends State<PageList> {
  List<GuidePageModel> _pages = [];
  bool _isLoading = true;

  String? _editingPageId;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchPages();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchPages() async {
    await Future.delayed(const Duration(milliseconds: 800));

    final List<GuidePageModel> dummyData = [
      GuidePageModel(id: '1', title: "Sampul Halaman"),
      GuidePageModel(id: '2', title: "1. Nama Pengantin"),
      GuidePageModel(id: '3', title: "2. Data Pengantin"),
      GuidePageModel(id: '4', title: "3. List Vendor"),
      GuidePageModel(id: '5', title: "4. Daftar Petugas"),
    ];

    if (mounted) {
      setState(() {
        _pages = dummyData;
        _isLoading = false;
      });
    }
  }

  Future<void> _syncChangesToDB() async {
    debugPrint("Simulasi: Menyimpan perubahan urutan/nama ke Database...");
  }

  void _addNewPage() {
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    setState(() {
      _pages.add(GuidePageModel(id: newId, title: ""));
      _selectedIndex = _pages.length - 1;
      _startEditing(_pages.last);
    });
    _syncChangesToDB(); 
  }

  void _startEditing(GuidePageModel page) {
    setState(() {
      _editingPageId = page.id;
      _textController.text = page.title;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  void _saveTitle() {
    if (_editingPageId != null) {
      final index = _pages.indexWhere((p) => p.id == _editingPageId);
      if (index != -1) {
        setState(() {
          _pages[index].title = _textController.text.trim().isEmpty
              ? "Halaman Baru"
              : _textController.text.trim();
          _editingPageId = null;
        });
        _syncChangesToDB(); 
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.scaleFactor;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Material( 
      color: Colors.white, 
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16 * scale),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Colors.pink.shade100)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Guidebook Pages",
                  style: TextStyle(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 12 * scale),
                ElevatedButton.icon(
                  onPressed: _addNewPage,
                  icon: Icon(Icons.add, size: 16 * scale, color: Colors.white,),
                  label: Text("Tambah Halaman",
                    style: TextStyle(fontSize: 14 * scale, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffE673B2),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ReorderableListView.builder(
              buildDefaultDragHandles: false,
              padding: EdgeInsets.all(12 * scale),
              itemCount: _pages.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final item = _pages.removeAt(oldIndex);
                  _pages.insert(newIndex, item);
                  
                  if (_selectedIndex == oldIndex) {
                    _selectedIndex = newIndex;
                  } else if (oldIndex < _selectedIndex && newIndex >= _selectedIndex) {
                    _selectedIndex--;
                  } else if (oldIndex > _selectedIndex && newIndex <= _selectedIndex) {
                    _selectedIndex++;
                  }
                });
                _syncChangesToDB();
              },
              itemBuilder: (context, index) {
                final page = _pages[index];
                final isEditing = _editingPageId == page.id;
                final isSelected = _selectedIndex == index;

                return Container(
                  key: ValueKey(page.id), 
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected 
                        ? Border.all(color: const Color(0xffE673B2), width: 2)
                        : null,
                    boxShadow: [
                      if(isSelected) 
                        const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
                    ]
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 2),
                    leading: ReorderableDragStartListener(
                      index: index,
                      child: const Icon(Icons.drag_indicator, color: Colors.grey),
                    ),
                    
                    title: isEditing
                        ? TextField(
                            controller: _textController,
                            focusNode: _focusNode,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "Nama halaman...",
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: (_) => _saveTitle(),
                            onTapOutside: (_) => _saveTitle(),
                          )
                        : InkWell(
                            onTap: () => setState(() => _selectedIndex = index),
                            onDoubleTap: () => _startEditing(page),
                            child: Text(
                              page.title,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                    
                    trailing: isEditing
                        ? IconButton(
                            icon: const Icon(Icons.check, color: Color(0xffE673B2)),
                            onPressed: _saveTitle,
                          )
                        : IconButton(
                            icon: Icon(Icons.close, color: Colors.red, size: 18),
                            onPressed: () {
                              if (_pages.length > 1) {
                                setState(() {
                                  _pages.removeAt(index);
                                  if (_selectedIndex >= _pages.length) _selectedIndex = 0;
                                });
                                _syncChangesToDB();
                              }
                            },
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}