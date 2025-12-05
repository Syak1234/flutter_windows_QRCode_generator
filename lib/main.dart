import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:image/image.dart' as img;
import 'package:file_picker/file_picker.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Code Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const QRGeneratorScreen(),
    );
  }
}

class QRGeneratorScreen extends StatefulWidget {
  const QRGeneratorScreen({super.key});

  @override
  State<QRGeneratorScreen> createState() => _QRGeneratorScreenState();
}

class _QRGeneratorScreenState extends State<QRGeneratorScreen> {
  final TextEditingController _controller = TextEditingController();
  String _qrData = '';
  Color _selectedColor = Colors.indigo;
  String _selectedType = 'Text';
  final GlobalKey _qrKey = GlobalKey();

  final List<Color> _colorOptions = [
    Colors.black,
    const Color(0xFF0D47A1), // Indigo Blue
    const Color(0xFF1976D2), // Medium Blue
    const Color(0xFF42A5F5), // Light Blue
    const Color(0xFF26A69A), // Teal
    const Color(0xFF66BB6A), // Light Green
    const Color(0xFFFFA726), // Orange
    const Color(0xFFFF7043), // Deep Orange
    const Color(0xFFAB47BC), // Purple
    const Color(0xFFE91E63), // Pink
    const Color(0xFF8D6E63), // Brownish
  ];

  void _updateQRData(String? value) {
    if (value == null || value.trim().isEmpty) {
      setState(() => _qrData = '');
      return;
    }

    if (_selectedType == 'Link') {
      final uri = Uri.tryParse(value);
      if (uri != null &&
          uri.hasAbsolutePath &&
          (uri.scheme == 'http' || uri.scheme == 'https')) {
        setState(() => _qrData = value.trim());
      } else {
        setState(() => _qrData = '');
      }
    } else {
      setState(() => _qrData = value.trim());
    }
  }

  void _openColorPicker(BuildContext context) {
    Color tempColor = _selectedColor;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Pick a color'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _selectedColor,
            onColorChanged: (color) => tempColor = color,
            enableAlpha: false,
            displayThumbColor: true,
            labelTypes: const [
              ColorLabelType.rgb,
              ColorLabelType.hsv,
              ColorLabelType.hex,
              ColorLabelType.hsl
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo,
            ),
            onPressed: () {
              setState(() => _selectedColor = tempColor);
              Navigator.of(context).pop();
            },
            child: const Text(
              'Select',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton(String type) {
    final bool isSelected = _selectedType == type;
    return ChoiceChip(
      label: Text(type),
      selected: isSelected,
      selectedColor: Colors.indigo.shade100,
      onSelected: (_) {
        setState(() {
          _selectedType = type;
          _updateQRData(_controller.text);
        });
      },
      labelStyle: TextStyle(
        color: isSelected ? Colors.indigo : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
  }

  Future<Uint8List?> _capturePng() async {
    try {
      RenderRepaintBoundary? boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error capturing QR code: $e');
      return null;
    }
  }

  Future<void> _saveQrAsImage(String format) async {
    if (_qrData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter valid data to generate QR code.')),
      );
      return;
    }

    Uint8List? pngBytes = await _capturePng();
    if (pngBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to capture QR code')),
      );
      return;
    }

    Uint8List bytesToSave = pngBytes;

    if (format == 'jpg') {
      img.Image? baseSizeImage = img.decodeImage(pngBytes);
      if (baseSizeImage == null) return;
      bytesToSave =
          Uint8List.fromList(img.encodeJpg(baseSizeImage, quality: 90));
    }

    String? filePath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save QR Code',
      fileName: 'qr_code.${format.toLowerCase()}',
      allowedExtensions: [format.toLowerCase()],
    );
    if (filePath == null) return;

    final file = File(filePath);
    await file.writeAsBytes(bytesToSave);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('QR code saved to: $filePath')),
    );
  }

  Future<void> _saveQrAsPdf() async {
    if (_qrData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter valid data to generate QR code.')),
      );
      return;
    }

    Uint8List? pngBytes = await _capturePng();
    if (pngBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to capture QR code')),
      );
      return;
    }

    final pdf = pw.Document();

    // Load font from assets
    // final fontData = await rootBundle.load('assets/font/Roboto-Regular.ttf');
    // final ttfFont = pw.Font.ttf(fontData);

    final image = pw.MemoryImage(pngBytes);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return pw.Center(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Image(image, width: 200, height: 200),
                pw.SizedBox(height: 16),
                pw.Text(
                  _qrData,
                  style: pw.TextStyle(fontSize: 18),
                  textAlign: pw.TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );

    String? filePath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save QR Code PDF',
      fileName: 'qr_code.pdf',
      allowedExtensions: ['pdf'],
    );
    if (filePath == null) return;

    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('QR code PDF saved to: $filePath')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0057FF),
        title: const Text(
          'QR Code Generator',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        bool isWideScreen = constraints.maxWidth > 900;

        return Padding(
          padding: const EdgeInsets.all(24),
          child: isWideScreen
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildInputSection()),
                    const SizedBox(width: 32),
                    SizedBox(width: 280, child: _buildPreviewSection()),
                  ],
                )
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildInputSection(),
                      const SizedBox(height: 32),
                      _buildPreviewSection(),
                    ],
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildInputSection() {
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: SingleChildScrollView(
          // 👈 Wrap with scroll view
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter text or link',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                children: [
                  _buildTypeButton('Text'),
                  _buildTypeButton('Link'),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  hintText: _selectedType == 'Link'
                      ? 'Enter a valid URL (e.g., https://example.com)'
                      : 'Enter your text here...',
                  prefixIcon: Icon(
                    _selectedType == 'Link' ? Icons.link : Icons.text_fields,
                    color: Colors.indigo,
                  ),
                ),
                onChanged: (value) => _updateQRData(value),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF), // New Blue
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    icon: const Icon(Icons.download),
                    label: const Text('Download PNG'),
                    onPressed:
                        _qrData.isEmpty ? null : () => _saveQrAsImage('png'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Download JPG'),
                    onPressed:
                        _qrData.isEmpty ? null : () => _saveQrAsImage('jpg'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Download PDF'),
                    onPressed: _qrData.isEmpty ? null : _saveQrAsPdf,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  File? _centerImageFile;
  bool _showCenterImage = true;
  Future<void> _pickCenterImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _centerImageFile = File(picked.path));
    }
  }

  Widget _buildPreviewSection() {
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Live Preview',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 24),
              SwitchListTile(
                title: const Text("Show Center Logo"),
                value: _showCenterImage,
                onChanged: (val) => setState(() => _showCenterImage = val),
              ),
              ElevatedButton.icon(
                onPressed: _pickCenterImage,
                icon: const Icon(Icons.upload),
                label: const Text("Upload Center Image"),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 256,
                  height: 256,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: _qrData.isNotEmpty
                      ? RepaintBoundary(
                          key: _qrKey,
                          child: PrettyQrView.data(
                            data: _qrData,
                            decoration: PrettyQrDecoration(
                              shape: PrettyQrSmoothSymbol(
                                color: _selectedColor,
                                roundFactor: 0.3,
                              ),
                              image: _showCenterImage
                                  ? (_centerImageFile != null
                                      ? PrettyQrDecorationImage(
                                          image: FileImage(_centerImageFile!))
                                      : null)
                                  : null,
                              quietZone: PrettyQrQuietZone.zero,
                            ),
                            errorCorrectLevel: QrErrorCorrectLevel.M,
                          ),
                        )
                      : const Center(
                          child: Text(
                            'No data',
                            style: TextStyle(color: Colors.grey, fontSize: 16),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Select Color',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ..._colorOptions.map((color) {
                    final bool isSelected = _selectedColor == color;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.indigo, width: 3)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                  GestureDetector(
                    onTap: () => _openColorPicker(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey),
                      ),
                      child: const Icon(
                        Icons.color_lens,
                        size: 20,
                        color: Colors.black,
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
}
