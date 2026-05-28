import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';
import '../theme.dart';

class EditBusinessProfileScreen extends StatefulWidget {
  final String businessId;
  const EditBusinessProfileScreen({super.key, required this.businessId});
  @override State<EditBusinessProfileScreen> createState() => _EditBusinessProfileScreenState();
}

class _EditBusinessProfileScreenState extends State<EditBusinessProfileScreen> {
  final _descCtrl = TextEditingController();
  File? _logoFile;
  final List<File> _imageFiles = [];
  String? _existingLogoUrl;
  List<String> _existingImageUrls = [];
  bool _saving = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final snap = await FirebaseDatabase.instance.ref('Businesses/${widget.businessId}').get();
    if (!snap.exists || !mounted) return;
    final map = snap.value as Map<dynamic, dynamic>;
    _descCtrl.text     = map['description'] as String? ?? '';
    _existingLogoUrl   = map['logoUrl'] as String?;
    final imgs = map['images'];
    if (imgs is Map) _existingImageUrls = imgs.values.whereType<String>().toList();
    setState(() {});
  }

  Future<void> _pickLogo() async {
    final p = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (p != null) setState(() => _logoFile = File(p.path));
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage();
    if (picked.isNotEmpty) setState(() {
      _imageFiles.clear();
      _imageFiles.addAll(picked.map((x) => File(x.path)));
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final db      = FirebaseDatabase.instance.ref('Businesses/${widget.businessId}');
    final storage = FirebaseStorage.instance.ref();
    await db.child('description').set(_descCtrl.text);
    if (_logoFile != null) {
      final ref = storage.child('logos/${widget.businessId}.jpg');
      await ref.putFile(_logoFile!);
      await db.child('logoUrl').set(await ref.getDownloadURL());
    }
    if (_imageFiles.isNotEmpty) {
      await db.child('images').remove();
      for (int i = 0; i < _imageFiles.length; i++) {
        final ref = storage.child('business_images/${widget.businessId}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg');
        await ref.putFile(_imageFiles[i]);
        await db.child('images/img$i').set(await ref.getDownloadURL());
      }
    }
    if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated'))); Navigator.pop(context); }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textC  = isDark ? kTextPrimary : kLightText;
    final divC   = isDark ? kDivider : kLightDivider;

    return Scaffold(
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Text('Edit Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textC)),
        Text('Update your business profile',
            style: TextStyle(fontSize: 13, color: isDark ? kTextSecondary : kLightTextSecondary)),
        const SizedBox(height: 28),

        // ── Description ────────────────────────────────────────────────────
        Text('DESCRIPTION', style: sectionLabel()), const SizedBox(height: 6),
        TextField(controller: _descCtrl, maxLines: 5,
            decoration: spotjaInput(hint: 'Tell customers about your business…', isDark: isDark)
                .copyWith(contentPadding: const EdgeInsets.all(14))),
        const SizedBox(height: 24),

        Divider(color: divC), const SizedBox(height: 20),

        // ── Logo ───────────────────────────────────────────────────────────
        Text('BUSINESS LOGO', style: sectionLabel()), const SizedBox(height: 12),
        // 80dp circle matching Android logoPreview + logo_circle_bg
        Center(child: Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? const Color(0xFF2A2A2A) : kLightSurfaceVar,
            border: Border.all(color: kYellow, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: _logoFile != null
              ? Image.file(_logoFile!, fit: BoxFit.cover)
              : _existingLogoUrl != null
                  ? CachedNetworkImage(imageUrl: _existingLogoUrl!, fit: BoxFit.cover,
                      placeholder: (_, __) => const Icon(Icons.store, color: kYellow, size: 36),
                      errorWidget: (_, __, ___) => const Icon(Icons.store, color: kYellow, size: 36))
                  : const Icon(Icons.store, color: kYellow, size: 36),
        )),
        const SizedBox(height: 12),
        SizedBox(height: 50, child: ElevatedButton(
          onPressed: _pickLogo,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? kBtnSecBg : kLightBtnSecBg,
            foregroundColor: kYellow, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          child: const Text('Choose Logo Image', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        )),
        const SizedBox(height: 24),

        Divider(color: divC), const SizedBox(height: 20),

        // ── Product Images ─────────────────────────────────────────────────
        Text('PRODUCT IMAGES', style: sectionLabel()), const SizedBox(height: 12),
        SizedBox(height: 50, child: ElevatedButton(
          onPressed: _pickImages,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? kBtnSecBg : kLightBtnSecBg,
            foregroundColor: kYellow, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          child: const Text('Add Product Images', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        )),
        const SizedBox(height: 12),

        if (_imageFiles.isNotEmpty)
          ..._imageFiles.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(borderRadius: BorderRadius.circular(4),
                child: Image.file(f, height: 200, width: double.infinity, fit: BoxFit.cover))))
        else if (_existingImageUrls.isNotEmpty)
          ..._existingImageUrls.map((url) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ClipRRect(borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(imageUrl: url, height: 200, width: double.infinity, fit: BoxFit.cover))))
        else
          Padding(padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('No images added yet.', style: TextStyle(color: isDark ? kTextSecondary : kLightTextSecondary))),

        const SizedBox(height: 24),
        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : const Text('Save Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.4)),
        )),
        const SizedBox(height: 20),
      ])),
      ),
    );
  }
}
