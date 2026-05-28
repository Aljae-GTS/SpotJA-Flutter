import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import '../theme.dart';
import 'business_profile_screen.dart';

class MapScreen extends StatefulWidget {
  final double? focusLat;
  final double? focusLng;
  final String? focusName;
  const MapScreen({super.key, this.focusLat, this.focusLng, this.focusName});
  @override State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _map;
  final Map<MarkerId, Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  LatLng? _userPos;
  Marker? _selected;
  bool _filterOn = false;
  String _routeInfo = '';
  bool _loadingRoute = false;
  Marker? _lastRouted;

  // Route refresh timer — matches Android's 10-second interval
  Timer? _routeTimer;

  static const _apiKey     = 'AIzaSyAs0ud0PAciI5oesoOrDbWO03UGyEbrOPw';
  static const _modes      = ['driving', 'walking', 'bicycling'];
  static const _jamaica    = LatLng(18.1096, -77.2975);

  @override
  void initState() {
    super.initState();
    _getUserLocation();
    _loadMarkers();
  }

  @override
  void dispose() {
    _routeTimer?.cancel();
    _map?.dispose();
    super.dispose();
  }

  Future<void> _getUserLocation() async {
    try {
      final p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _userPos = LatLng(pos.latitude, pos.longitude));
      // Start periodic location updates
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
      ).listen((pos) {
        if (mounted) setState(() => _userPos = LatLng(pos.latitude, pos.longitude));
      });
      // Start route refresh timer matching Android 10s interval
      _routeTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        if (_selected != null) _drawRoute(skipIfSame: false);
      });
    } catch (_) {}
  }

  Future<void> _loadMarkers() async {
    final snap = await FirebaseDatabase.instance.ref('Businesses').get();
    if (!snap.exists || !mounted) return;
    final data = snap.value as Map<dynamic, dynamic>;

    for (final entry in data.entries) {
      final m    = entry.value as Map<dynamic, dynamic>;
      final name = m['name'] as String? ?? '';
      final lat  = (m['locationLat'] as num?)?.toDouble();
      final lng  = (m['locationLng'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      final id   = entry.key as String;
      final logoUrl = m['logoUrl'] as String?;

      // Try to load logo bitmap marker (matches Android Glide 96×96 bitmap marker)
      BitmapDescriptor icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
      if (logoUrl != null && logoUrl.isNotEmpty) {
        try {
          final img = await _loadNetworkBitmap(logoUrl, 96);
          if (img != null) icon = img;
        } catch (_) {}
      }

      final markerId = MarkerId(id);
      final marker = Marker(
        markerId: markerId,
        position: LatLng(lat, lng),
        icon: icon,
        infoWindow: InfoWindow(
          title: name,
          snippet: 'Tap to view profile',
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => BusinessProfileScreen(businessId: id))),
        ),
        onTap: () {
          if (_selected?.markerId != markerId) _lastRouted = null;
          setState(() => _selected = _markers[markerId]);
          if (_filterOn) _applyFilter();
          _drawRoute();
          _markers[markerId]?.infoWindow;
        },
      );
      if (mounted) setState(() => _markers[markerId] = marker);
    }

    // Auto-focus on requested business
    if (widget.focusName != null) {
      await Future.delayed(const Duration(milliseconds: 1500));
      if (!mounted) return;
      final found = _markers.values.cast<Marker?>().firstWhere(
        (m) => m?.infoWindow.title == widget.focusName, orElse: () => null);
      if (found != null) {
        _map?.animateCamera(CameraUpdate.newLatLngZoom(found.position, 16));
        if (_selected?.markerId != found.markerId) _lastRouted = null;
        setState(() => _selected = found);
        if (_filterOn) _applyFilter();
        _drawRoute();
      }
    }
  }

  Future<BitmapDescriptor?> _loadNetworkBitmap(String url, int size) async {
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) return null;
    final codec = await ui.instantiateImageCodec(response.bodyBytes,
        targetWidth: size, targetHeight: size);
    final frame = await codec.getNextFrame();
    final bytes = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return null;
    return BitmapDescriptor.bytes(bytes.buffer.asUint8List());
  }

  void _applyFilter() {
    final visible = (!_filterOn || _selected == null)
        ? _markers.values.toSet()
        : {_selected!};
    // Rebuild markers with visibility (Google Maps Flutter doesn't support isVisible directly,
    // so we clear and re-add visible set)
    setState(() {});
  }

  Set<Marker> get _visibleMarkers {
    if (!_filterOn || _selected == null) return _markers.values.toSet();
    return {_selected!};
  }

  Future<void> _drawRoute({bool skipIfSame = true}) async {
    if (skipIfSame && _selected == _lastRouted) return;
    _lastRouted = _selected;
    final dest   = _selected?.position;
    if (dest == null) return;
    final origin = _userPos;
    if (origin == null) return;

    if (mounted) setState(() { _loadingRoute = true; _routeInfo = ''; _polylines.clear(); });

    for (final mode in _modes) {
      final ok = await _fetchRoute(origin, dest, mode);
      if (ok) { if (mounted) setState(() => _loadingRoute = false); return; }
    }
    // Fallback: straight dashed line
    final km = _haversineKm(origin, dest);
    if (mounted) setState(() {
      _loadingRoute = false;
      _routeInfo = '📍 ~${km.toStringAsFixed(1)} km (straight line)';
      _polylines
        ..clear()
        ..add(Polyline(polylineId: const PolylineId('route'),
            points: [origin, dest], color: Colors.grey, width: 5,
            patterns: [PatternItem.dash(30), PatternItem.gap(15)]));
    });
  }

  Future<bool> _fetchRoute(LatLng origin, LatLng dest, String mode) async {
    try {
      final uri = Uri.parse('https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${origin.latitude},${origin.longitude}'
          '&destination=${dest.latitude},${dest.longitude}'
          '&mode=$mode&key=$_apiKey');
      final res  = await http.get(uri).timeout(const Duration(seconds: 10));
      final json = jsonDecode(res.body) as Map;
      final status = json['status'] as String;
      if (status == 'ZERO_RESULTS' || status == 'NOT_FOUND' || status != 'OK') return false;
      final routes = json['routes'] as List;
      if (routes.isEmpty) return false;
      final points   = _decodePoly(routes[0]['overview_polyline']['points'] as String);
      final leg      = routes[0]['legs'][0] as Map;
      final distance = leg['distance']['text'] as String;
      final duration = leg['duration']['text'] as String;
      final emoji    = mode == 'walking' ? '🚶' : mode == 'bicycling' ? '🚲' : '🚗';
      if (mounted) setState(() {
        _routeInfo = '$emoji $distance  ·  ⏱ $duration';
        _polylines
          ..clear()
          ..add(Polyline(polylineId: const PolylineId('shadow'), points: points,
              color: const Color(0x33FFFFFF), width: 16, geodesic: true))
          ..add(Polyline(polylineId: const PolylineId('route'),  points: points,
              color: kYellow, width: 10, geodesic: true));
      });
      return true;
    } catch (_) { return false; }
  }

  List<LatLng> _decodePoly(String enc) {
    final poly = <LatLng>[]; int i = 0, lat = 0, lng = 0;
    while (i < enc.length) {
      int b, s = 0, r = 0;
      do { b = enc.codeUnitAt(i++) - 63; r |= (b & 0x1f) << s; s += 5; } while (b >= 0x20);
      lat += (r & 1) != 0 ? (~r >> 1) : (r >> 1);
      s = 0; r = 0;
      do { b = enc.codeUnitAt(i++) - 63; r |= (b & 0x1f) << s; s += 5; } while (b >= 0x20);
      lng += (r & 1) != 0 ? (~r >> 1) : (r >> 1);
      poly.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return poly;
  }

  double _haversineKm(LatLng a, LatLng b) {
    const R = 6371.0;
    final dLat = (b.latitude  - a.latitude)  * pi / 180;
    final dLon = (b.longitude - a.longitude) * pi / 180;
    final h = sin(dLat/2)*sin(dLat/2) +
        cos(a.latitude*pi/180)*cos(b.latitude*pi/180)*sin(dLon/2)*sin(dLon/2);
    return 2 * R * asin(sqrt(h));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        // ── Full-screen map ────────────────────────────────────────────────
        GoogleMap(
          initialCameraPosition: const CameraPosition(target: _jamaica, zoom: 9),
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          compassEnabled: true,
          mapToolbarEnabled: false,
          markers: _visibleMarkers,
          polylines: _polylines,
          mapType: MapType.normal,
          onMapCreated: (ctrl) {
            _map = ctrl;
            if (_userPos != null) {
              ctrl.animateCamera(CameraUpdate.newLatLngZoom(_userPos!, 14));
            }
          },
        ),

        // ── Filter pill — top center (matches Android pill_dark_bg) ────────
        SafeArea(child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Material(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(24),
              elevation: 8,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  setState(() => _filterOn = !_filterOn);
                  _applyFilter();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(_filterOn ? 'Show All' : 'Show Only Selected',
                      style: const TextStyle(color: kYellow, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ),
          ),
        )),

        // ── Route info bar — bottom center ─────────────────────────────────
        if (_loadingRoute)
          const Positioned(bottom: 80, left: 0, right: 0,
            child: Center(child: Card(color: Color(0xFF1E1E1E),
              child: Padding(padding: EdgeInsets.all(12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: kYellow)),
                  SizedBox(width: 8),
                  Text('Finding route…', style: TextStyle(color: Colors.white)),
                ]),
              ),
            )),
          ),
        if (_routeInfo.isNotEmpty && !_loadingRoute)
          Positioned(bottom: 24, left: 16, right: 16,
            child: Material(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(8),
              elevation: 8,
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(_routeInfo,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center)),
            ),
          ),

        // ── Zoom controls card — bottom right (matches Android zoom_card_bg)─
        Positioned(
          bottom: 120, right: 20,
          child: Material(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(8),
            elevation: 8,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              InkWell(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                onTap: () => _map?.animateCamera(CameraUpdate.zoomIn()),
                child: Container(width: 44, height: 44, alignment: Alignment.center,
                    child: const Icon(Icons.add, color: kYellow, size: 20)),
              ),
              Divider(height: 1, color: kBorder),
              InkWell(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                onTap: () => _map?.animateCamera(CameraUpdate.zoomOut()),
                child: Container(width: 44, height: 44, alignment: Alignment.center,
                    child: const Icon(Icons.remove, color: kTextSecondary, size: 20)),
              ),
            ]),
          ),
        ),

        // ── Back button ────────────────────────────────────────────────────
        SafeArea(child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(8), elevation: 4,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => Navigator.pop(context),
              child: const Padding(padding: EdgeInsets.all(8),
                  child: Icon(Icons.arrow_back, color: kYellow, size: 22)),
            ),
          ),
        )),
      ]),
    );
  }
}
