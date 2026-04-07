
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:pdf/pdf.dart';

void main() {
  runApp(const ImageToPdfApp());
}

class ImageToPdfApp extends StatelessWidget {
  const ImageToPdfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blueAccent),
      home: const ConversionScreen(),
    );
  }
}

class ConversionScreen extends StatefulWidget {
  const ConversionScreen({super.key});

  @override
  State<ConversionScreen> createState() => _ConversionScreenState();
}

class _ConversionScreenState extends State<ConversionScreen> {
  List<PlatformFile> _selectedImages = [];
  bool _isExporting = false;
  double _exportProgress = 0.0;

  // Function to pick multiple images
  Future<void> _pickImages() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      allowMultiple: true,
      type: FileType.image,
      withData: true, // Ensure bytes are loaded across all platforms including Web
    );

    if (result != null) {
      setState(() {
        // Add new images to the list
        _selectedImages.addAll(result.files);
      });
    }
  }

  // Function to generate and save PDF
  Future<void> _generatePdf() async {
    if (_selectedImages.isEmpty) return;

    setState(() {
      _isExporting = true;
      _exportProgress = 0.0;
    });

    final pdf = pw.Document();
    final int total = _selectedImages.length;

    for (int i = 0; i < total; i++) {
      // Yield execution to allow the UI to re-render the progress
      await Future.delayed(Duration.zero);
      
      final imageFile = _selectedImages[i];
      final image = pw.MemoryImage(imageFile.bytes!);
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain));
          },
        ),
      );
      
      setState(() {
        _exportProgress = (i + 1) / total;
      });
    }

    try {
      String? path;
      if (kIsWeb) {
        // Web only allows direct standard saving (downloading)
        path = await FileSaver.instance.saveFile(
          name: 'converted_images_${DateTime.now().millisecondsSinceEpoch}',
          bytes: await pdf.save(),
          // Note: fileExtension/ext differs across method signatures, assuming fileExtension based on previous lint
          fileExtension: 'pdf',
          mimeType: MimeType.pdf,
        );
      } else {
        // Native platforms support a save-as dialog
        path = await FileSaver.instance.saveAs(
          name: 'converted_images_${DateTime.now().millisecondsSinceEpoch}',
          bytes: await pdf.save(),
          fileExtension: 'pdf',
          mimeType: MimeType.pdf,
        );
      }

      setState(() => _isExporting = false);

      if (path != null && path.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("PDF Saved to: $path"),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isExporting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to save PDF: $e"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Image to PDF Converter"),
        centerTitle: true,
        actions: [
          if (_selectedImages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: () => setState(() => _selectedImages = []),
            ),
        ],
      ),
      body: _selectedImages.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image_search, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text(
                    "No images selected",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text("Select Images"),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemCount: _selectedImages.length,
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                _selectedImages[index].bytes!,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.red),
                              onPressed: () {
                                setState(() => _selectedImages.removeAt(index));
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (_isExporting)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: LinearProgressIndicator(
                      value: _exportProgress,
                      minHeight: 6,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _isExporting ? null : _generatePdf,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _isExporting
                            ? "Converting... ${(_exportProgress * 100).toStringAsFixed(0)}%"
                            : "Convert ${_selectedImages.length} Images to PDF",
                      ),
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: _selectedImages.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: _pickImages,
              child: const Icon(Icons.add),
            ),
    );
  }
}
