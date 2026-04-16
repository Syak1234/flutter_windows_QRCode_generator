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
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:permission_handler/permission_handler.dart';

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

  File? _centerImageFile;
  bool _showCenterImage = true;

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

  // Contact form controllers and state
  final Map<String, TextEditingController> _contactControllers = {
    'fn': TextEditingController(),
    'lastName': TextEditingController(),
    'firstName': TextEditingController(),
    'org': TextEditingController(),
    'title': TextEditingController(),
    'url': TextEditingController(),
    'street': TextEditingController(),
    'city': TextEditingController(),
    'state': TextEditingController(),
    'zip': TextEditingController(),
    'country': TextEditingController(),
  };

  List<TextEditingController> _emailControllers = [];
  List<TextEditingController> _phoneTypeControllers = [];
  List<TextEditingController> _phoneNumberControllers = [];

  int _emailCount = 0;
  int _phoneCount = 0;

  @override
  void initState() {
    super.initState();
    // Initialize contact form on start
  }

  @override
  void dispose() {
    _controller.dispose();
    for (var controller in _contactControllers.values) {
      controller.dispose();
    }
    for (var controller in _emailControllers) controller.dispose();
    for (var controller in _phoneTypeControllers) controller.dispose();
    for (var controller in _phoneNumberControllers) controller.dispose();
    super.dispose();
  }

  Future<void> _pickCenterImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _centerImageFile = File(result.files.single.path!);
      });
    }
  }

  void _resetContactForm() {
    for (var controller in _contactControllers.values) {
      controller.clear();
    }
    for (var controller in _emailControllers) controller.dispose();
    for (var controller in _phoneTypeControllers) controller.dispose();
    for (var controller in _phoneNumberControllers) controller.dispose();
    _emailControllers.clear();
    _phoneTypeControllers.clear();
    _phoneNumberControllers.clear();
    _emailCount = 0;
    _phoneCount = 0;
    _initContactForm();
    setState(() => _qrData = '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('QR Generator',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.indigo,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInputSection(),
            const SizedBox(height: 20),
            _buildPreviewSection(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _initContactForm() {
    _contactControllers['fn']!.text = 'Avijit Das';
    _contactControllers['lastName']!.text = 'Das';
    _contactControllers['firstName']!.text = 'Avijit';
    _contactControllers['org']!.text = 'Hightension';
    _contactControllers['title']!.text = 'AGM Marketing';
    _contactControllers['street']!.text = 'Howrah West Bengal 711411';
    _contactControllers['city']!.text = 'West Bengal';
    _contactControllers['zip']!.text = '711411';
    _contactControllers['country']!.text = 'India';
    _contactControllers['url']!.text = 'https://www.hightension.in';

    _addPhone();
    _phoneTypeControllers[0].text = 'CELL';
    _phoneNumberControllers[0].text = '+918100598095';

    _addPhone();
    _phoneTypeControllers[1].text = 'WORK';
    _phoneNumberControllers[1].text = '+918100598095';

    _addEmail();
    _emailControllers[0].text = 'heepl@hightension.in';

    _addEmail();
    _emailControllers[1].text = 'intl@hightension.in';

    _qrData = _buildVCard();
  }

  void _addEmail() {
    _emailControllers.add(TextEditingController());
    _emailCount++;
    setState(() {});
  }

  void _addPhone() {
    _phoneTypeControllers.add(TextEditingController(text: 'CELL'));
    _phoneNumberControllers.add(TextEditingController());
    _phoneCount++;
    setState(() {});
  }

  void _removeEmail(int index) {
    _emailControllers[index].dispose();
    _emailControllers.removeAt(index);
    _emailCount--;
    setState(() {});
  }

  void _removePhone(int index) {
    _phoneTypeControllers[index].dispose();
    _phoneNumberControllers[index].dispose();
    _phoneTypeControllers.removeAt(index);
    _phoneNumberControllers.removeAt(index);
    _phoneCount--;
    setState(() {});
  }

  String _buildVCard() {
    final sb = StringBuffer();
    sb.writeln('BEGIN:VCARD');
    sb.writeln('VERSION:3.0');

    final fn = _contactControllers['fn']!.text.trim();
    if (fn.isNotEmpty) sb.writeln('FN:$fn');

    final last = _contactControllers['lastName']!.text.trim();
    final first = _contactControllers['firstName']!.text.trim();
    final n = '$last;$first;;;';
    if (n != ';;;;') sb.writeln('N:$n');

    final org = _contactControllers['org']!.text.trim();
    if (org.isNotEmpty) sb.writeln('ORG:$org');

    final title = _contactControllers['title']!.text.trim();
    if (title.isNotEmpty) sb.writeln('TITLE:$title');

    for (int i = 0; i < _phoneCount; i++) {
      final type = _phoneTypeControllers[i].text.trim().toUpperCase();
      final num = _phoneNumberControllers[i].text.trim();
      if (num.isNotEmpty) sb.writeln('TEL;TYPE=$type:$num');
    }

    for (int i = 0; i < _emailCount; i++) {
      final email = _emailControllers[i].text.trim();
      if (email.isNotEmpty) sb.writeln('EMAIL:$email');
    }

    final street = _contactControllers['street']!.text.trim();
    final city = _contactControllers['city']!.text.trim();
    final state = _contactControllers['state']!.text.trim();
    final zip = _contactControllers['zip']!.text.trim();
    final country = _contactControllers['country']!.text.trim();
    final adr = ';;$street;$city;$state;$zip;$country';
    if (adr != ';;;;;;') sb.writeln('ADR:$adr');

    final url = _contactControllers['url']!.text.trim();
    if (url.isNotEmpty) sb.writeln('URL:$url');

    sb.writeln('END:VCARD');
    return sb.toString();
  }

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
          if (type == 'Contact') {
            _resetContactForm();
          } else {
            _controller.clear();
            _qrData = '';
          }
        });
      },
      labelStyle: TextStyle(
        color: isSelected ? Colors.indigo : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
  }

  Widget _buildContactForm() {
    void _updateContactQR() {
      setState(() {
        _qrData = _buildVCard();
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Contact Details',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _contactControllers['fn'],
          decoration: const InputDecoration(
            labelText: 'Full Name',
            prefixIcon: Icon(Icons.person),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _updateContactQR(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _contactControllers['firstName'],
                decoration: const InputDecoration(
                  labelText: 'First Name',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _contactControllers['lastName'],
                decoration: const InputDecoration(
                  labelText: 'Last Name',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _contactControllers['org'],
                decoration: const InputDecoration(
                  labelText: 'Organization',
                  prefixIcon: Icon(Icons.business),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _contactControllers['title'],
                decoration: const InputDecoration(
                  labelText: 'Title',
                  prefixIcon: Icon(Icons.badge),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Phones',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        ...List.generate(
            _phoneCount,
            (index) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _phoneTypeControllers[index].text.isEmpty
                                  ? 'CELL'
                                  : _phoneTypeControllers[index]
                                      .text
                                      .toUpperCase(),
                              decoration: const InputDecoration(
                                labelText: 'Type',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: 'CELL', child: Text('CELL')),
                                DropdownMenuItem(
                                    value: 'WORK', child: Text('WORK')),
                              ],
                              onChanged: (String? newValue) {
                                if (newValue != null) {
                                  _phoneTypeControllers[index].text = newValue;
                                  _updateContactQR();
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _phoneNumberControllers[index],
                              decoration: const InputDecoration(
                                labelText: 'Number',
                                prefixIcon: Icon(Icons.phone),
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.phone,
                              onChanged: (_) => _updateContactQR(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _removePhone(index),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
        TextButton.icon(
          onPressed: _addPhone,
          icon: const Icon(Icons.add),
          label: const Text('Add Phone'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Emails',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        ...List.generate(
            _emailCount,
            (index) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _emailControllers[index],
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email),
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.emailAddress,
                              onChanged: (_) => _updateContactQR(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _removeEmail(index),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
        TextButton.icon(
          onPressed: _addEmail,
          icon: const Icon(Icons.add),
          label: const Text('Add Email'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Address',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _contactControllers['street'],
          decoration: const InputDecoration(
            labelText: 'Street',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _updateContactQR(),
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TextFormField(
                controller: _contactControllers['city'],
                decoration: const InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
            Expanded(
              child: TextFormField(
                controller: _contactControllers['state'],
                decoration: const InputDecoration(
                  labelText: 'State',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TextFormField(
                controller: _contactControllers['zip'],
                decoration: const InputDecoration(
                  labelText: 'ZIP',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                onChanged: (_) => _updateContactQR(),
              ),
            ),
            Expanded(
              child: TextFormField(
                controller: _contactControllers['country'],
                decoration: const InputDecoration(
                  labelText: 'Country',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _updateContactQR(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _contactControllers['url'],
          decoration: const InputDecoration(
            labelText: 'Website',
            prefixIcon: Icon(Icons.language),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => _updateContactQR(),
        ),
      ],
    );
  }

  Widget _buildInputSection() {
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedType == 'Contact'
                  ? 'Contact Details'
                  : 'Enter text or link',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              children: [
                _buildTypeButton('Text'),
                _buildTypeButton('Link'),
                _buildTypeButton('Contact'),
              ],
            ),
            const SizedBox(height: 20),
            if (_selectedType != 'Contact')
              TextField(
                controller: _controller,
                maxLines: null,
                decoration: InputDecoration(
                  hintText: _selectedType == 'Link'
                      ? 'Enter a valid URL (e.g., https://example.com)'
                      : 'Enter your text here...',
                  prefixIcon: Icon(
                    _selectedType == 'Link' ? Icons.link : Icons.text_fields,
                    color: Colors.indigo,
                  ),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: _updateQRData,
              )
            else
              _buildContactForm(),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.download),
                    label: const Text('PNG'),
                    onPressed:
                        _qrData.isEmpty ? null : () => _saveQrAsImage('png'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('JPG'),
                    onPressed:
                        _qrData.isEmpty ? null : () => _saveQrAsImage('jpg'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0057FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('PDF'),
                    onPressed: _qrData.isEmpty ? null : _saveQrAsPdf,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection() {
    return Card(
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Preview',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Center Logo',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.normal)),
                Switch(
                  value: _showCenterImage,
                  onChanged: (val) => setState(() => _showCenterImage = val),
                  activeColor: Colors.indigo,
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: _pickCenterImage,
              icon: const Icon(Icons.image),
              label: const Text('Upload Logo'),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _qrData.isNotEmpty
                      ? RepaintBoundary(
                          key: _qrKey,
                          child: PrettyQrView.data(
                            data: _qrData,
                            decoration: PrettyQrDecoration(
                              shape: PrettyQrSmoothSymbol(
                                  color: _selectedColor, roundFactor: 0.3),
                              image:
                                  _showCenterImage && _centerImageFile != null
                                      ? PrettyQrDecorationImage(
                                          image: FileImage(_centerImageFile!))
                                      : null,
                            ),
                          ),
                        )
                      : const Icon(Icons.qr_code, size: 80, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Colors',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ..._colorOptions.map((color) => GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: _selectedColor == color
                              ? Border.all(color: Colors.white, width: 4)
                              : null,
                        ),
                      ),
                    )),
                GestureDetector(
                  onTap: () => _openColorPicker(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey),
                    ),
                    child: const Icon(Icons.tune, size: 20, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveQrAsImage(String format) async {
    if (_qrData.isEmpty) return;

    try {
      final renderObject =
          _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await renderObject.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      Uint8List imageBytes;
      String fileName;
      int quality = 95;

      if (format == 'jpg') {
        final imageDecoded = img.decodePng(pngBytes);
        imageBytes = img.encodeJpg(imageDecoded!, quality: quality);
        fileName = 'QR_Code_${DateTime.now().millisecondsSinceEpoch}.jpg';
      } else {
        imageBytes = pngBytes;
        fileName = 'QR_Code_${DateTime.now().millisecondsSinceEpoch}.png';
      }

      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Save QR Code',
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: [format],
        );

        if (outputFile != null) {
          await File(outputFile).writeAsBytes(imageBytes);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Saved to $outputFile'),
                backgroundColor: Colors.green),
          );
        }
      } else {
        // Mobile platform logic
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Storage permission required')),
          );
          return;
        }

        final result = await ImageGallerySaver.saveImage(imageBytes);
        if (result['isSuccess']) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$format saved to gallery'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to save image')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _saveQrAsPdf() async {
    if (_qrData.isEmpty) return;

    try {
      final renderObject =
          _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await renderObject.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) => pw.Center(
            child: pw.Container(
              padding: const pw.EdgeInsets.all(50),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 2),
              ),
              child:
                  pw.Image(pw.MemoryImage(pngBytes), width: 250, height: 250),
            ),
          ),
        ),
      );

      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Save PDF',
          fileName: 'QR_Code_${DateTime.now().millisecondsSinceEpoch}.pdf',
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );

        if (outputFile != null) {
          await File(outputFile).writeAsBytes(await pdf.save());
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('PDF saved to $outputFile'),
                backgroundColor: Colors.green),
          );
        }
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File(
            '${directory.path}/QR_Code_${DateTime.now().millisecondsSinceEpoch}.pdf');
        await file.writeAsBytes(await pdf.save());

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF saved to ${directory.path}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}
