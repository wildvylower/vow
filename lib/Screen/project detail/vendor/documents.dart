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
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start, // Rata kiri untuk konten
            children: [
              const SizedBox(height: 20),

              // Bagian Header/Pesan (jika tidak ada dokumen)
              if (!hasDocuments)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Text(
                    "No documents uploaded yet for Project ID:\n${widget.projectId}",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.montserrat(color: Colors.grey),
                  ),
                ),
              
              if (!hasDocuments)
                const SizedBox(height: 20),

              // Bagian GridView (jika ada dokumen)
              if (hasDocuments)
                Expanded( // PENTING: Gunakan Expanded untuk mengisi sisa ruang
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 15), // Padding horizontal untuk grid
                    child: ResponsiveGridView.builder(
                      // PENTING: Gunakan shrinkWrap & NeverScrollableScrollPhysics saat di dalam SingleChildScrollView
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      
                      gridDelegate: ResponsiveGridDelegate(
                        // Atur min/maxCrossAxisExtent agar lebih responsif
                        minCrossAxisExtent: isMobile ? 250 : 360, 
                        maxCrossAxisExtent: 400, // Menjaga lebar maksimum item grid
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        childAspectRatio: isMobile ? 1.7 : 1.8,
                      ),
                      itemCount: dummyDocuments.length, // Ganti dengan total data Anda
                      itemBuilder: (context, index) {
                        return const GridItem(); // Widget item grid Anda
                      },
                    ),
                  ),
                ),
            ],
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
        // Hitung scale factor berdasarkan lebar container
        final containerWidth = constraints.maxWidth;
        // Gunakan nilai 400 sebagai referensi lebar desktop (sesuai maxCrossAxisExtent)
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
          padding: EdgeInsets.all(16 * scaleFactor), // Padding yang lebih konsisten
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // Jaga jarak antara baris atas dan bawah
            mainAxisSize: MainAxisSize.max, // Mengisi tinggi maksimum item grid
            children: [
              // BARIS ATAS (Nama Dokumen, Kategori, Menu)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Document Name Example', // Ganti dengan data nyata
                      style: TextStyle(
                        fontSize: 16 * scaleFactor,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                      ),
                      maxLines: 2, // Batasi jumlah baris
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
                    onTap: (){},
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
                  Text('Contact Person : name',
                    style: TextStyle(
                      fontSize: 14 * scaleFactor,
                      color: const Color(0xFF666666),
                    ),
                  ),
                  SizedBox(height: 5 * scaleFactor),
                  Text('Telephome/Whats-app : 08123456789',
                    style: TextStyle(
                      fontSize: 14 * scaleFactor,
                      color: const Color(0xFF666666),
                    ),
                  ),
                  SizedBox(height: 5 * scaleFactor),
                  Text('Email : emailemail',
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
                    onTap: (){},
                    child: FaIcon(
                      FontAwesomeIcons.whatsapp, 
                      size: 16 * scaleFactor, 
                      color: const Color(0xFF25D366),
                    ),
                  ),
                  SizedBox(width: 15 * scaleFactor),
                  GestureDetector(
                    onTap: (){},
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