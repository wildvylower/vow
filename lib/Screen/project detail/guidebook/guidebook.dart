import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vow_web/models/tableGuidebook.dart';
import 'package:vow_web/models/guidebookModels.dart';
import 'package:vow_web/widgets/pageList.dart';
import 'package:vow_web/widgets/tableEditor.dart';
import 'package:vow_web/widgets/embedImage.dart';

class GuidebookEdit extends StatefulWidget {
  final String projectId;
  const GuidebookEdit({super.key, required this.projectId});

  @override
  State<GuidebookEdit> createState() => GuidebookEditState();
}

class GuidebookEditState extends State<GuidebookEdit> {
  // --- STATE VARIABLES ---
  final QuillController _controller = QuillController.basic();
  final ScrollController _editorScrollController = ScrollController();
  final FocusNode _editorFocusNode = FocusNode();

  bool _isImageSelected = false;
  double _currentImageWidth = 300.0;
  double _currentImageHeight = 200.0;
  String _currentImageAlignment = 'left';
  String? _selectedImageUrl;
  int _selectedImageIndex = -1; // Tidak digunakan

  List<TableModel> _tables = [];
  TableModel? _selectedTable;
  int? _selectedTableIndex;

  double _zoomLevel = 1.0;
  final double _a4Width = 794.0;
  final double _a4Height = 1123.0;

  int? _selectedCellRow;
  int? _selectedCellCol;

  late ValueNotifier<Map<String, Map<String, dynamic>>> imageDimensionsNotifier;

  List<UploadedImageModel> _uploadedImages = [];
  UploadedImageModel? _selectedImage;

  @override
  void initState() {
    super.initState();
    imageDimensionsNotifier = ValueNotifier({});
    _controller.addListener(_checkSelectionType);
  }

  @override
  void dispose() {
    _controller.dispose();
    _editorScrollController.dispose();
    _editorFocusNode.dispose();
    imageDimensionsNotifier.dispose();
    for (var table in _tables) {
      table.dispose();
    }
    super.dispose();
  }

  void _checkSelectionType() {
    final index = _controller.selection.baseOffset;
    if (index < 0) {
      setState(() {
        _isImageSelected = false;
        _selectedImageIndex = -1;
      });
      return;
    }

    try {
      final delta = _controller.document.toDelta();
      var offset = 0;
      int imageIndex = 0;

      for (final op in delta.toList()) {
        if (op.key == 'insert') {
          final data = op.data;

          // Check if it's a String (image URL from BlockEmbed.image)
          if (data is String &&
              (data.startsWith('http') || data.contains('.'))) {
            if (offset <= index && index < offset + 1) {
              setState(() {
                _isImageSelected = true;
                _selectedImageUrl = data;
                _selectedImageIndex = imageIndex;
                // Get dimensions and alignment from the notifier
                if (imageDimensionsNotifier.value.containsKey(data)) {
                  _currentImageWidth =
                      imageDimensionsNotifier.value[data]!['width'] ?? 300.0;
                  _currentImageHeight =
                      imageDimensionsNotifier.value[data]!['height'] ?? 200.0;
                  _currentImageAlignment =
                      imageDimensionsNotifier.value[data]!['alignment'] ??
                      'left';
                } else {
                  _currentImageWidth = 300.0;
                  _currentImageHeight = 200.0;
                  _currentImageAlignment = 'left';
                }
              });
              debugPrint('Image selected: $data');
              return;
            }
            offset += 1;
            imageIndex++;
          }
          // Then check if it's a Map with image key (fallback)
          else if (data is Map && data.containsKey('image')) {
            if (offset <= index && index < offset + 1) {
              setState(() {
                _isImageSelected = true;
                _selectedImageUrl = data['image'];
                _selectedImageIndex = imageIndex;
                _currentImageWidth = (data['width'] as double?) ?? 300.0;
                _currentImageHeight = (data['height'] as double?) ?? 200.0;
                _currentImageAlignment =
                    (data['alignment'] as String?) ?? 'left';
              });
              debugPrint('Image selected from map: ${data['image']}');
              return;
            }
            offset += 1;
            imageIndex++;
          } else if (data is String) {
            offset += data.length;
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking selection: $e');
    }

    setState(() {
      _isImageSelected = false;
      _selectedImageIndex = -1;
    });
  }

  void _updateImageWidth(double width) {
    setState(() {
      _currentImageWidth = width;
    });
    _updateImageDimensions();
  }

  void _updateImageHeight(double height) {
    setState(() {
      _currentImageHeight = height;
    });
    _updateImageDimensions();
  }

  void _updateImageAlignment(String alignment) {
    setState(() {
      _currentImageAlignment = alignment;
    });
    _updateImageDimensions();
  }

  void _updateImageDimensions() {
    if (_selectedImageUrl == null) {
      debugPrint('Error: _selectedImageUrl is null');
      return;
    }

    // Update the notifier so CustomImageEmbedBuilder rebuilds
    final newDimensions = Map<String, Map<String, dynamic>>.from(
      imageDimensionsNotifier.value,
    );
    newDimensions[_selectedImageUrl!] = {
      'width': _currentImageWidth,
      'height': _currentImageHeight,
      'alignment': _currentImageAlignment,
    };
    imageDimensionsNotifier.value = newDimensions;

    setState(() {});
    debugPrint(
      'Image $_selectedImageUrl resized to: $_currentImageWidth x $_currentImageHeight, alignment: $_currentImageAlignment',
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (image != null) {
      try {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Uploading image...")));

        final bytes = await image.readAsBytes();
        final fileExt = image.name.split('.').last;
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = '${widget.projectId}/$fileName';

        String contentType = image.mimeType ?? 'image/$fileExt';

        await Supabase.instance.client.storage
            .from('image guidebook')
            .uploadBinary(
              filePath,
              bytes,
              fileOptions: FileOptions(contentType: contentType),
            );

        final String imageUrl = Supabase.instance.client.storage
            .from('image guidebook')
            .getPublicUrl(filePath);

        _insertImageToEditor(imageUrl);

        setState(() {
          final newImage = UploadedImageModel(name: image.name, url: imageUrl);
          _uploadedImages.add(newImage);
          _selectedImage = newImage;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Image uploaded successfully!")),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text("Upload failed: $e")));
        }
      }
    }
  }

  void _insertImageToEditor(String imageUrl) {
    final index = _controller.selection.baseOffset;
    final length = _controller.selection.extentOffset - index;

    _controller.replaceText(index, length, BlockEmbed.image(imageUrl), null);
    _controller.moveCursorToPosition(index + 1);
  }

  void _addNewTable() {
    final newTable = TableModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      rows: 3,
      columns: 3,
    );
    setState(() {
      _tables.add(newTable);
      _selectedTable = newTable;
      _selectedTableIndex = _tables.length - 1;
      _selectedCellRow = 0; // Pilih sel awal
      _selectedCellCol = 0;
    });
  }

  void _addRow() {
    if (_selectedTable != null) {
      setState(() {
        _selectedTable!.controllers.add(
          List.generate(
            _selectedTable!.columns,
            (j) => TextEditingController(),
          ),
        );
        _selectedTable!.rowHeights.add(45.0);
        _selectedTable!.cellStyles.add(
          List.generate(_selectedTable!.columns, (j) => CellStyle()),
        ); // Tambahkan style row baru
        _selectedTable!.rows++;
      });
    }
  }

  void _addColumn() {
    if (_selectedTable != null) {
      setState(() {
        for (var row in _selectedTable!.controllers) {
          row.add(TextEditingController());
        }
        for (var styleRow in _selectedTable!.cellStyles) {
          styleRow.add(CellStyle()); // Tambahkan style kolom baru
        }
        _selectedTable!.columnWidths.add(150.0);
        _selectedTable!.columns++;
      });
    }
  }

  void _deleteRow(int rowIndex) {
    if (_selectedTable != null && _selectedTable!.rows > 1) {
      setState(() {
        for (var controller in _selectedTable!.controllers[rowIndex]) {
          controller.dispose();
        }
        _selectedTable!.controllers.removeAt(rowIndex);
        _selectedTable!.rowHeights.removeAt(rowIndex);
        _selectedTable!.cellStyles.removeAt(rowIndex); // Hapus style row
        _selectedTable!.rows--;
        _selectedCellRow = 0; // Reset selection
        _selectedCellCol = 0;
      });
    }
  }

  void _deleteColumn(int colIndex) {
    if (_selectedTable != null && _selectedTable!.columns > 1) {
      setState(() {
        for (var row in _selectedTable!.controllers) {
          row[colIndex].dispose();
          row.removeAt(colIndex);
        }
        for (var styleRow in _selectedTable!.cellStyles) {
          styleRow.removeAt(colIndex); // Hapus style kolom
        }
        _selectedTable!.columnWidths.removeAt(colIndex);
        _selectedTable!.columns--;
        _selectedCellRow = 0; // Reset selection
        _selectedCellCol = 0;
      });
    }
  }

  void _updateColumnWidth(int colIndex, double width) {
    if (_selectedTable != null) {
      setState(() {
        _selectedTable!.columnWidths[colIndex] = width.clamp(50.0, 500.0);
      });
    }
  }

  void _updateRowHeight(int rowIndex, double height) {
    if (_selectedTable != null) {
      setState(() {
        _selectedTable!.rowHeights[rowIndex] = height.clamp(30.0, 200.0);
      });
    }
  }

  void _updateTableFontSize(double size) {
    if (_selectedTable != null) {
      setState(() {
        _selectedTable!.fontSize = size.clamp(8.0, 24.0);
      });
    }
  }

  void _deleteTable() {
    if (_selectedTableIndex != null) {
      setState(() {
        _tables[_selectedTableIndex!].dispose();
        _tables.removeAt(_selectedTableIndex!);
        _selectedTable = null;
        _selectedTableIndex = null;
        _selectedCellRow = null;
        _selectedCellCol = null;
      });
    }
  }

  void _selectCell(int row, int col) {
    setState(() {
      // Logic untuk memilih tabel harus ada di sini (jika di klik di dalam TableEditorWidget)
      if (_selectedTableIndex == null ||
          _tables[_selectedTableIndex!].id != _tables.first.id) {
        _selectedTable = _tables[0]; // Asumsi selalu ada minimal 1 tabel
        _selectedTableIndex = 0;
      }

      _selectedCellRow = row;
      _selectedCellCol = col;
    });
  }

  void _toggleCellBold() {
    if (_selectedTable != null &&
        _selectedCellRow != null &&
        _selectedCellCol != null) {
      setState(() {
        final current =
            _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!];
        _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!] =
            current.copyWith(isBold: !current.isBold);
      });
    }
  }

  void _toggleCellItalic() {
    if (_selectedTable != null &&
        _selectedCellRow != null &&
        _selectedCellCol != null) {
      setState(() {
        final current =
            _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!];
        _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!] =
            current.copyWith(isItalic: !current.isItalic);
      });
    }
  }

  void _toggleCellUnderline() {
    if (_selectedTable != null &&
        _selectedCellRow != null &&
        _selectedCellCol != null) {
      setState(() {
        final current =
            _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!];
        _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!] =
            current.copyWith(isUnderline: !current.isUnderline);
      });
    }
  }

  void _zoomIn() =>
      setState(() => _zoomLevel = (_zoomLevel + 0.1).clamp(0.5, 2.0));
  void _zoomOut() =>
      setState(() => _zoomLevel = (_zoomLevel - 0.1).clamp(0.5, 2.0));
  void _resetZoom() => setState(() => _zoomLevel = 1.0);

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final scaleFactor = (availableWidth / 1200).clamp(0.75, 1.0);

        if (isMobile) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            color: Colors.white,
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
            Container(
              width: 300 * scaleFactor,
              child: PageList(
                scaleFactor: scaleFactor,
                projectId: widget.projectId,
              ),
            ),

            // TENGAH: Editor Area
            Expanded(
              child: Column(
                children: [
                  // Zoom Control Bar
                  Container(
                    padding: const EdgeInsets.all(10),
                    color: Colors.grey.shade200,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove),
                          onPressed: _zoomOut,
                          tooltip: 'Zoom Out (Ctrl + -)',
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Text(
                            '${(_zoomLevel * 100).toInt()}%',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _zoomIn,
                          tooltip: 'Zoom In (Ctrl + +)',
                        ),
                        const SizedBox(width: 16),
                        TextButton.icon(
                          onPressed: _resetZoom,
                          icon: const Icon(Icons.fit_screen, size: 16),
                          label: const Text('100%'),
                        ),
                      ],
                    ),
                  ),

                  // A4 Editor with Zoom
                  Expanded(
                    child: Container(
                      color: Colors.grey.shade300,
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 2.0,
                        boundaryMargin: const EdgeInsets.all(100),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(40),
                          child: Center(
                            child: Transform.scale(
                              scale: _zoomLevel,
                              child: Container(
                                width: _a4Width,
                                constraints: BoxConstraints(
                                  minHeight: _a4Height,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(60),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Quill Editor
                                    QuillEditor.basic(
                                      controller: _controller,
                                      scrollController: _editorScrollController,
                                      focusNode: _editorFocusNode,
                                      config: QuillEditorConfig(
                                        autoFocus: false,
                                        scrollable: false,
                                        padding: EdgeInsets.zero,
                                        placeholder: 'Tulis isi guidebook ....',
                                        embedBuilders: [
                                          CustomImageEmbedBuilder(
                                            imageDimensionsNotifier,
                                          ),
                                          ...FlutterQuillEmbeds.editorBuilders(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    // Table Editor Widget
                                    TableEditorWidget(
                                      tables: _tables,
                                      selectedTableIndex: _selectedTableIndex,
                                      selectedCellRow: _selectedCellRow,
                                      selectedCellCol: _selectedCellCol,
                                      scaleFactor: scaleFactor,
                                      onUpdateColumnWidth: _updateColumnWidth,
                                      onUpdateRowHeight: _updateRowHeight,
                                      onTableDeselect:
                                          () => setState(() {
                                            _selectedTable = null;
                                            _selectedTableIndex = null;
                                            _selectedCellRow = null;
                                            _selectedCellCol = null;
                                          }),
                                      onCellTap:
                                          (row, col) => setState(() {
                                            _selectedTable =
                                                _tables[_selectedTableIndex!]; // Re-select table
                                            _selectedCellRow = row;
                                            _selectedCellCol = col;
                                          }),
                                      onAddRow: _addRow,
                                      onAddColumn: _addColumn,
                                      onDeleteTable: _deleteTable,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // KANAN: Property Panel (Toolbar)
            Container(
              width: 280 * scaleFactor,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(left: BorderSide(color: Color(0xffD9D9D9))),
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
                        border: Border.all(color: Color(0xffD9D9D9)),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 8,
                        alignment: WrapAlignment.start,
                        children: [
                          // Font Size Button
                          QuillToolbarFontSizeButton(
                            controller: _controller,
                            options: QuillToolbarFontSizeButtonOptions(
                              childBuilder: (
                                dynamic options,
                                dynamic extraOptions,
                              ) {
                                final safeExtraOptions =
                                    extraOptions
                                        as QuillToolbarFontSizeButtonExtraOptions;
                                final currentSize =
                                    safeExtraOptions.currentValue;

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 0,
                                  ),
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xffF0F0F0),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: Color(0xffD9D9D9),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      dropdownColor: Colors.white,
                                      value:
                                          ([
                                                '8',
                                                '10',
                                                '12',
                                                '14',
                                                '16',
                                                '18',
                                                '24',
                                                '36',
                                                '48',
                                                '54',
                                                '66',
                                              ].contains(currentSize))
                                              ? currentSize
                                              : null,
                                      hint: Text(
                                        currentSize,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black,
                                        ),
                                      ),
                                      isDense: true,
                                      icon: const Icon(
                                        Icons.arrow_drop_down,
                                        size: 18,
                                      ),
                                      menuMaxHeight: 200.0,
                                      items:
                                          [
                                            '8',
                                            '10',
                                            '12',
                                            '14',
                                            '16',
                                            '18',
                                            '24',
                                            '36',
                                            '48',
                                            '54',
                                            '66',
                                          ].map((String size) {
                                            return DropdownMenuItem<String>(
                                              value: size,
                                              child: Text(
                                                size,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                      onChanged: (String? newValue) {
                                        if (newValue != null) {
                                          _controller.formatSelection(
                                            Attribute.fromKeyValue(
                                              Attribute.size.key,
                                              newValue,
                                            ),
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          // Font Family Button
                          // Font Family Button
                          QuillToolbarFontFamilyButton(
                            controller: _controller,
                            options: QuillToolbarFontFamilyButtonOptions(
                              childBuilder: (
                                dynamic options,
                                dynamic extraOptions,
                              ) {
                                final safeExtraOptions =
                                    extraOptions
                                        as QuillToolbarFontFamilyButtonExtraOptions;
                                final currentFamily =
                                    safeExtraOptions.currentValue;

                                final fontFamilies = [
                                  'Roboto',
                                  'Lato',
                                  'Open Sans',
                                  'Playfair Display',
                                  'Montserrat',
                                  'Poppins',
                                  'Inter',
                                  'Ubuntu',
                                  'Raleway',
                                  'Crimson Text',
                                ];

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 0,
                                  ),
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xffF0F0F0),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: Color(0xffD9D9D9),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      dropdownColor: Colors.white,
                                      value:
                                          fontFamilies.contains(currentFamily)
                                              ? currentFamily
                                              : null,
                                      hint: Text(
                                        currentFamily,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black,
                                        ),
                                      ),
                                      isDense: true,
                                      icon: const Icon(
                                        Icons.arrow_drop_down,
                                        size: 18,
                                      ),
                                      menuMaxHeight: 200.0,
                                      items:
                                          fontFamilies.map((String family) {
                                            return DropdownMenuItem<String>(
                                              value: family,
                                              child: Text(
                                                family,
                                                style: GoogleFonts.getFont(
                                                  family,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                      onChanged: (String? newValue) {
                                        if (newValue != null) {
                                          final index =
                                              _controller.selection.baseOffset;
                                          final length =
                                              _controller
                                                  .selection
                                                  .extentOffset -
                                              index;

                                          if (length > 0) {
                                            final fontFamily =
                                                GoogleFonts.getFont(
                                                  newValue,
                                                ).fontFamily;
                                            _controller.formatSelection(
                                              Attribute.fromKeyValue(
                                                'font',
                                                fontFamily,
                                              ),
                                            );
                                          } else {
                                            debugPrint(
                                              'Please select text first',
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          // Bold Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.bold,
                            controller: _controller,
                          ),

                          // Italic Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.italic,
                            controller: _controller,
                          ),

                          // Underline Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.underline,
                            controller: _controller,
                          ),

                          // Strikethrough Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.strikeThrough,
                            controller: _controller,
                          ),

                          // Text Color Button
                          QuillToolbarColorButton(
                            controller: _controller,
                            isBackground: false,
                          ),

                          // Background Color Button
                          QuillToolbarColorButton(
                            controller: _controller,
                            isBackground: true,
                          ),

                          // Align Left Button
                          QuillToolbarToggleStyleButton(
                            controller: _controller,
                            attribute: Attribute.leftAlignment,
                          ),

                          // Align Center Button
                          QuillToolbarToggleStyleButton(
                            controller: _controller,
                            attribute: Attribute.centerAlignment,
                          ),

                          // Align Right Button
                          QuillToolbarToggleStyleButton(
                            controller: _controller,
                            attribute: Attribute.rightAlignment,
                          ),

                          // Ordered List Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.ol,
                            controller: _controller,
                          ),

                          // Unordered List Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.ul,
                            controller: _controller,
                          ),

                          // Decrease Indent Button
                          QuillToolbarIndentButton(
                            controller: _controller,
                            isIncrease: false,
                          ),

                          // Increase Indent Button
                          QuillToolbarIndentButton(
                            controller: _controller,
                            isIncrease: true,
                          ),

                          // Quote Button
                          QuillToolbarToggleStyleButton(
                            attribute: Attribute.blockQuote,
                            controller: _controller,
                          ),

                          // Link Button
                          QuillToolbarLinkStyleButton(controller: _controller),
                        ],
                      ),
                    ),

                    SizedBox(height: 20 * scaleFactor),
                    const Divider(),

                    // IMAGE PROPERTIES
                    Text(
                      "Image Property",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14 * scaleFactor,
                      ),
                    ),
                    SizedBox(height: 10 * scaleFactor),

                    if (_isImageSelected) ...[
                      // Image selected - show resize controls
                      Container(
                        padding: EdgeInsets.all(12 * scaleFactor),
                        decoration: BoxDecoration(
                          color: Color(0xffFFF2F7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Color(0xffFFDAE7)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Width: ${_currentImageWidth.toStringAsFixed(0)}px",
                              style: TextStyle(
                                fontSize: 12 * scaleFactor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8 * scaleFactor),
                            Slider(
                              value: _currentImageWidth,
                              min: 100,
                              max: 800,
                              divisions: 35,
                              onChanged: _updateImageWidth,
                              activeColor: const Color(0xffE673B2),
                              inactiveColor: Colors.grey.shade300,
                            ),

                            SizedBox(height: 12 * scaleFactor),

                            // Height Control
                            Text(
                              "Height: ${_currentImageHeight.toStringAsFixed(0)}px",
                              style: TextStyle(
                                fontSize: 12 * scaleFactor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8 * scaleFactor),
                            Slider(
                              value: _currentImageHeight,
                              min: 100,
                              max: 600,
                              divisions: 25,
                              onChanged: _updateImageHeight,
                              activeColor: const Color(0xffE673B2),
                              inactiveColor: Colors.grey.shade300,
                            ),

                            SizedBox(height: 12 * scaleFactor),

                            // Alignment Control
                            Text(
                              "Alignment",
                              style: TextStyle(
                                fontSize: 12 * scaleFactor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 8 * scaleFactor),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed:
                                        () => _updateImageAlignment('left'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          _currentImageAlignment == 'left'
                                              ? const Color(0xffE673B2)
                                              : Colors.grey.shade300,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.format_align_left,
                                      color:
                                          _currentImageAlignment == 'left'
                                              ? Colors.white
                                              : Colors.black,
                                      size: 16,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8 * scaleFactor),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed:
                                        () => _updateImageAlignment('center'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          _currentImageAlignment == 'center'
                                              ? const Color(0xffE673B2)
                                              : Colors.grey.shade300,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.format_align_center,
                                      color:
                                          _currentImageAlignment == 'center'
                                              ? Colors.white
                                              : Colors.black,
                                      size: 16,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8 * scaleFactor),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed:
                                        () => _updateImageAlignment('right'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          _currentImageAlignment == 'right'
                                              ? const Color(0xffE673B2)
                                              : Colors.grey.shade300,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.format_align_right,
                                      color:
                                          _currentImageAlignment == 'right'
                                              ? Colors.white
                                              : Colors.black,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      // No image selected - show upload and select controls
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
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
                                    style: TextStyle(
                                      fontSize: 12 * scaleFactor,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  isExpanded: true,
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 18,
                                  ),
                                  items:
                                      _uploadedImages.isEmpty
                                          ? [
                                            DropdownMenuItem(
                                              enabled: false,
                                              child: Text(
                                                "No images uploaded",
                                                style: TextStyle(
                                                  fontSize: 12 * scaleFactor,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ),
                                          ]
                                          : _uploadedImages.map((img) {
                                            return DropdownMenuItem(
                                              value: img,
                                              child: Text(
                                                img.name,
                                                style: TextStyle(
                                                  fontSize: 12 * scaleFactor,
                                                ),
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
                                  color: const Color(0xffE673B2),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 8 * scaleFactor),
                      Text(
                        "*Select from list or click + to upload new image",
                        style: TextStyle(
                          fontSize: 10 * scaleFactor,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(height: 8 * scaleFactor),
                      Text(
                        "*Click image in editor to resize it",
                        style: TextStyle(
                          fontSize: 10 * scaleFactor,
                          color: Colors.grey,
                        ),
                      ),
                    ],

                    SizedBox(height: 20 * scaleFactor),
                    const Divider(),

                    SizedBox(height: 20),

                    // Button Insert Table
                    SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _addNewTable,
                        icon: const Icon(Icons.table_chart, size: 16),
                        label: const Text(
                          "Insert Table",
                          style: TextStyle(fontSize: 12),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff6366F1),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),

                    // TABLE CELL FORMATTING BARU
                    if (_selectedTable != null &&
                        _selectedCellRow != null &&
                        _selectedCellCol != null) ...[
                      SizedBox(height: 20 * scaleFactor),
                      const Divider(),

                      Text(
                        "Table Cell Formatting",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14 * scaleFactor,
                          color: const Color(0xff6366F1),
                        ),
                      ),
                      SizedBox(height: 10 * scaleFactor),
                      Text(
                        "Cell: Row ${_selectedCellRow! + 1}, Col ${_selectedCellCol! + 1}",
                        style: TextStyle(
                          fontSize: 11 * scaleFactor,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      SizedBox(height: 10 * scaleFactor),

                      // Text Style Buttons
                      Row(
                        children: [
                          // BOLD
                          _buildTableCellStyleButton(
                            label: "B",
                            icon: Icons.format_bold,
                            isActive:
                                _selectedTable!
                                    .cellStyles[_selectedCellRow!][_selectedCellCol!]
                                    .isBold,
                            onPressed: _toggleCellBold,
                            fontWeight: FontWeight.bold,
                          ),
                          SizedBox(width: 8 * scaleFactor),
                          // ITALIC
                          _buildTableCellStyleButton(
                            label: "I",
                            icon: Icons.format_italic,
                            isActive:
                                _selectedTable!
                                    .cellStyles[_selectedCellRow!][_selectedCellCol!]
                                    .isItalic,
                            onPressed: _toggleCellItalic,
                            fontStyle: FontStyle.italic,
                          ),
                          SizedBox(width: 8 * scaleFactor),
                          // UNDERLINE <--- TAMBAHKAN INI
                          _buildTableCellStyleButton(
                            label: "U",
                            icon: Icons.format_underline,
                            isActive:
                                _selectedTable!
                                    .cellStyles[_selectedCellRow!][_selectedCellCol!]
                                    .isUnderline,
                            onPressed: _toggleCellUnderline,
                            decoration: TextDecoration.underline,
                          ),
                        ],
                      ),

                      SizedBox(height: 8 * scaleFactor),

                      // Merge/Unmerge Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                // Simple 2x1 merge
                                setState(() {
                                  _selectedTable!.mergedCells.add(
                                    MergedCell(
                                      startRow: _selectedCellRow!,
                                      startCol: _selectedCellCol!,
                                      rowSpan: 1,
                                      colSpan: 2,
                                    ),
                                  );
                                });
                              },
                              icon: const Icon(Icons.call_merge, size: 14),
                              label: const Text(
                                "Merge →",
                                style: TextStyle(fontSize: 11),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange.shade100,
                                foregroundColor: Colors.orange.shade900,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 8 * scaleFactor),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _selectedTable!.mergedCells.removeWhere(
                                    (m) => m.isStart(
                                      _selectedCellRow!,
                                      _selectedCellCol!,
                                    ),
                                  );
                                });
                              },
                              icon: const Icon(Icons.call_split, size: 14),
                              label: const Text(
                                "Unmerge",
                                style: TextStyle(fontSize: 11),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade100,
                                foregroundColor: Colors.red.shade900,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 8 * scaleFactor),

                      Text(
                        "*Click cell to select, then use formatting",
                        style: TextStyle(
                          fontSize: 10 * scaleFactor,
                          color: Colors.grey,
                        ),
                      ),
                    ],

                    SizedBox(height: 8 * scaleFactor),
                    Text(
                      "*Click cell to select, then use formatting",
                      style: TextStyle(
                        fontSize: 10 * scaleFactor,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Widget Pembantu untuk Tombol Style Sel Tabel
  Widget _buildTableCellStyleButton({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onPressed,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    TextDecoration? decoration,
  }) {
    return Expanded(
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: fontWeight,
            fontStyle: fontStyle,
            decoration: decoration,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isActive ? const Color(0xff6366F1) : Colors.grey.shade300,
          foregroundColor: isActive ? Colors.white : Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }
}


// import 'package:flutter/material.dart';
// import 'package:responsive_framework/responsive_framework.dart';
// import 'package:flutter_quill/flutter_quill.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:vow_web/models/tableGuidebook.dart';

// //template utk page yg mw di reorder
// class GuidePageModel {
//   String id;
//   String title;
//   GuidePageModel({required this.id, required this.title});
// }

// class UploadedImageModel {
//   final String name;
//   final String url;
//   UploadedImageModel({required this.name, required this.url});
// }

// class TableModel {
//   String id;
//   List<List<TextEditingController>> controllers;
//   List<double> columnWidths; // Width untuk setiap column
//   List<double> rowHeights; // Height untuk setiap row
//   List<List<CellStyle>> cellStyles; // Add ini
//   List<MergedCell> mergedCells; // Add ini
//   double fontSize; // Font size untuk table
//   int rows;
//   int columns;

//   TableModel({
//     required this.id,
//     required this.rows,
//     required this.columns,
//   }) : controllers = List.generate(
//           rows,
//           (i) => List.generate(columns, (j) => TextEditingController()),
//         ),
//         columnWidths = List.generate(columns, (i) => 150.0), // Default 150px
//         rowHeights = List.generate(rows, (i) => 45.0), // Default 45px
//         fontSize = 12.0, // Default font size
//         cellStyles = List.generate( // Inisialisasi CellStyles
//           rows,
//           (i) => List.generate(columns, (j) => CellStyle()), // Setiap sel dimulai dengan gaya default
//         ),
//         mergedCells = [];

//   void dispose() {
//     for (var row in controllers) {
//       for (var controller in row) {
//         controller.dispose();
//       }
//     }
//   }
// }

// //bagian utama seluruh guidebook
// class GuidebookEdit extends StatefulWidget {
//   final String projectId;
//   const GuidebookEdit({super.key, required this.projectId});

//   @override
//   State<GuidebookEdit> createState() => GuidebookEditState();
// }

// class GuidebookEditState extends State<GuidebookEdit> {
  
//   final QuillController _controller = QuillController.basic();
//   final ScrollController _editorScrollController = ScrollController();
//   final FocusNode _editorFocusNode = FocusNode();
//   bool _isImageSelected = false;
//   double _currentImageWidth = 300.0;
//   double _currentImageHeight = 200.0;
//   String _currentImageAlignment = 'left';
//   String? _selectedImageUrl;
//   int _selectedImageIndex = -1;
//   List<TableModel> _tables = [];
//   TableModel? _selectedTable;
//   int? _selectedTableIndex;
//   double _zoomLevel = 1.0;
//   final double _a4Width = 794.0;
//   final double _a4Height = 1123.0;
//   int? _selectedCellRow;
//   int? _selectedCellCol;


//   // Add this to share dimensions with CustomImageEmbedBuilder
//   late ValueNotifier<Map<String, Map<String, dynamic>>> imageDimensionsNotifier;

//   List<UploadedImageModel> _uploadedImages = [];
//   UploadedImageModel? _selectedImage;

//   @override
//   void initState() {
//     super.initState();
//     imageDimensionsNotifier = ValueNotifier({});
//     _controller.addListener(_checkSelectionType);
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     _editorScrollController.dispose();
//     _editorFocusNode.dispose();
//     imageDimensionsNotifier.dispose();
//     for (var table in _tables) {
//       table.dispose();
//     }
//     super.dispose();
//   }

//   void _checkSelectionType() {
//     final index = _controller.selection.baseOffset;
//     if (index < 0) {
//       setState(() {
//         _isImageSelected = false;
//         _selectedImageIndex = -1;
//       });
//       return;
//     }

//     try {
//       final delta = _controller.document.toDelta();
//       var offset = 0;
//       int imageIndex = 0;
      
//       for (final op in delta.toList()) {
//         if (op.key == 'insert') {
//           final data = op.data;
          
//           // Check if it's a String (image URL from BlockEmbed.image)
//           if (data is String && (data.startsWith('http') || data.contains('.'))) {
//             if (offset <= index && index < offset + 1) {
//               setState(() {
//                 _isImageSelected = true;
//                 _selectedImageUrl = data;
//                 _selectedImageIndex = imageIndex;
//                 // Get dimensions and alignment from the notifier
//                 if (imageDimensionsNotifier.value.containsKey(data)) {
//                   _currentImageWidth = imageDimensionsNotifier.value[data]!['width'] ?? 300.0;
//                   _currentImageHeight = imageDimensionsNotifier.value[data]!['height'] ?? 200.0;
//                   _currentImageAlignment = imageDimensionsNotifier.value[data]!['alignment'] ?? 'left';
//                 } else {
//                   _currentImageWidth = 300.0;
//                   _currentImageHeight = 200.0;
//                   _currentImageAlignment = 'left';
//                 }
//               });
//               debugPrint('Image selected: $data');
//               return;
//             }
//             offset += 1;
//             imageIndex++;
//           } 
//           // Then check if it's a Map with image key (fallback)
//           else if (data is Map && data.containsKey('image')) {
//             if (offset <= index && index < offset + 1) {
//               setState(() {
//                 _isImageSelected = true;
//                 _selectedImageUrl = data['image'];
//                 _selectedImageIndex = imageIndex;
//                 _currentImageWidth = (data['width'] as double?) ?? 300.0;
//                 _currentImageHeight = (data['height'] as double?) ?? 200.0;
//                 _currentImageAlignment = (data['alignment'] as String?) ?? 'left';
//               });
//               debugPrint('Image selected from map: ${data['image']}');
//               return;
//             }
//             offset += 1;
//             imageIndex++;
//           } 
//           else if (data is String) {
//             offset += data.length;
//           }
//         }
//       }
//     } catch (e) {
//       debugPrint('Error checking selection: $e');
//     }

//     setState(() {
//       _isImageSelected = false;
//       _selectedImageIndex = -1;
//     });
//   }

//   void _updateImageWidth(double width) {
//     setState(() {
//       _currentImageWidth = width;
//     });
//     _updateImageDimensions();
//   }

//   void _updateImageHeight(double height) {
//     setState(() {
//       _currentImageHeight = height;
//     });
//     _updateImageDimensions();
//   }

//   void _updateImageAlignment(String alignment) {
//     setState(() {
//       _currentImageAlignment = alignment;
//     });
//     _updateImageDimensions();
//   }

//   void _updateImageDimensions() {
//     if (_selectedImageUrl == null) {
//       debugPrint('Error: _selectedImageUrl is null');
//       return;
//     }

//     // Update the notifier so CustomImageEmbedBuilder rebuilds
//     final newDimensions = Map<String, Map<String, dynamic>>.from(
//       imageDimensionsNotifier.value,
//     );
//     newDimensions[_selectedImageUrl!] = {
//       'width': _currentImageWidth,
//       'height': _currentImageHeight,
//       'alignment': _currentImageAlignment,
//     };
//     imageDimensionsNotifier.value = newDimensions;

//     setState(() {});
//     debugPrint('Image $_selectedImageUrl resized to: $_currentImageWidth x $_currentImageHeight, alignment: $_currentImageAlignment');
//   }

//   Future<void> _pickImage() async {
//     final ImagePicker picker = ImagePicker();
//     final XFile? image = await picker.pickImage(
//       source: ImageSource.gallery,
//       imageQuality: 70,
//     );

//     if (image != null) {
//       try {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Uploading image...")),
//         );

//         final bytes = await image.readAsBytes();
//         final fileExt = image.name.split('.').last;
//         final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
//         final filePath = '${widget.projectId}/$fileName';

//         String contentType = image.mimeType ?? 'image/$fileExt';

//         await Supabase.instance.client.storage
//             .from('image guidebook')
//             .uploadBinary(
//               filePath,
//               bytes,
//               fileOptions: FileOptions(contentType: contentType),
//             );

//         final String imageUrl = Supabase.instance.client.storage
//             .from('image guidebook')
//             .getPublicUrl(filePath);

//         _insertImageToEditor(imageUrl);

//         setState(() {
//           final newImage = UploadedImageModel(name: image.name, url: imageUrl);
//           _uploadedImages.add(newImage);
//           _selectedImage = newImage;
//         });

//         if (mounted) {
//           ScaffoldMessenger.of(context).hideCurrentSnackBar();
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text("Image uploaded successfully!")),
//           );
//         }
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text("Upload failed: $e")),
//           );
//         }
//       }
//     }
//   }

//   void _insertImageToEditor(String imageUrl) {
//     final index = _controller.selection.baseOffset;
//     final length = _controller.selection.extentOffset - index;

//     _controller.replaceText(
//       index,
//       length,
//       BlockEmbed.image(imageUrl),
//       null,
//     );
//     _controller.moveCursorToPosition(index + 1);
//   }

//   void _addNewTable() {
//   final newTable = TableModel(
//     id: DateTime.now().millisecondsSinceEpoch.toString(),
//     rows: 3,
//     columns: 3,
//   );

//   setState(() {
//     _tables.add(newTable);
//     _selectedTable = newTable;
//     _selectedTableIndex = _tables.length - 1;
//   });
// }

// void _addRow() {
//   if (_selectedTable != null) {
//     setState(() {
//       _selectedTable!.controllers.add(
//         List.generate(_selectedTable!.columns, (j) => TextEditingController()),
//       );
//       _selectedTable!.rowHeights.add(45.0); // Add default height
//       _selectedTable!.rows++;
//     });
//   }
// }


// // UBAH fungsi _addColumn untuk include column width
// void _addColumn() {
//   if (_selectedTable != null) {
//     setState(() {
//       for (var row in _selectedTable!.controllers) {
//         row.add(TextEditingController());
//       }
//       _selectedTable!.columnWidths.add(150.0); // Add default width
//       _selectedTable!.columns++;
//     });
//   }
// }

// // UBAH fungsi _deleteRow
// void _deleteRow(int rowIndex) {
//   if (_selectedTable != null && _selectedTable!.rows > 1) {
//     setState(() {
//       for (var controller in _selectedTable!.controllers[rowIndex]) {
//         controller.dispose();
//       }
//       _selectedTable!.controllers.removeAt(rowIndex);
//       _selectedTable!.rowHeights.removeAt(rowIndex);
//       _selectedTable!.rows--;
//     });
//   }
// }

// // UBAH fungsi _deleteColumn
// void _deleteColumn(int colIndex) {
//   if (_selectedTable != null && _selectedTable!.columns > 1) {
//     setState(() {
//       for (var row in _selectedTable!.controllers) {
//         row[colIndex].dispose();
//         row.removeAt(colIndex);
//       }
//       _selectedTable!.columnWidths.removeAt(colIndex);
//       _selectedTable!.columns--;
//     });
//   }
// }

// // TAMBAHKAN fungsi untuk update column width
// void _updateColumnWidth(int colIndex, double width) {
//   if (_selectedTable != null) {
//     setState(() {
//       _selectedTable!.columnWidths[colIndex] = width.clamp(50.0, 500.0);
//     });
//   }
// }

// // TAMBAHKAN fungsi untuk update row height
// void _updateRowHeight(int rowIndex, double height) {
//   if (_selectedTable != null) {
//     setState(() {
//       _selectedTable!.rowHeights[rowIndex] = height.clamp(30.0, 200.0);
//     });
//   }
// }

// // TAMBAHKAN fungsi untuk update font size
// void _updateTableFontSize(double size) {
//   if (_selectedTable != null) {
//     setState(() {
//       _selectedTable!.fontSize = size.clamp(8.0, 24.0);
//     });
//   }
// }

// void _deleteTable() {
//   if (_selectedTableIndex != null) {
//     setState(() {
//       _tables[_selectedTableIndex!].dispose();
//       _tables.removeAt(_selectedTableIndex!);
//       _selectedTable = null;
//       _selectedTableIndex = null;
//     });
//   }
// }

// void _toggleCellBold() {
//   if (_selectedTable != null && _selectedCellRow != null && _selectedCellCol != null) {
//     setState(() {
//       final current = _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!];
//       _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!] = 
//           current.copyWith(isBold: !current.isBold);
//     });
//   }
// }

// void _toggleCellItalic() {
//   if (_selectedTable != null && _selectedCellRow != null && _selectedCellCol != null) {
//     setState(() {
//       final current = _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!];
//       _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!] = 
//           current.copyWith(isItalic: !current.isItalic);
//     });
//   }
// }

// // BAGIAN 4: Zoom controls
// void _zoomIn() => setState(() => _zoomLevel = (_zoomLevel + 0.1).clamp(0.5, 2.0));
// void _zoomOut() => setState(() => _zoomLevel = (_zoomLevel - 0.1).clamp(0.5, 2.0));
// void _resetZoom() => setState(() => _zoomLevel = 1.0);


// Widget _buildTableEditor(double scaleFactor) {
//   if (_tables.isEmpty) return const SizedBox.shrink();

//   return GestureDetector(
//     behavior: HitTestBehavior.opaque,
//     onTap: () {
//       // Deselect table when clicking outside
//       setState(() {
//         _selectedTable = null;
//         _selectedTableIndex = null;
//       });
//     },
//     child: Column(
//       children: List.generate(_tables.length, (tableIndex) {
//         final table = _tables[tableIndex];
//         final isSelected = _selectedTableIndex == tableIndex;

//         return GestureDetector(
//           onTap: () {
//             setState(() {
//               _selectedTable = table;
//               _selectedTableIndex = tableIndex;
//             });
//           },
//           child: Container(
//             margin: EdgeInsets.only(bottom: 20 * scaleFactor),
//             padding: EdgeInsets.symmetric(vertical : 12 * scaleFactor),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(8),
//               color: Colors.white,
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 // Table Header dengan Actions
//                 if (isSelected)
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Row(
//                         children: [
//                           IconButton(
//                             icon: const Icon(Icons.add_circle_outline, size: 18),
//                             onPressed: _addRow,
//                             tooltip: 'Add Row',
//                             color: const Color(0xffE673B2),
//                             padding: EdgeInsets.zero,
//                             constraints: const BoxConstraints(),
//                           ),
//                           SizedBox(width: 8 * scaleFactor),
//                           IconButton(
//                             icon: const Icon(Icons.view_column, size: 18),
//                             onPressed: _addColumn,
//                             tooltip: 'Add Column',
//                             color: const Color(0xffE673B2),
//                             padding: EdgeInsets.zero,
//                             constraints: const BoxConstraints(),
//                           ),
//                           SizedBox(width: 8 * scaleFactor),
//                           IconButton(
//                             icon: const Icon(Icons.delete_outline, size: 18),
//                             onPressed: _deleteTable,
//                             tooltip: 'Delete Table',
//                             color: Colors.red,
//                             padding: EdgeInsets.zero,
//                             constraints: const BoxConstraints(),
//                           ),
//                         ],
//                       ),
//                       // Font Size Control
//                       Row(
//                         children: [
//                           Text(
//                             'Font: ',
//                             style: TextStyle(
//                               fontSize: 12 * scaleFactor,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                           Container(
//                             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                             decoration: BoxDecoration(
//                               color: const Color(0xffF0F0F0),
//                               borderRadius: BorderRadius.circular(4),
//                               border: Border.all(color: Colors.grey.shade300),
//                             ),
//                             child: DropdownButtonHideUnderline(
//                               child: DropdownButton<double>(
//                                 value: table.fontSize,
//                                 isDense: true,
//                                 icon: const Icon(Icons.arrow_drop_down, size: 16),
//                                 items: [8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0, 24.0]
//                                     .map((size) => DropdownMenuItem(
//                                           value: size,
//                                           child: Text(
//                                             size.toInt().toString(),
//                                             style: TextStyle(fontSize: 11 * scaleFactor),
//                                           ),
//                                         ))
//                                     .toList(),
//                                 onChanged: (val) {
//                                   if (val != null) _updateTableFontSize(val);
//                                 },
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
                
//                 SizedBox(height: 10 * scaleFactor),

//                 // Table Content dengan resize handles
//                 Table(
//                   border: TableBorder.all(
//                     color: isSelected ? Colors.black : Colors.grey.shade300,
//                     width: isSelected ? 1.5 : 1,
//                   ),
//                   columnWidths: Map.fromIterable(
//                     List.generate(table.columns, (i) => i),
//                     key: (i) => i,
//                     value: (i) => FixedColumnWidth(table.columnWidths[i]),
//                   ),
//                   children: List.generate(table.rows, (rowIndex) {
//                     return TableRow(
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                       ),
//                       children: List.generate(table.columns, (colIndex) {
//                         return Container(
//                           height: table.rowHeights[rowIndex],
//                           padding: EdgeInsets.all(8 * scaleFactor),
//                           child: Stack(
//                             children: [
//                               // Text Field
//                               TextField(
//                                 controller: table.controllers[rowIndex][colIndex],
//                                 decoration: const InputDecoration(
//                                   border: InputBorder.none,
//                                   isDense: true,
//                                   contentPadding: EdgeInsets.zero,
//                                   hintText: '',
//                                 ),
//                                 style: TextStyle(
//                                   fontSize: table.fontSize,
//                                   fontWeight: table.cellStyles[rowIndex][colIndex].isBold 
//                                       ? FontWeight.bold 
//                                       : (rowIndex == 0 ? FontWeight.bold : FontWeight.normal),
//                                   fontStyle: table.cellStyles[rowIndex][colIndex].isItalic 
//                                       ? FontStyle.italic 
//                                       : FontStyle.normal,
//                                   decoration: table.cellStyles[rowIndex][colIndex].isUnderline 
//                                       ? TextDecoration.underline 
//                                       : TextDecoration.none,
//                                 ),
//                                 maxLines: null,
//                                 onTap: () => setState(() {
//                                   _selectedCellRow = rowIndex;
//                                   _selectedCellCol = colIndex;
//                                 }),
//                               ),
                              
//                               // Column Resize Handle (right edge)
//                               if (isSelected)
//                                 Positioned(
//                                   right: -4,
//                                   top: 0,
//                                   bottom: 0,
//                                   child: GestureDetector(
//                                     onPanUpdate: (details) {
//                                       _updateColumnWidth(
//                                         colIndex,
//                                         table.columnWidths[colIndex] + details.delta.dx,
//                                       );
//                                     },
//                                     child: MouseRegion(
//                                       cursor: SystemMouseCursors.resizeColumn,
//                                       child: Container(
//                                         width: 8,
//                                         color: Colors.transparent,
//                                         child: Center(
//                                           child: Container(
//                                             width: 2,
//                                             color: const Color(0xffE673B2).withOpacity(0.5),
//                                           ),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
                              
//                               // Row Resize Handle (bottom edge)
//                               if (isSelected)
//                                 Positioned(
//                                   bottom: -4,
//                                   left: 0,
//                                   right: 0,
//                                   child: GestureDetector(
//                                     onPanUpdate: (details) {
//                                       _updateRowHeight(
//                                         rowIndex,
//                                         table.rowHeights[rowIndex] + details.delta.dy,
//                                       );
//                                     },
//                                     child: MouseRegion(
//                                       cursor: SystemMouseCursors.resizeRow,
//                                       child: Container(
//                                         height: 8,
//                                         color: Colors.transparent,
//                                         child: Center(
//                                           child: Container(
//                                             height: 2,
//                                             color: const Color(0xffE673B2).withOpacity(0.5),
//                                           ),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ),
                              
//                               // Delete column button (first row only)
//                               if (isSelected && rowIndex == 0 && table.columns > 1)
//                                 Positioned(
//                                   top: -8,
//                                   right: -8,
//                                   child: Container(
//                                     decoration: BoxDecoration(
//                                       color: Colors.red,
//                                       shape: BoxShape.circle,
//                                     ),
//                                     child: IconButton(
//                                       icon: const Icon(Icons.close, size: 10, color: Colors.white),
//                                       onPressed: () => _deleteColumn(colIndex),
//                                       padding: EdgeInsets.all(4),
//                                       constraints: const BoxConstraints(),
//                                       tooltip: 'Delete Column',
//                                     ),
//                                   ),
//                                 ),
                              
//                               // Delete row button (first column only)
//                               if (isSelected && colIndex == 0 && table.rows > 1)
//                                 Positioned(
//                                   left: -8,
//                                   top: -8,
//                                   child: Container(
//                                     decoration: BoxDecoration(
//                                       color: Colors.red,
//                                       shape: BoxShape.circle,
//                                     ),
//                                     child: IconButton(
//                                       icon: const Icon(Icons.close, size: 10, color: Colors.white),
//                                       onPressed: () => _deleteRow(rowIndex),
//                                       padding: EdgeInsets.all(4),
//                                       constraints: const BoxConstraints(),
//                                       tooltip: 'Delete Row',
//                                     ),
//                                   ),
//                                 ),
//                             ],
//                           ),
//                         );
//                       }),
//                     );
//                   }),
//                 ),
//               ],
//             ),
//           ),
//         );
//       }),
//     ),
//   );
// }

//   @override
//   Widget build(BuildContext context) {
//     final isMobile = ResponsiveBreakpoints.of(context).isMobile;

//     return LayoutBuilder(
//       builder: (context, constraints) {
//         final availableWidth = constraints.maxWidth;
//         final scaleFactor = isMobile
//             ? 1.0
//             : (availableWidth / 1200).clamp(0.75, 1.0);

//         if (isMobile) {
//           return Container(
//             width: double.infinity,
//             height: double.infinity,
//             color: Colors.white,
//             child: Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(20),
//                 child: Text(
//                   'Please go to desktop version to edit guidebook',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(fontSize: 20 * scaleFactor),
//                 ),
//               ),
//             ),
//           );
//         }

//         return Row(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             Container(
//               width: 300 * scaleFactor,
//               child: PageList(scaleFactor: scaleFactor, projectId: widget.projectId,),
//             ),

//          Expanded(
//   child: Column(
//     children: [
//       // Zoom Control Bar
//       Container(
//         padding: const EdgeInsets.all(10),
//         color: Colors.grey.shade200,
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             IconButton(
//               icon: const Icon(Icons.remove),
//               onPressed: _zoomOut,
//               tooltip: 'Zoom Out (Ctrl + -)',
//             ),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(4),
//                 border: Border.all(color: Colors.grey.shade300),
//               ),
//               child: Text(
//                 '${(_zoomLevel * 100).toInt()}%',
//                 style: const TextStyle(
//                   fontSize: 14,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//             IconButton(
//               icon: const Icon(Icons.add),
//               onPressed: _zoomIn,
//               tooltip: 'Zoom In (Ctrl + +)',
//             ),
//             const SizedBox(width: 16),
//             TextButton.icon(
//               onPressed: _resetZoom,
//               icon: const Icon(Icons.fit_screen, size: 16),
//               label: const Text('100%'),
//             ),
//           ],
//         ),
//       ),
      
//             // A4 Editor with Zoom
//             Expanded(
//               child: Container(
//                 color: Colors.grey.shade300,
//                 child: InteractiveViewer(
//                   minScale: 0.5,
//                   maxScale: 2.0,
//                   boundaryMargin: const EdgeInsets.all(100),
//                   child: SingleChildScrollView(
//                     padding: const EdgeInsets.all(40),
//                     child: Center(
//                       child: Transform.scale(
//                         scale: _zoomLevel,
//                         child: Container(
//                           width: _a4Width,
//                           constraints: BoxConstraints(minHeight: _a4Height),
//                           decoration: BoxDecoration(
//                             color: Colors.white,
//                             boxShadow: [
//                               BoxShadow(
//                                 color: Colors.black26,
//                                 blurRadius: 10,
//                                 offset: Offset(0, 4),
//                               ),
//                             ],
//                           ),
//                           padding: const EdgeInsets.all(60),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               QuillEditor.basic(
//                                 controller: _controller,
//                                 scrollController: _editorScrollController,
//                                 focusNode: _editorFocusNode,
//                                 config: QuillEditorConfig(
//                                   autoFocus: false,
//                                   scrollable: false,
//                                   padding: EdgeInsets.zero,
//                                   placeholder: 'Tulis isi guidebook ....',
//                                   embedBuilders: [
//                                     CustomImageEmbedBuilder(imageDimensionsNotifier),
//                                     ...FlutterQuillEmbeds.editorBuilders(),
//                                   ],
//                                 ),
//                               ),
//                               const SizedBox(height: 20),
//                               _buildTableEditor(1.0),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),


//             Container(
//               width: 280 * scaleFactor,
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 border: Border(left: BorderSide(color: Color(0xffD9D9D9))),
//               ),
//               child: SingleChildScrollView(
//                 padding: EdgeInsets.all(16 * scaleFactor),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     // TEXT PROPERTIES
//                     Text(
//                       "Text Property",
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 14 * scaleFactor,
//                       ),
//                     ),
//                     SizedBox(height: 10 * scaleFactor),

//                     Container(
//                       width: double.infinity,
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(8),
//                         border: Border.all(color:Color(0xffD9D9D9)),
//                       ),
//                       padding: const EdgeInsets.all(8),
//                       child: Wrap(
//                         spacing: 4, 
//                         runSpacing: 8, 
//                         alignment: WrapAlignment.start,
//                         children: [
//                           // Font Size Button
//                           QuillToolbarFontSizeButton(
//                             controller: _controller,
//                             options: QuillToolbarFontSizeButtonOptions(
//                               childBuilder: (dynamic options, dynamic extraOptions) {
//                                 final safeExtraOptions = extraOptions as QuillToolbarFontSizeButtonExtraOptions;
//                                 final currentSize = safeExtraOptions.currentValue;

//                                 return Container(
//                                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
//                                   height: 40,
//                                   decoration: BoxDecoration(
//                                     color: const Color(0xffF0F0F0),
//                                     borderRadius: BorderRadius.circular(5),
//                                     border: Border.all(color: Color(0xffD9D9D9)),
//                                   ),
//                                   child: DropdownButtonHideUnderline(
//                                     child: DropdownButton<String>(
//                                       dropdownColor: Colors.white,
//                                       value: (['8', '10', '12', '14', '16', '18', '24', '36', '48', '54', '66'].contains(currentSize)) 
//                                           ? currentSize 
//                                           : null,
//                                       hint: Text(currentSize, style: const TextStyle(fontSize: 12, color: Colors.black)),
//                                       isDense: true,
//                                       icon: const Icon(Icons.arrow_drop_down, size: 18),
//                                       menuMaxHeight: 200.0, 
//                                       items: ['8', '10', '12', '14', '16', '18', '24', '36', '48', '54', '66']
//                                           .map((String size) {
//                                         return DropdownMenuItem<String>(
//                                           value: size,
//                                           child: Text(size, style: const TextStyle(fontSize: 12)),
//                                         );
//                                       }).toList(),
//                                       onChanged: (String? newValue) {
//                                         if (newValue != null) {
//                                           _controller.formatSelection(
//                                             Attribute.fromKeyValue(Attribute.size.key, newValue),
//                                           );
//                                         }
//                                       },
//                                     ),
//                                   ),
//                                 );
//                               },
//                             ),
//                           ),

//                            // Font Family Button
//                                                     // Font Family Button
//                           QuillToolbarFontFamilyButton(
//                             controller: _controller,
//                             options: QuillToolbarFontFamilyButtonOptions(
//                               childBuilder: (dynamic options, dynamic extraOptions) {
//                                 final safeExtraOptions = extraOptions as QuillToolbarFontFamilyButtonExtraOptions;
//                                 final currentFamily = safeExtraOptions.currentValue;

//                                 final fontFamilies = [
//                                   'Roboto',
//                                   'Lato',
//                                   'Open Sans',
//                                   'Playfair Display',
//                                   'Montserrat',
//                                   'Poppins',
//                                   'Inter',
//                                   'Ubuntu',
//                                   'Raleway',
//                                   'Crimson Text',
//                                 ];

//                                 return Container(
//                                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
//                                   height: 40,
//                                   decoration: BoxDecoration(
//                                     color: const Color(0xffF0F0F0),
//                                     borderRadius: BorderRadius.circular(5),
//                                     border: Border.all(color: Color(0xffD9D9D9)),
//                                   ),
//                                   child: DropdownButtonHideUnderline(
//                                     child: DropdownButton<String>(
//                                       dropdownColor: Colors.white,
//                                       value: fontFamilies.contains(currentFamily) 
//                                           ? currentFamily 
//                                           : null,
//                                       hint: Text(
//                                         currentFamily,
//                                         style: const TextStyle(fontSize: 12, color: Colors.black),
//                                       ),
//                                       isDense: true,
//                                       icon: const Icon(Icons.arrow_drop_down, size: 18),
//                                       menuMaxHeight: 200.0,
//                                       items: fontFamilies.map((String family) {
//                                         return DropdownMenuItem<String>(
//                                           value: family,
//                                           child: Text(
//                                             family,
//                                             style: 
//                                             GoogleFonts.getFont(family, fontSize: 12),
//                                           ),
//                                         );
//                                       }).toList(),
//                                       onChanged: (String? newValue) {
//                                         if (newValue != null) {
//                                           final index = _controller.selection.baseOffset;
//                                           final length = _controller.selection.extentOffset - index;
                                          
//                                           if (length > 0) {
//                                             final fontFamily = GoogleFonts.getFont(newValue).fontFamily;
//                                             _controller.formatSelection(
//                                               Attribute.fromKeyValue('font', fontFamily),
//                                             );
//                                           } else {
//                                             debugPrint('Please select text first');
//                                           }
//                                         }
//                                       },
//                                     ),
//                                   ),
//                                 );
//                               },
//                             ),
//                           ),

                          

//                           // Bold Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.bold,
//                             controller: _controller,
//                           ),
                          
//                           // Italic Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.italic,
//                             controller: _controller,
//                           ),
                          
//                           // Underline Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.underline,
//                             controller: _controller,
//                           ),
                          
//                           // Strikethrough Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.strikeThrough,
//                             controller: _controller,
//                           ),

//                           // Text Color Button
//                           QuillToolbarColorButton(
//                             controller: _controller,
//                             isBackground: false, 
//                           ),
                          
//                           // Background Color Button
//                           QuillToolbarColorButton(
//                             controller: _controller,
//                             isBackground: true, 
//                           ),

//                           // Align Left Button
//                           QuillToolbarToggleStyleButton(
//                             controller: _controller, 
//                             attribute: Attribute.leftAlignment,
//                           ),
                          
//                           // Align Center Button
//                           QuillToolbarToggleStyleButton(
//                             controller: _controller, 
//                             attribute: Attribute.centerAlignment,
//                           ),
                          
//                           // Align Right Button
//                           QuillToolbarToggleStyleButton(
//                             controller: _controller, 
//                             attribute: Attribute.rightAlignment,
//                           ),

//                           // Ordered List Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.ol, 
//                             controller: _controller,
//                           ),
                          
//                           // Unordered List Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.ul,
//                             controller: _controller,
//                           ),
                          
//                           // Decrease Indent Button
//                           QuillToolbarIndentButton(
//                             controller: _controller,
//                             isIncrease: false, 
//                           ),
                          
//                           // Increase Indent Button
//                           QuillToolbarIndentButton(
//                             controller: _controller,
//                             isIncrease: true,
//                           ),

//                           // Quote Button
//                           QuillToolbarToggleStyleButton(
//                             attribute: Attribute.blockQuote,
//                             controller: _controller,
//                           ),
                          
//                           // Link Button
//                           QuillToolbarLinkStyleButton(
//                             controller: _controller,
//                           ),
//                         ],
//                       ),
//                     ), 

//                     SizedBox(height: 20 * scaleFactor),
//                     const Divider(),
                    
//                     // IMAGE PROPERTIES
//                     Text(
//                       "Image Property",
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         fontSize: 14 * scaleFactor,
//                       ),
//                     ),
//                     SizedBox(height: 10 * scaleFactor),

//                     if (_isImageSelected) ...[
//                       // Image selected - show resize controls
//                       Container(
//                         padding: EdgeInsets.all(12 * scaleFactor),
//                         decoration: BoxDecoration(
//                           color: Color(0xffFFF2F7),
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(color: Color(0xffFFDAE7)),
//                         ),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
                            
//                             Text(
//                               "Width: ${_currentImageWidth.toStringAsFixed(0)}px",
//                               style: TextStyle(
//                                 fontSize: 12 * scaleFactor, 
//                                 fontWeight: FontWeight.w600
//                               ),
//                             ),
//                             SizedBox(height: 8 * scaleFactor),
//                             Slider(
//                               value: _currentImageWidth,
//                               min: 100,
//                               max: 800,
//                               divisions: 35,
//                               onChanged: _updateImageWidth,
//                               activeColor: const Color(0xffE673B2),
//                               inactiveColor: Colors.grey.shade300,
//                             ),

//                             SizedBox(height: 12 * scaleFactor),
                            
//                             // Height Control
//                             Text(
//                               "Height: ${_currentImageHeight.toStringAsFixed(0)}px",
//                               style: TextStyle(
//                                 fontSize: 12 * scaleFactor, 
//                                 fontWeight: FontWeight.w600
//                               ),
//                             ),
//                             SizedBox(height: 8 * scaleFactor),
//                             Slider(
//                               value: _currentImageHeight,
//                               min: 100,
//                               max: 600,
//                               divisions: 25,
//                               onChanged: _updateImageHeight,
//                               activeColor: const Color(0xffE673B2),
//                               inactiveColor: Colors.grey.shade300,
//                             ),

//                             SizedBox(height: 12 * scaleFactor),
                            
//                             // Alignment Control
//                             Text(
//                               "Alignment",
//                               style: TextStyle(
//                                 fontSize: 12 * scaleFactor, 
//                                 fontWeight: FontWeight.w600
//                               ),
//                             ),
//                             SizedBox(height: 8 * scaleFactor),
//                             Row(
//                               children: [
//                                 Expanded(
//                                   child: ElevatedButton(
//                                     onPressed: () => _updateImageAlignment('left'),
//                                     style: ElevatedButton.styleFrom(
//                                       backgroundColor: _currentImageAlignment == 'left' 
//                                           ? const Color(0xffE673B2)
//                                           : Colors.grey.shade300,
//                                       padding: const EdgeInsets.symmetric(vertical: 8),
//                                     ),
//                                     child: Icon(
//                                       Icons.format_align_left,
//                                       color: _currentImageAlignment == 'left' 
//                                           ? Colors.white
//                                           : Colors.black,
//                                       size: 16,
//                                     ),
//                                   ),
//                                 ),
//                                 SizedBox(width: 8 * scaleFactor),
//                                 Expanded(
//                                   child: ElevatedButton(
//                                     onPressed: () => _updateImageAlignment('center'),
//                                     style: ElevatedButton.styleFrom(
//                                       backgroundColor: _currentImageAlignment == 'center' 
//                                           ? const Color(0xffE673B2)
//                                           : Colors.grey.shade300,
//                                       padding: const EdgeInsets.symmetric(vertical: 8),
//                                     ),
//                                     child: Icon(
//                                       Icons.format_align_center,
//                                       color: _currentImageAlignment == 'center' 
//                                           ? Colors.white
//                                           : Colors.black,
//                                       size: 16,
//                                     ),
//                                   ),
//                                 ),
//                                 SizedBox(width: 8 * scaleFactor),
//                                 Expanded(
//                                   child: ElevatedButton(
//                                     onPressed: () => _updateImageAlignment('right'),
//                                     style: ElevatedButton.styleFrom(
//                                       backgroundColor: _currentImageAlignment == 'right' 
//                                           ? const Color(0xffE673B2)
//                                           : Colors.grey.shade300,
//                                       padding: const EdgeInsets.symmetric(vertical: 8),
//                                     ),
//                                     child: Icon(
//                                       Icons.format_align_right,
//                                       color: _currentImageAlignment == 'right' 
//                                           ? Colors.white
//                                           : Colors.black,
//                                       size: 16,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ],
//                         ),
//                       ),
//                     ] else ...[
//                       // No image selected - show upload and select controls
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//                         decoration: BoxDecoration(
//                           color: const Color(0xffF0F0F0),
//                           borderRadius: BorderRadius.circular(8),
//                           border: Border.all(color: Colors.grey.shade300),
//                         ),
//                         child: Row(
//                           children: [
//                             Expanded(
//                               child: DropdownButtonHideUnderline(
//                                 child: DropdownButton<UploadedImageModel>(
//                                   value: _selectedImage,
//                                   hint: Text(
//                                     "Select Image",
//                                     style: TextStyle(
//                                       fontSize: 12 * scaleFactor,
//                                       color: Colors.grey[600],
//                                     ),
//                                   ),
//                                   isExpanded: true,
//                                   icon: const Icon(Icons.keyboard_arrow_down, size: 18),
//                                   items: _uploadedImages.isEmpty
//                                       ? [
//                                           DropdownMenuItem(
//                                             enabled: false,
//                                             child: Text(
//                                               "No images uploaded",
//                                               style: TextStyle(
//                                                 fontSize: 12 * scaleFactor,
//                                                 color: Colors.grey,
//                                               ),
//                                             ),
//                                           )
//                                         ]
//                                       : _uploadedImages.map((img) {
//                                           return DropdownMenuItem(
//                                             value: img,
//                                             child: Text(
//                                               img.name,
//                                               style: TextStyle(fontSize: 12 * scaleFactor),
//                                               overflow: TextOverflow.ellipsis,
//                                             ),
//                                           );
//                                         }).toList(),
//                                   onChanged: (val) {
//                                     setState(() {
//                                       _selectedImage = val;
//                                     });
//                                     if (val != null) {
//                                       _insertImageToEditor(val.url);
//                                     }
//                                   },
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               height: 24,
//                               width: 1,
//                               color: Colors.grey.shade400,
//                               margin: const EdgeInsets.symmetric(horizontal: 8),
//                             ),
//                             InkWell(
//                               onTap: _pickImage,
//                               child: Tooltip(
//                                 message: "Upload New Image",
//                                 child: Icon(
//                                   Icons.add_photo_alternate_outlined,
//                                   size: 20 * scaleFactor,
//                                   color: const Color(0xffE673B2),
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                       SizedBox(height: 8 * scaleFactor),
//                       Text(
//                         "*Select from list or click + to upload new image",
//                         style: TextStyle(
//                           fontSize: 10 * scaleFactor,
//                           color: Colors.grey,
//                         ),
//                       ),
//                       SizedBox(height: 8 * scaleFactor),
//                       Text(
//                         "*Click image in editor to resize it",
//                         style: TextStyle(
//                           fontSize: 10 * scaleFactor,
//                           color: Colors.grey,
//                         ),
//                       ),
//                     ],

//                     SizedBox(height: 20 * scaleFactor),
//                     const Divider(),

//                     SizedBox(height: 20),

//                     SizedBox(
//                     width: double.infinity,
//                     child: ElevatedButton.icon(
//                       onPressed: _addNewTable,
//                       icon: const Icon(Icons.table_chart, size: 16),
//                       label: const Text("Insert Table", style: TextStyle(fontSize: 12)),
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: const Color(0xff6366F1),
//                         foregroundColor: Colors.white,
//                         padding: const EdgeInsets.symmetric(vertical: 12),
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                       ),
//                     ),
//                   ),
                  
//                   if (_selectedTable != null && _selectedCellRow != null && _selectedCellCol != null) ...[
//   SizedBox(height: 20 * scaleFactor),
//   const Divider(),
  
//   Text(
//     "Table Cell Formatting",
//     style: TextStyle(
//       fontWeight: FontWeight.bold,
//       fontSize: 14 * scaleFactor,
//       color: const Color(0xff6366F1),
//     ),
//   ),
//   SizedBox(height: 10 * scaleFactor),
  
//   Text(
//     "Cell: Row ${_selectedCellRow! + 1}, Col ${_selectedCellCol! + 1}",
//     style: TextStyle(
//       fontSize: 11 * scaleFactor,
//       color: Colors.grey.shade600,
//       fontStyle: FontStyle.italic,
//     ),
//   ),
//   SizedBox(height: 10 * scaleFactor),
  
//   // Text Style Buttons
//   Row(
//     children: [
//       Expanded(
//         child: ElevatedButton.icon(
//           onPressed: _toggleCellBold,
//           icon: const Icon(Icons.format_bold, size: 16),
//           label: const Text("B", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
//           style: ElevatedButton.styleFrom(
//             backgroundColor: _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!].isBold
//                 ? const Color(0xff6366F1)
//                 : Colors.grey.shade300,
//             foregroundColor: _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!].isBold
//                 ? Colors.white
//                 : Colors.black,
//             padding: const EdgeInsets.symmetric(vertical: 8),
//           ),
//         ),
//       ),
//       SizedBox(width: 8 * scaleFactor),
//       Expanded(
//         child: ElevatedButton.icon(
//           onPressed: _toggleCellItalic,
//           icon: const Icon(Icons.format_italic, size: 16),
//           label: const Text("I", style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
//           style: ElevatedButton.styleFrom(
//             backgroundColor: _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!].isItalic
//                 ? const Color(0xff6366F1)
//                 : Colors.grey.shade300,
//             foregroundColor: _selectedTable!.cellStyles[_selectedCellRow!][_selectedCellCol!].isItalic
//                 ? Colors.white
//                 : Colors.black,
//             padding: const EdgeInsets.symmetric(vertical: 8),
//           ),
//         ),
//       ),
//     ],
//   ),
  
//   SizedBox(height: 8 * scaleFactor),
  
//   // Merge/Unmerge Buttons
//   Row(
//     children: [
//       Expanded(
//         child: ElevatedButton.icon(
//           onPressed: () {
//             // Simple 2x1 merge
//             setState(() {
//               _selectedTable!.mergedCells.add(MergedCell(
//                 startRow: _selectedCellRow!,
//                 startCol: _selectedCellCol!,
//                 rowSpan: 1,
//                 colSpan: 2,
//               ));
//             });
//           },
//           icon: const Icon(Icons.call_merge, size: 14),
//           label: const Text("Merge →", style: TextStyle(fontSize: 11)),
//           style: ElevatedButton.styleFrom(
//             backgroundColor: Colors.orange.shade100,
//             foregroundColor: Colors.orange.shade900,
//             padding: const EdgeInsets.symmetric(vertical: 8),
//           ),
//         ),
//       ),
//       SizedBox(width: 8 * scaleFactor),
//       Expanded(
//         child: ElevatedButton.icon(
//           onPressed: () {
//             setState(() {
//               _selectedTable!.mergedCells.removeWhere(
//                 (m) => m.isStart(_selectedCellRow!, _selectedCellCol!)
//               );
//             });
//           },
//           icon: const Icon(Icons.call_split, size: 14),
//           label: const Text("Unmerge", style: TextStyle(fontSize: 11)),
//           style: ElevatedButton.styleFrom(
//             backgroundColor: Colors.red.shade100,
//             foregroundColor: Colors.red.shade900,
//             padding: const EdgeInsets.symmetric(vertical: 8),
//           ),
//         ),
//       ),
//     ],
//   ),
  
//   SizedBox(height: 8 * scaleFactor),
  
//   Text(
//     "*Click cell to select, then use formatting",
//     style: TextStyle(fontSize: 10 * scaleFactor, color: Colors.grey),
//   ),
// ],

// // BAGIAN 7: Update TextField di table untuk apply cell styling:



//                   ],
//                 ),
//               ),
//             )
//           ],
//         );
//       },
//     );
//   }
// }

// // Custom image embed builder
// class CustomImageEmbedBuilder extends EmbedBuilder {
//   final ValueNotifier<Map<String, Map<String, dynamic>>> imageDimensionsNotifier;

//   CustomImageEmbedBuilder(this.imageDimensionsNotifier);

//   @override
//   String get key => 'image';

//   @override
//   Widget build(BuildContext context, EmbedContext embedContext) {
//     final controller = embedContext.controller;
//     final readOnly = embedContext.readOnly;
//     final node = embedContext.node;
    
//     final imageUrl = node.value.data as String? ?? '';
    
//     // Watch for dimension changes
//     return ValueListenableBuilder<Map<String, Map<String, dynamic>>>(
//       valueListenable: imageDimensionsNotifier,
//       builder: (context, dimensions, _) {
//         double width = 300.0;
//         double height = 200.0;
//         String alignment = 'left';

//         // Get dimensions and alignment from notifier if available
//         if (dimensions.containsKey(imageUrl)) {
//           width = dimensions[imageUrl]!['width'] ?? 300.0;
//           height = dimensions[imageUrl]!['height'] ?? 200.0;
//           alignment = dimensions[imageUrl]!['alignment'] ?? 'left';
//         }

//         // Map string alignment to Alignment enum
//         Alignment alignmentEnum = Alignment.centerLeft;
//         if (alignment == 'center') {
//           alignmentEnum = Alignment.center;
//         } else if (alignment == 'right') {
//           alignmentEnum = Alignment.centerRight;
//         }

//         return GestureDetector(
//           onTap: readOnly ? null : () {
//             try {
//               final delta = controller.document.toDelta();
//               var currentOffset = 0;
              
//               for (final op in delta.toList()) {
//                 if (op.key == 'insert') {
//                   final data = op.data;
//                   if (data is String && data == imageUrl) {
//                     controller.updateSelection(
//                       TextSelection(
//                         baseOffset: currentOffset,
//                         extentOffset: currentOffset + 1,
//                       ),
//                       ChangeSource.local,
//                     );
//                     return;
//                   } else if (data is String) {
//                     currentOffset += data.length;
//                   } else if (data is Map && data['image'] == imageUrl) {
//                     controller.updateSelection(
//                       TextSelection(
//                         baseOffset: currentOffset,
//                         extentOffset: currentOffset + 1,
//                       ),
//                       ChangeSource.local,
//                     );
//                     return;
//                   } else {
//                     currentOffset += 1;
//                   }
//                 }
//               }
//             } catch (e) {
//               debugPrint('Error selecting image: $e');
//             }
//           },
//           child: Align(
//             alignment: alignmentEnum,
//             child: Container(
//               key: ValueKey('image_${imageUrl}_${width}_${height}_$alignment'),
//               margin: const EdgeInsets.symmetric(vertical: 8),
//               width: width,
//               height: height,
//               decoration: BoxDecoration(
//                 border: Border.all(color: Colors.grey.shade300, width: 2),
//                 borderRadius: BorderRadius.circular(4),
//               ),
//               child: ClipRRect(
//                 borderRadius: BorderRadius.circular(4),
//                 child: imageUrl.isEmpty
//                     ? Container(
//                         color: Colors.grey.shade300,
//                         child: const Center(
//                           child: Icon(Icons.image_not_supported),
//                         ),
//                       )
//                     : Image.network(
//                         imageUrl,
//                         key: ValueKey('img_${imageUrl}_${width}_${height}'),
//                         fit: BoxFit.cover,
//                         cacheHeight: height.toInt(),
//                         cacheWidth: width.toInt(),
//                         errorBuilder: (context, error, stackTrace) {
//                           return Container(
//                             color: Colors.grey.shade300,
//                             child: const Center(
//                               child: Icon(Icons.image_not_supported),
//                             ),
//                           );
//                         },
//                         loadingBuilder: (context, child, loadingProgress) {
//                           if (loadingProgress == null) return child;
//                           return Container(
//                             color: Colors.grey.shade200,
//                             child: const Center(
//                               child: CircularProgressIndicator(),
//                             ),
//                           );
//                         },
//                       ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// class PageList extends StatefulWidget {
//   final double scaleFactor;
//   final String projectId;

//   const PageList({
//     super.key, 
//     required this.scaleFactor,
//     required this.projectId 
//   });

//   @override
//   State<PageList> createState() => _PageListState();
// }

// class _PageListState extends State<PageList> {
//   List<GuidePageModel> _pages = [];
//   bool _isLoading = true;

//   String? _editingPageId;
//   final TextEditingController _textController = TextEditingController();
//   final FocusNode _focusNode = FocusNode();
//   int _selectedIndex = 0;

//   @override
//   void initState() {
//     super.initState();
//     _fetchPages();
//   }

//   @override
//   void dispose() {
//     _textController.dispose();
//     _focusNode.dispose();
//     super.dispose();
//   }

//   Future<void> _fetchPages() async {
//     await Future.delayed(const Duration(milliseconds: 800));

//     final List<GuidePageModel> dummyData = [
//       GuidePageModel(id: '1', title: "Sampul Halaman"),
//       GuidePageModel(id: '2', title: "1. Nama Pengantin"),
//       GuidePageModel(id: '3', title: "2. Data Pengantin"),
//       GuidePageModel(id: '4', title: "3. List Vendor"),
//       GuidePageModel(id: '5', title: "4. Daftar Petugas"),
//     ];

//     if (mounted) {
//       setState(() {
//         _pages = dummyData;
//         _isLoading = false;
//       });
//     }
//   }

//   Future<void> _syncChangesToDB() async {
//     debugPrint("Simulasi: Menyimpan perubahan urutan/nama ke Database...");
//   }

//   void _addNewPage() {
//     final newId = DateTime.now().millisecondsSinceEpoch.toString();
//     setState(() {
//       _pages.add(GuidePageModel(id: newId, title: ""));
//       _selectedIndex = _pages.length - 1;
//       _startEditing(_pages.last);
//     });
//     _syncChangesToDB(); 
//   }

//   void _startEditing(GuidePageModel page) {
//     setState(() {
//       _editingPageId = page.id;
//       _textController.text = page.title;
//     });
//     WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
//   }

//   void _saveTitle() {
//     if (_editingPageId != null) {
//       final index = _pages.indexWhere((p) => p.id == _editingPageId);
//       if (index != -1) {
//         setState(() {
//           _pages[index].title = _textController.text.trim().isEmpty
//               ? "Halaman Baru"
//               : _textController.text.trim();
//           _editingPageId = null;
//         });
//         _syncChangesToDB(); 
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final scale = widget.scaleFactor;

//     if (_isLoading) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     return Material( 
//       color: Colors.white, 
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: EdgeInsets.all(16 * scale),
//             decoration: BoxDecoration(
//               color: Colors.white,
//               border: Border(bottom: BorderSide(color: Colors.pink.shade100)),
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 Text(
//                   "Guidebook Pages",
//                   style: TextStyle(
//                     fontSize: 16 * scale,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 SizedBox(height: 12 * scale),
//                 ElevatedButton.icon(
//                   onPressed: _addNewPage,
//                   icon: Icon(Icons.add, size: 16 * scale, color: Colors.white,),
//                   label: Text("Tambah Halaman",
//                     style: TextStyle(fontSize: 14 * scale, color: Colors.white),
//                   ),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: const Color(0xffE673B2),
//                     padding: const EdgeInsets.symmetric(vertical: 16),
//                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           Expanded(
//             child: ReorderableListView.builder(
//               buildDefaultDragHandles: false,
//               padding: EdgeInsets.all(12 * scale),
//               itemCount: _pages.length,
//               onReorder: (oldIndex, newIndex) {
//                 setState(() {
//                   if (newIndex > oldIndex) newIndex -= 1;
//                   final item = _pages.removeAt(oldIndex);
//                   _pages.insert(newIndex, item);
                  
//                   if (_selectedIndex == oldIndex) {
//                     _selectedIndex = newIndex;
//                   } else if (oldIndex < _selectedIndex && newIndex >= _selectedIndex) {
//                     _selectedIndex--;
//                   } else if (oldIndex > _selectedIndex && newIndex <= _selectedIndex) {
//                     _selectedIndex++;
//                   }
//                 });
//                 _syncChangesToDB();
//               },
//               itemBuilder: (context, index) {
//                 final page = _pages[index];
//                 final isEditing = _editingPageId == page.id;
//                 final isSelected = _selectedIndex == index;

//                 return Container(
//                   key: ValueKey(page.id), 
//                   margin: const EdgeInsets.only(bottom: 8),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(8),
//                     border: isSelected 
//                         ? Border.all(color: const Color(0xffE673B2), width: 2)
//                         : null,
//                     boxShadow: [
//                       if(isSelected) 
//                         const BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
//                     ]
//                   ),
//                   child: ListTile(
//                     contentPadding: EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 2),
//                     leading: ReorderableDragStartListener(
//                       index: index,
//                       child: const Icon(Icons.drag_indicator, color: Colors.grey),
//                     ),
                    
//                     title: isEditing
//                         ? TextField(
//                             controller: _textController,
//                             focusNode: _focusNode,
//                             decoration: const InputDecoration(
//                               border: InputBorder.none,
//                               hintText: "Nama halaman...",
//                               isDense: true,
//                               contentPadding: EdgeInsets.zero,
//                             ),
//                             onSubmitted: (_) => _saveTitle(),
//                             onTapOutside: (_) => _saveTitle(),
//                           )
//                         : InkWell(
//                             onTap: () => setState(() => _selectedIndex = index),
//                             onDoubleTap: () => _startEditing(page),
//                             child: Text(
//                               page.title,
//                               style: TextStyle(
//                                 fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
//                               ),
//                             ),
//                           ),
                    
//                     trailing: isEditing
//                         ? IconButton(
//                             icon: const Icon(Icons.check, color: Color(0xffE673B2)),
//                             onPressed: _saveTitle,
//                           )
//                         : IconButton(
//                             icon: Icon(Icons.close, color: Colors.red, size: 18),
//                             onPressed: () {
//                               if (_pages.length > 1) {
//                                 setState(() {
//                                   _pages.removeAt(index);
//                                   if (_selectedIndex >= _pages.length) _selectedIndex = 0;
//                                 });
//                                 _syncChangesToDB();
//                               }
//                             },
//                           ),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }