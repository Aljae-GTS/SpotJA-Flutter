import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/business.dart';
import '../theme.dart';
import 'location_picker_screen.dart';
import 'payment_screen.dart';
import 'subscription_success_screen.dart';

class AddBusinessScreen extends StatefulWidget {
  final String? businessId;
  const AddBusinessScreen({super.key, this.businessId});
  bool get isEdit => businessId != null;
  @override State<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends State<AddBusinessScreen> {
  final _nameCtrl = TextEditingController();
  final _locCtrl  = TextEditingController();
  final List<({TextEditingController name, TextEditingController stock})> _products = [];
  LatLng? _latLng;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) _loadBusiness();
    else _addProduct('', '');
  }

  Future<void> _loadBusiness() async {
    final snap = await FirebaseDatabase.instance.ref('Businesses/${widget.businessId}').get();
    if (!snap.exists || !mounted) return;
    final b = Business.fromSnapshot(widget.businessId!, snap.value as Map<dynamic, dynamic>);
    _nameCtrl.text = b.name;
    _locCtrl.text  = b.location;
    _latLng = LatLng(b.locationLat, b.locationLng);
    _products.clear();
    for (final p in b.products) _addProduct(p.name, p.stock.toString());
    setState(() {});
  }

  void _addProduct(String n, String s) => setState(() =>
      _products.add((name: TextEditingController(text: n), stock: TextEditingController(text: s))));

  Future<void> _pickLocation() async {
    final r = await Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => const LocationPickerScreen()));
    if (r != null) setState(() => _latLng = r);
  }

  Future<void> _onSave() async {
    final name = _nameCtrl.text.trim();
    final loc  = _locCtrl.text.trim();
    if (name.isEmpty || loc.isEmpty || _latLng == null) {
      _snack('Please fill all fields and pick a location'); return;
    }
    final pl = _products.where((p) => p.name.text.trim().isNotEmpty).map((p) => {
      'name': '#${p.name.text.trim()}',
      'stock': int.tryParse(p.stock.text.trim()) ?? 0,
    }).toList();
    if (pl.isEmpty) { _snack('Add at least one product with stock'); return; }

    if (widget.isEdit) {
      await _checkDupAndSave(name, loc, pl);
    } else {
      _pendingName = name; _pendingLoc = loc; _pendingProducts = pl;
      await _checkSubThenPay(name, loc, pl);
    }
  }

  String _pendingName = '', _pendingLoc = '';
  List<Map<String,dynamic>> _pendingProducts = [];

  Future<void> _checkSubThenPay(String name, String loc, List<Map<String,dynamic>> pl) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final today = _todayStr();
    final snap  = await FirebaseDatabase.instance.ref('Users/$uid/subscriptions').get();
    bool hasActive = false;
    if (snap.exists && snap.value is Map) {
      for (final sub in (snap.value as Map).values) {
        if (sub is Map && (sub['active'] as bool? ?? false) &&
            (sub['expiresOn'] as String? ?? '').compareTo(today) >= 0) {
          hasActive = true; break;
        }
      }
    }
    if (hasActive) await _checkDupAndSave(name, loc, pl);
    else _showPaywall(name, loc, pl);
  }

  void _showPaywall(String name, String loc, List<Map<String,dynamic>> pl) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('📍 List Your Business'),
      content: const Text(
        'Listing your business on SpotJA costs \$5.00 USD/month.\n\n'
        'Your business will appear on the map and in search results for 30 days.\n\n'
        'Multiple payment options available — including Jamaican banking.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context);
            final result = await Navigator.push<PaymentResult>(context,
                MaterialPageRoute(builder: (_) => PaymentChooserScreen(
                    businessId: 'pending', businessName: name)));
            if (result != null && mounted) {
              await _checkDupAndSave(name, loc, pl, payment: result);
            } else if (mounted) {
              _snack('Payment not completed — business not saved');
            }
          },
          child: const Text('Choose Payment'),
        ),
      ],
    ));
  }

  Future<void> _checkDupAndSave(String name, String loc, List<Map<String,dynamic>> pl,
      {PaymentResult? payment}) async {
    final snap = await FirebaseDatabase.instance.ref('Businesses').get();
    bool exists = false;
    if (snap.exists && snap.value is Map) {
      for (final e in (snap.value as Map).entries) {
        if (widget.isEdit && e.key == widget.businessId) continue;
        final n = (e.value as Map?)?['name']?.toString().toLowerCase().trim();
        if (n == name.toLowerCase().trim()) { exists = true; break; }
      }
    }
    if (exists) _snack('Business name already exists');
    else await _save(name, loc, pl, payment: payment);
  }

  Future<void> _save(String name, String loc, List<Map<String,dynamic>> pl,
      {PaymentResult? payment}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    final expires = payment?.expiresOn ?? _thirtyDays();
    final sorted  = List<Map<String,dynamic>>.from(pl)
      ..sort((a,b) => (a['name'] as String).replaceFirst('#','').compareTo((b['name'] as String).replaceFirst('#','')));
    final data = <String,dynamic>{
      'name': name, 'location': loc,
      'locationLat': _latLng!.latitude, 'locationLng': _latLng!.longitude,
      'ownerId': uid, 'products': sorted,
      'subscribed': true, 'active': true, 'expiresOn': expires,
    };
    if (payment != null) { data['subRef'] = payment.ref; data['paymentMethod'] = payment.method; }
    final dbRef = FirebaseDatabase.instance.ref('Businesses');
    try {
      if (widget.isEdit) {
        await dbRef.child(widget.businessId!).update(data);
        _snack('Business updated!');
        if (mounted) Navigator.pop(context);
      } else {
        final newRef = dbRef.push();
        await newRef.set(data);
        final newId = newRef.key!;
        final userSubs = FirebaseDatabase.instance.ref('Users/$uid/subscriptions');
        final pending  = await userSubs.child('pending').get();
        if (pending.exists && pending.value is Map) {
          await userSubs.child(newId).set({...Map<String,dynamic>.from(pending.value as Map), 'businessId': newId});
          await pending.ref.remove();
        }
        if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) =>
            SubscriptionSuccessScreen(
              businessName: name, expiresOn: expires,
              ref: payment?.ref ?? '', method: payment?.method ?? 'free',
            )));
      }
    } catch (e) {
      _snack('Failed to save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _todayStr()  { final n = DateTime.now(); return '${n.year}-${n.month.toString().padLeft(2,'0')}-${n.day.toString().padLeft(2,'0')}'; }
  String _thirtyDays(){ final d = DateTime.now().add(const Duration(days:30)); return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}'; }
  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textC  = isDark ? kTextPrimary : kLightText;
    return Scaffold(
      body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Text(widget.isEdit ? 'Edit Business' : 'Add Business',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textC)),
        Text(widget.isEdit ? 'Update your business details' : 'Fill in your business details below',
            style: TextStyle(fontSize: 13, color: isDark ? kTextSecondary : kLightTextSecondary)),
        const SizedBox(height: 28),

        Text('BUSINESS NAME', style: sectionLabel()), const SizedBox(height: 6),
        SizedBox(height: 52, child: TextField(controller: _nameCtrl,
            decoration: spotjaInput(hint: 'e.g. Island Fresh Produce', isDark: isDark))),
        const SizedBox(height: 20),

        Text('ADDRESS', style: sectionLabel()), const SizedBox(height: 6),
        SizedBox(height: 52, child: TextField(controller: _locCtrl,
            decoration: spotjaInput(hint: 'e.g. 12 King Street, Kingston', isDark: isDark))),
        const SizedBox(height: 12),

        // Lat/lng readout
        Row(children: [
          Expanded(child: Container(height: 44, alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: isDark ? kSurface : kLightSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isDark ? kBorder : kLightBorder)),
            child: Text(_latLng == null ? 'Latitude' : _latLng!.latitude.toStringAsFixed(5),
                style: TextStyle(fontSize: 12, color: isDark ? kTextSecondary : kLightTextSecondary)))),
          const SizedBox(width: 8),
          Expanded(child: Container(height: 44, alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: isDark ? kSurface : kLightSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isDark ? kBorder : kLightBorder)),
            child: Text(_latLng == null ? 'Longitude' : _latLng!.longitude.toStringAsFixed(5),
                style: TextStyle(fontSize: 12, color: isDark ? kTextSecondary : kLightTextSecondary)))),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 50, child: ElevatedButton(
          onPressed: _pickLocation,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? kBtnSecBg : kLightBtnSecBg,
            foregroundColor: kYellow, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          child: const Text('📍  Pick Location on Map', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        )),
        const SizedBox(height: 28),

        // Products
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('PRODUCTS', style: sectionLabel()),
          SizedBox(width: 72, height: 34, child: ElevatedButton(
            onPressed: () => _addProduct('', ''),
            style: ElevatedButton.styleFrom(
              backgroundColor: kYellow, foregroundColor: kDark, elevation: 0,
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            child: const Text('+ Add'),
          )),
        ]),
        const SizedBox(height: 12),
        ..._products.asMap().entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(flex: 2, child: SizedBox(height: 44,
                child: TextField(controller: e.value.name,
                    decoration: spotjaInput(hint: 'Product name', isDark: isDark)))),
            const SizedBox(width: 8),
            Expanded(child: SizedBox(height: 44,
                child: TextField(controller: e.value.stock,
                    keyboardType: TextInputType.number,
                    decoration: spotjaInput(hint: 'Stock', isDark: isDark)))),
            IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 20),
                onPressed: () => setState(() => _products.removeAt(e.key))),
          ]),
        )),
        const SizedBox(height: 24),

        SizedBox(height: 54, child: ElevatedButton(
          onPressed: _saving ? null : _onSave,
          child: _saving
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kDark))
              : Text(widget.isEdit ? 'Save Business' : 'Save Business',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.4)),
        )),
        const SizedBox(height: 20),
      ])),
      ),
    );
  }
}
