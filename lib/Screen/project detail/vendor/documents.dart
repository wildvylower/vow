import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class DocumentsPage extends StatefulWidget {
  final String projectId;
  const DocumentsPage({super.key, required this.projectId});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  // Simulasikan data dokumen, ganti dengan data Supabase Anda
  final List<String> dummyDocuments = List.generate(5, (index) => 'Document $index');

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return SizedBox(
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Cek apakah ada dokumen
          final hasDocuments = dummyDocuments.isNotEmpty;
          
          // JIKA TIDAK ADA DOKUMEN
          if (!hasDocuments) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    "No documents uploaded yet for Project ID:\n${widget.projectId}",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(color: Colors.grey),
                  ),
                ),
              ],
            );
          }
          
          // JIKA ADA DOKUMEN
          return SingleChildScrollView(
            padding: const EdgeInsets.all(15),
            child: ResponsiveGridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              
              gridDelegate: ResponsiveGridDelegate(
                minCrossAxisExtent: isMobile ? 250 : 360, 
                maxCrossAxisExtent: 400,
                mainAxisSpacing: 15,
                crossAxisSpacing: 15,
                childAspectRatio: isMobile ? 1.7 : 1.8,
              ),
              itemCount: dummyDocuments.length,
              itemBuilder: (context, index) {
                return const GridItem();
              },
            ),
          );
        },
      ),
    );
  }
}

class GridItem extends StatefulWidget {
  const GridItem({super.key});

  @override
  State<GridItem> createState() => _GridState();
}

class _GridState extends State<GridItem> {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final containerWidth = constraints.maxWidth;
        final scaleFactor = (containerWidth / 400).clamp(0.7, 1.0); 
        
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: const Color(0x10000000),
                spreadRadius: 0.3,
                blurRadius: 5,
                offset: const Offset(1, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(16 * scaleFactor),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.max,
            children: [
              // BARIS ATAS (Nama Dokumen, Kategori, Menu)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Document Name Example',
                      style: TextStyle(
                        fontSize: 16 * scaleFactor,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),

                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 10 * scaleFactor),
                    padding: EdgeInsets.symmetric(
                      horizontal: 8 * scaleFactor,
                      vertical: 4 * scaleFactor,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffE673B2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Category',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14 * scaleFactor,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  
                  // Tombol More (Ellipsis)
                  GestureDetector(
                    onTap: () {
                      // TODO: Show menu options
                    },
                    child: FaIcon(
                      FontAwesomeIcons.ellipsis, 
                      size: 14 * scaleFactor,
                      color: Colors.black54,
                    ),
                  )
                ],
              ),

              SizedBox(height: 15 * scaleFactor),
              
              // BARIS INFO KONTAK
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contact Person : name',
                    style: TextStyle(
                      fontSize: 14 * scaleFactor,
                      color: const Color(0xFF666666),
                    ),
                  ),
                  SizedBox(height: 5 * scaleFactor),
                  Text(
                    'Telephone/WhatsApp : 08123456789',
                    style: TextStyle(
                      fontSize: 14 * scaleFactor,
                      color: const Color(0xFF666666),
                    ),
                  ),
                  SizedBox(height: 5 * scaleFactor),
                  Text(
                    'Email : emailemail',
                    style: TextStyle(
                      fontSize: 14 * scaleFactor,
                      color: const Color(0xFF666666),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 15 * scaleFactor),

              // BARIS AKSI (WhatsApp, Email)
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      // TODO: Open WhatsApp
                    },
                    child: FaIcon(
                      FontAwesomeIcons.whatsapp, 
                      size: 16 * scaleFactor, 
                      color: const Color(0xFF25D366),
                    ),
                  ),
                  SizedBox(width: 15 * scaleFactor),
                  GestureDetector(
                    onTap: () {
                      // TODO: Open Email
                    },
                    child: FaIcon(
                      FontAwesomeIcons.envelope, 
                      size: 16 * scaleFactor, 
                      color: Colors.blue,
                    ),
                  )
                ],
              )
            ],
          ),
        );
      },
    );
  }
}