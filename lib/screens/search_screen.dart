import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import '../models/business.dart';
import '../theme.dart';
import 'map_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  final List<Business> _all = [];
  final List<_Result> _results = [];
  double _lat = 0, _lng = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _getLocation();
    _loadBusinesses();
    _ctrl.addListener(() => _filter(_ctrl.text));
  }

  Future<void> _getLocation() async {
    try {
      final p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      setState(() { _lat = pos.latitude; _lng = pos.longitude; });
    } catch (_) {}
  }

  Future<void> _loadBusinesses() async {
    final today = _todayStr();
    final snap = await FirebaseDatabase.instance.ref('Businesses').get();
    if (!snap.exists) { if (mounted) setState(() => _loaded = true); return; }
    final data = snap.value as Map<dynamic, dynamic>;
    _all.clear();
    for (final e in data.entries) {
      final m = e.value as Map<dynamic, dynamic>;
      if (!(m['active'] as bool? ?? false)) continue;
      if (!(m['subscribed'] as bool? ?? false)) continue;
      if ((m['expiresOn'] as String? ?? '').compareTo(today) < 0) continue;
      _all.add(Business.fromSnapshot(e.key as String, m));
    }
    if (mounted) setState(() => _loaded = true);
  }

  String _todayStr() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2,'0')}-${n.day.toString().padLeft(2,'0')}';
  }

  void _filter(String query) {
    final q = query.toLowerCase().trim();
    _results.clear();
    if (q.isNotEmpty) {
      for (final b in _all) {
        final mp = b.products.where((p) => p.name.toLowerCase().contains(q)).toList();
        if (!b.name.toLowerCase().contains(q) && mp.isEmpty) continue;
        final d = Geolocator.distanceBetween(_lat, _lng, b.locationLat, b.locationLng);
        _results.add(_Result(b, d, mp));
      }
      _results.sort((a, b) => a.dist.compareTo(b.dist));
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subC   = isDark ? kTextSecondary : kLightTextSecondary;
    final textC  = isDark ? kTextPrimary   : kLightText;

    return Scaffold(
      body: SafeArea(child: Column(children: [
        // ── Header matching Android activity_search ────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Discover', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textC)),
            Text('Find local Jamaican businesses',
                style: TextStyle(fontSize: 13, color: subC)),
            const SizedBox(height: 16),
            // Search bar matching Android search_bar_bg
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: isDark ? kSurface : kLightSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: isDark ? kBorder : kLightBorder),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                Text('🔍', style: TextStyle(fontSize: 16, color: subC)),
                const SizedBox(width: 8),
                Expanded(child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  style: TextStyle(color: textC, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search products or businesses…',
                    hintStyle: TextStyle(color: isDark ? kTextHint : kLightTextHint),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                )),
                if (_ctrl.text.isNotEmpty)
                  GestureDetector(onTap: () { _ctrl.clear(); _filter(''); },
                      child: Icon(Icons.clear, color: subC, size: 18)),
              ]),
            ),
            const SizedBox(height: 4),
          ]),
        ),

        Divider(height: 1, color: isDark ? kDivider : kLightDivider),

        // ── RESULTS label ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Align(alignment: Alignment.centerLeft,
              child: Text('RESULTS', style: sectionLabel())),
        ),

        // ── List ───────────────────────────────────────────────────────────
        if (!_loaded)
          const Expanded(child: Center(child: CircularProgressIndicator(color: kYellow)))
        else if (_ctrl.text.isEmpty)
          Expanded(child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text('Type to search ${_all.length} businesses', style: TextStyle(color: subC)),
          ])))
        else if (_results.isEmpty)
          Expanded(child: Center(child: Text('No results for "${_ctrl.text}"',
              style: TextStyle(color: subC))))
        else
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _results.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: isDark ? kDivider : kLightDivider),
            itemBuilder: (_, i) {
              final r = _results[i];
              final km = (r.dist / 1000).toStringAsFixed(1);
              final products = r.mp.map((p) => '#${p.name} (${p.stock} left)').join('  •  ');
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MapScreen(
                    focusLat: r.b.locationLat, focusLng: r.b.locationLng, focusName: r.b.name))),
                title: Text('🏪  ${r.b.name}',
                    style: TextStyle(color: textC, fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('📍  ${r.b.location}  ·  📏 $km km away',
                      style: TextStyle(color: subC, fontSize: 12)),
                  if (products.isNotEmpty)
                    Text('🛍  $products', style: const TextStyle(color: kYellow, fontSize: 12)),
                ]),
              );
            },
          )),
      ])),
    );
  }
}

class _Result {
  final Business b; final double dist; final List<dynamic> mp;
  _Result(this.b, this.dist, this.mp);
}
