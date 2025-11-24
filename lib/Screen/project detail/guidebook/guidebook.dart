import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';


//template utk page yg mw di reorder
class GuidePageModel {
  String id;
  String title;
  GuidePageModel({required this.id, required this.title});
}

class UploadedImageModel {
  final String name;
  final String url;
  UploadedImageModel({required this.name, required this.url});
}

//bagian utama seluruh guidebook
class GuidebookEdit extends StatefulWidget {
  final String projectId;
  const GuidebookEdit({super.key, required this.projectId});

  @override
  State<GuidebookEdit> createState() => GuidebookEditState();
}

class GuidebookEditState extends State<GuidebookEdit> {
  
  final QuillController _controller = QuillController.basic();
  final ScrollController _editorScrollController = ScrollController();
  final FocusNode _editorFocusNode = FocusNode();

  List<UploadedImageModel> _uploadedImages = [];
  UploadedImageModel? _selectedImage;

  @override
  void dispose() {
    _controller.dispose();
    _editorScrollController.dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }
//backend logic untuk image nnt kl  msh salah diganti ya
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, 
    );

    if (image != null) {
      try {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Uploading image...")),
        );

        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = '${widget.projectId}/$fileName'; 
        
        // Handling MimeType untuk Web
        String contentType = image.mimeType ?? 'image/$fileExt';
        if (image.mimeType == null && fileExt.isEmpty) {
           contentType = 'application/octet-stream';
        }

        // 1. Upload ke Supabase
        await Supabase.instance.client.storage
            .from('image guidebook') 
            .uploadBinary(
              filePath,
              bytes,
              fileOptions: FileOptions(contentType: contentType),
            );

        // 2. Dapatkan URL
        final String imageUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);

        // 3. Masukkan ke Editor
        _insertImageToEditor(imageUrl);

        // 4. Tambahkan ke List Dropdown & Set sebagai terpilih
        setState(() {
          final newImage = UploadedImageModel(name: image.name, url: imageUrl);
          _uploadedImages.add(newImage);
          _selectedImage = newImage; // Field otomatis terisi nama ini
        });

        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Upload failed: $e")),
          );
        }
      }
    }
  }

  // Fungsi Helper Insert ke Editor
  void _insertImageToEditor(String imageUrl) {
    final index = _controller.selection.baseOffset;
    final length = _controller.selection.extentOffset - index;
    _controller.replaceText(
      index,
      length,
      BlockEmbed.image(imageUrl), 
      null,
    );
    _controller.moveCursorToPosition(index + 1);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final scaleFactor = isMobile
            ? 1.0
            : (availableWidth / 1200).clamp(0.75, 1.0);

        //kl mobile gbs edit guidebook
        if (isMobile) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xffFFDAE7),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Please go to desktop version to edit guidebook',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20 * scaleFactor),
                ),
              ),
            ),
          );
        }

        
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            //list page
            Container(
              width: 300 * scaleFactor,
              child: PageList(scaleFactor: scaleFactor, projectId: widget.projectId,),
            ),

            //editor
            Expanded(
              child: LayoutBuilder(
                builder: (context, boxConstraints) {
                  return SingleChildScrollView(
                    child: Center(
                      child: Container(
                        width: 800 * scaleFactor,
                        constraints: BoxConstraints(
                          minHeight: boxConstraints.maxHeight, 
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: const [
                            BoxShadow(
                                blurRadius: 5, color: Colors.black12)
                          ],
                        ),
                        padding: EdgeInsets.all(40 * scaleFactor),
                        child: QuillEditor.basic(
                          controller: _controller,
                          scrollController: _editorScrollController,
                          focusNode: _editorFocusNode,
                          config:  QuillEditorConfig(
                            autoFocus: false,
                            scrollable: false, 
                            padding: EdgeInsets.zero,
                            placeholder:
                                'Tulis isi guidebook ....',
                            embedBuilders: FlutterQuillEmbeds.editorBuilders(
                              imageEmbedConfig: QuillEditorImageEmbedConfig(
                                onImageClicked: (String imagePath) {
       // Biarkan kosong. 
       // Dengan ini, saat gambar diklik, TIDAK AKAN ada popup yang muncul.
       debugPrint("Gambar diklik: $imagePath (Popup dinonaktifkan)");
    },
                              )
                            )

                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

           Container(
            width: 280 * scaleFactor,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(left: BorderSide(color: Colors.grey.shade300)),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16 * scaleFactor),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Text Property",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * scaleFactor,
                    ),
                  ),
                  SizedBox(height: 10 * scaleFactor),

                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    padding: const EdgeInsets.all(8),
                    
                    
                    child: Wrap(
                        spacing: 4, 
                        runSpacing: 8, 
                        alignment: WrapAlignment.start,
                        children: [
                          
                          // font size
                          QuillToolbarFontSizeButton(
                            controller: _controller,
                            options: QuillToolbarFontSizeButtonOptions(
                            childBuilder: (dynamic options, dynamic extraOptions) {
                              final safeExtraOptions = extraOptions as QuillToolbarFontSizeButtonExtraOptions;

                              final currentSize = safeExtraOptions.currentValue;

                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xffF0F0F0),
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    dropdownColor: Colors.white,
                                    value: (['8', '10', '12', '14', '16', '18', '24', '36', '48', '54', '66'].contains(currentSize)) 
                                        ? currentSize 
                                        : null,
                                    
                                    hint: Text(currentSize, style: const TextStyle(fontSize: 12, color: Colors.black)),
                                    isDense: true,
                                    icon: const Icon(Icons.arrow_drop_down, size: 18),
                                    menuMaxHeight: 200.0, 
                                    
                                    items: ['8', '10', '12', '14', '16', '18', '24', '36', '48', '54', '66']
                                        .map((String size) {
                                      return DropdownMenuItem<String>(
                                        value: size,
                                        child: Text(size, style: const TextStyle(fontSize: 12)),
                                      );
                                    }).toList(),
                                    
                                    onChanged: (String? newValue) {
                                      if (newValue != null) {
                                        _controller.formatSelection(
                                          Attribute.fromKeyValue(Attribute.size.key, newValue),
                                        );
                                      }
                                    },
                                  ),
                                ),
                              );
                            },
  
  
                          ),
                          ),

                          // bold, italic, underline
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.bold,
                            controller: _controller,
                          ),
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.italic,
                            controller: _controller,
                          ),
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.underline,
                            controller: _controller,
                          ),
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.strikeThrough,
                            controller: _controller,
                          ),

                          // warna teks
                          QuillToolbarColorButton(
                            controller: _controller,
                            isBackground: false, 
                          ),
                          //highlight
                          QuillToolbarColorButton(
                            controller: _controller,
                            isBackground: true, 
                          ),

                          // allignment
                          QuillToolbarSelectAlignmentButton(
                            controller: _controller,
                          ),

                          // lists
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.ol, 
                            controller: _controller,
                          ),
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.ul, // Bullet •
                            controller: _controller,
                          ),
                          
                          // indent
                          QuillToolbarIndentButton(
                            controller: _controller,
                            isIncrease: false, 
                          ),
                          QuillToolbarIndentButton(
                            controller: _controller,
                            isIncrease: true,
                          ),

                          // quote, link
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.blockQuote,
                            controller: _controller,
                          ),
                          QuillToolbarLinkStyleButton(
                            controller: _controller,
                          ),
                        ],
                      ),
                    ),
                  

                  SizedBox(height: 20 * scaleFactor),
                  const Divider(),
                   Text(
                    "Image Property",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * scaleFactor,
                    ),
                  ),
                  SizedBox(height: 10 * scaleFactor),
                  Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xffF0F0F0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<UploadedImageModel>(
                                value: _selectedImage,
                                hint: Text(
                                  "Select Image", 
                                  style: TextStyle(fontSize: 12 * scaleFactor, color: Colors.grey[600])
                                ),
                                isExpanded: true,
                                icon: const Icon(Icons.keyboard_arrow_down),
                                items: _uploadedImages.map((img) {
                                  return DropdownMenuItem(
                                    value: img,
                                    child: Text(
                                      img.name, 
                                      style: TextStyle(fontSize: 12 * scaleFactor),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    _selectedImage = val;
                                  });
                                  if (val != null) {
                                    _insertImageToEditor(val.url);
                                  }
                                },
                              ),
                            ),
                          ),
                          Container(
                            height: 24,
                            width: 1,
                            color: Colors.grey.shade400,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          InkWell(
                            onTap: _pickImage,
                            child: Tooltip(
                              message: "Upload New Image",
                              child: Icon(
                                Icons.add_photo_alternate_outlined, 
                                size: 20 * scaleFactor, 
                                color: const Color(0xffE673B2)
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                    
                    SizedBox(height: 5 * scaleFactor),
                    Text(
                      "*Select from list or click + to upload new",
                      style: TextStyle(fontSize: 10 * scaleFactor, color: Colors.grey),
                    ),

                    SizedBox(height: 20 * scaleFactor),
                    const Divider(),
                    const Text("Other Settings", style: TextStyle(color: Colors.grey)),
                  ],
                ),
            ),
           )
                  
                ],
              );
            
          
      },
    );
  }
}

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

  // datanya msh dummy nnt benerin
  Future<void> _fetchPages() async {
    await Future.delayed(const Duration(milliseconds: 800));

    // dummy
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

    // ---------------------------------------------------------
    // KODE ASLI DATABASE (UNCOMMENT NANTI SAAT DB SIAP)
    // ---------------------------------------------------------
    /*
    try {
      final response = await Supabase.instance.client
          .from('guidebook_pages')
          .select('id, title, order_index')
          .eq('project_id', widget.projectId)
          .order('order_index', ascending: true);
      
      List<GuidePageModel> fetchedPages = [];

      if (response.isNotEmpty) {
        fetchedPages = (response as List).map((item) {
          return GuidePageModel(
            id: item['id'].toString(), 
            title: item['title'] ?? "Untitled"
          );
        }).toList();
      } else {
        // Logic create default pages jika kosong...
      }

      if (mounted) {
        setState(() {
          _pages = fetchedPages;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching pages: $e");
      if (mounted) setState(() => _isLoading = false);
    }
    */
  }

  Future<void> _syncChangesToDB() async {
    // Debug print saja untuk saat ini
    debugPrint("Simulasi: Menyimpan perubahan urutan/nama ke Database...");
    
    /*
    // KODE ASLI NANTI:
    // Logic update ke Supabase (Update title atau order_index)
    */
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

          // List Halaman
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
                _syncChangesToDB(); // Panggil simulasi save
              },
              itemBuilder: (context, index) {
                final page = _pages[index];
                final isEditing = _editingPageId == page.id;
                final isSelected = _selectedIndex == index;

                return Container(
                  key: ValueKey(page.id), 
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color:  Colors.white,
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
                            onPressed: _saveTitle, //ini blm bs ngesave nnt dibenerin
                          )
                        : IconButton(
                            icon: Icon(Icons.close, color: Colors.red, size: 18),
                            onPressed: () {
                              if (_pages.length > 1) {
                                setState(() {
                                  _pages.removeAt(index);
                                  if (_selectedIndex >= _pages.length) _selectedIndex = 0;
                                });
                                _syncChangesToDB(); // Panggil simulasi save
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
