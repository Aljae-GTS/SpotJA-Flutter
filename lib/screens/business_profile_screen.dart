import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/business.dart';
import '../theme.dart';

class BusinessProfileScreen extends StatefulWidget {
  final String businessId;
  const BusinessProfileScreen({super.key, required this.businessId});
  @override State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  Business? _b;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final snap = await FirebaseDatabase.instance.ref('Businesses/${widget.businessId}').get();
    if (!mounted) return;
    setState(() {
      _b = snap.exists ? Business.fromSnapshot(widget.businessId, snap.value as Map<dynamic, dynamic>) : null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textC  = isDark ? kTextPrimary : kLightText;
    final subC   = isDark ? kTextSecondary : kLightTextSecondary;
    final bg     = isDark ? kDark : kLightBg;
    final surfC  = isDark ? kSurface : kLightSurface;
    final divC   = isDark ? kDivider : kLightDivider;

    return Scaffold(
      appBar: AppBar(title: Text(_b?.name ?? 'Business Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kYellow))
          : _b == null
              ? const Center(child: Text('Business not found'))
              : SingleChildScrollView(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // ── Hero banner (200dp, same as activity_business_profile) ──
                    Container(
                      height: 200, color: surfC,
                      child: Stack(children: [
                        // Background — tinted if no logo
                        Positioned.fill(child: Container(color: surfC)),
                        // Logo bottom-start, 80dp circle (matches Android profileLogo)
                        Positioned(
                          bottom: 20, left: 20,
                          child: Container(
                            width: 80, height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark ? const Color(0xFF2A2A2A) : kLightSurfaceVar,
                              border: Border.all(color: kYellow, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _b!.logoUrl != null && _b!.logoUrl!.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _b!.logoUrl!, fit: BoxFit.cover,
                                    placeholder: (_, __) => const Icon(Icons.store, color: kYellow, size: 40),
                                    errorWidget:   (_, __, ___) => const Icon(Icons.store, color: kYellow, size: 40))
                                : const Icon(Icons.store, color: kYellow, size: 40),
                          ),
                        ),
                      ]),
                    ),

                    Padding(padding: const EdgeInsets.all(20), child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Name
                      Text(_b!.name,
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textC)),
                      const SizedBox(height: 8),
                      // Description
                      Text(_b!.description?.isNotEmpty == true ? _b!.description! : 'No description available',
                          style: TextStyle(fontSize: 14, color: subC, height: 1.5)),
                      const SizedBox(height: 24),
                      Divider(color: divC),
                      const SizedBox(height: 20),

                      // Products
                      if (_b!.products.isNotEmpty) ...[
                        Text('PRODUCTS', style: sectionLabel()),
                        const SizedBox(height: 12),
                        ..._b!.products.map((p) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text('#${p.name}', style: const TextStyle(color: kYellow, fontWeight: FontWeight.w500)),
                            Text('${p.stock} in stock', style: TextStyle(color: subC, fontSize: 13)),
                          ]),
                        )),
                        const SizedBox(height: 24),
                      ],

                      // Images label
                      Text('PRODUCT IMAGES', style: sectionLabel()),
                      const SizedBox(height: 12),

                      if (_b!.images.isEmpty)
                        Text('No product images available',
                            style: TextStyle(fontSize: 16, color: subC))
                      else
                        ..._b!.images.map((url) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClipRRect(borderRadius: BorderRadius.circular(4),
                            child: CachedNetworkImage(
                              imageUrl: url, width: double.infinity, height: 220,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(height: 220, color: surfC,
                                  child: const Center(child: CircularProgressIndicator(color: kYellow))),
                              errorWidget: (_, __, ___) => Container(height: 220, color: surfC,
                                  child: const Icon(Icons.broken_image, color: kYellow)),
                            ),
                          ),
                        )),
                    ])),
                  ]),
                ),
    );
  }
}
