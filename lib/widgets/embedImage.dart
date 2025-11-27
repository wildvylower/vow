
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

// Custom image embed builder
class CustomImageEmbedBuilder extends EmbedBuilder {
  final ValueNotifier<Map<String, Map<String, dynamic>>> imageDimensionsNotifier;

  CustomImageEmbedBuilder(this.imageDimensionsNotifier);

  @override
  String get key => 'image';

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final controller = embedContext.controller;
    final readOnly = embedContext.readOnly;
    final node = embedContext.node;
    
    final imageUrl = node.value.data as String? ?? '';
    
    return ValueListenableBuilder<Map<String, Map<String, dynamic>>>(
      valueListenable: imageDimensionsNotifier,
      builder: (context, dimensions, _) {
        double width = 300.0;
        double height = 200.0;
        String alignment = 'left';

        if (dimensions.containsKey(imageUrl)) {
          width = dimensions[imageUrl]!['width'] ?? 300.0;
          height = dimensions[imageUrl]!['height'] ?? 200.0;
          alignment = dimensions[imageUrl]!['alignment'] ?? 'left';
        }

        Alignment alignmentEnum = Alignment.centerLeft;
        if (alignment == 'center') {
          alignmentEnum = Alignment.center;
        } else if (alignment == 'right') {
          alignmentEnum = Alignment.centerRight;
        }

        return GestureDetector(
          onTap: readOnly ? null : () {
            try {
              final delta = controller.document.toDelta();
              var currentOffset = 0;
              
              for (final op in delta.toList()) {
                if (op.key == 'insert') {
                  final data = op.data;
                  if (data is String && data == imageUrl) {
                    controller.updateSelection(
                      TextSelection(baseOffset: currentOffset, extentOffset: currentOffset + 1,), 
                      ChangeSource.local,
                    );
                    return;
                  } else if (data is String) {
                    currentOffset += data.length;
                  } else if (data is Map && data['image'] == imageUrl) {
                    controller.updateSelection(
                      TextSelection(baseOffset: currentOffset, extentOffset: currentOffset + 1,), 
                      ChangeSource.local,
                    );
                    return;
                  } else {
                    currentOffset += 1;
                  }
                }
              }
            } catch (e) {
              debugPrint('Error selecting image: $e');
            }
          },
          child: Align(
            alignment: alignmentEnum,
            child: Container(
              key: ValueKey('image_${imageUrl}_${width}_${height}_$alignment'),
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: width,
              height: height,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300, width: 2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: imageUrl.isEmpty
                    ? Container(
                        color: Colors.grey.shade300,
                        child: const Center(child: Icon(Icons.image_not_supported)),
                      )
                    : Image.network(
                        imageUrl,
                        key: ValueKey('img_${imageUrl}_${width}_${height}'),
                        fit: BoxFit.cover,
                        cacheHeight: height.toInt(),
                        cacheWidth: width.toInt(),
                        errorBuilder: (context, error, stackTrace) {
                          return Container(color: Colors.grey.shade300, child: const Center(child: Icon(Icons.image_not_supported)));
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(color: Colors.grey.shade200, child: const Center(child: CircularProgressIndicator()));
                        },
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}