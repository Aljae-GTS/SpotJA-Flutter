import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../theme.dart';
import 'add_business_screen.dart';
import 'edit_business_profile_screen.dart';

class ManageBusinessScreen extends StatefulWidget {
  const ManageBusinessScreen({super.key});
  @override State<ManageBusinessScreen> createState() => _ManageBusinessScreenState();
}

class _ManageBusinessScreenState extends State<ManageBusinessScreen> {
  final List<({String id, String name})> _businesses = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _loading = true);
    final snap = await FirebaseDatabase.instance.ref('Businesses').orderByChild('ownerId').equalTo(uid).get();
    _businesses.clear();
    if (snap.exists && snap.value is Map) {
      for (final e in (snap.value as Map).entries) {
        _businesses.add((id: e.key as String, name: (e.value as Map?)?['name']?.toString() ?? 'Unnamed'));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _options(String id, String name) {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: Text(name),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        _optionTile(Icons.edit, 'Edit', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => AddBusinessScreen(businessId: id)))
              .then((_) => _load());
        }),
        _optionTile(Icons.photo_library, 'Edit Profile (Photos & Description)', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => EditBusinessProfileScreen(businessId: id)));
        }),
        _optionTile(Icons.delete_outline, 'Delete', () {
          Navigator.pop(context);
          showDialog(context: context, builder: (_) => AlertDialog(
            title: const Text('Delete Business'),
            content: Text('Delete "$name"? This cannot be undone.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await FirebaseDatabase.instance.ref('Businesses/$id').remove();
                  _snack('Business deleted');
                  await _load();
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Delete', style: TextStyle(color: Colors.white)),
              ),
            ],
          ));
        }, color: Colors.red),
      ]),
    ));
  }

  Widget _optionTile(IconData icon, String label, VoidCallback onTap, {Color? color}) =>
    ListTile(
      leading: Icon(icon, color: color ?? kYellow),
      title: Text(label, style: TextStyle(color: color)),
      onTap: onTap, dense: true,
    );

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textC  = isDark ? kTextPrimary : kLightText;
    final subC   = isDark ? kTextSecondary : kLightTextSecondary;
    final divC   = isDark ? kDivider : kLightDivider;

    return Scaffold(
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Header matching Android activity_manage_business ───────────────
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('My Businesses', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textC)),
          const SizedBox(height: 4),
          Text('Manage and edit your listings', style: TextStyle(fontSize: 13, color: subC)),
          const SizedBox(height: 16),
          SizedBox(height: 50, child: ElevatedButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddBusinessScreen()))
                .then((_) => _load()),
            child: const Text('＋  Create New Listing',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          )),
        ])),

        Divider(height: 1, color: divC),

        Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Text('YOUR LISTINGS', style: sectionLabel())),

        if (_loading)
          const Expanded(child: Center(child: CircularProgressIndicator(color: kYellow)))
        else if (_businesses.isEmpty)
          Expanded(child: Center(child: Text('No businesses found',
              style: TextStyle(color: subC))))
        else
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _businesses.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: divC),
            itemBuilder: (_, i) {
              final b = _businesses[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: kYellow.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.store, color: kYellow, size: 22)),
                title: Text(b.name, style: TextStyle(fontWeight: FontWeight.w600, color: textC)),
                trailing: const Icon(Icons.more_vert, color: kTextSecondary),
                onTap: () => _options(b.id, b.name),
              );
            },
          )),
      ])),
    );
  }
}
