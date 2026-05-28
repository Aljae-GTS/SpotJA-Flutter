import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme.dart';

class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key});
  @override State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  GoogleMapController? _ctrl;
  LatLng? _selected;
  static const _jamaica = LatLng(18.1096, -77.2975);

  @override
  void initState() { super.initState(); _goToUser(); }

  Future<void> _goToUser() async {
    try {
      final p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      _ctrl?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 14));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        GoogleMap(
          initialCameraPosition: const CameraPosition(target: _jamaica, zoom: 7),
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          zoomControlsEnabled: true,
          onMapCreated: (ctrl) { _ctrl = ctrl; _goToUser(); },
          onTap: (latlng) {
            setState(() => _selected = latlng);
            Navigator.pop(context, latlng);
          },
          markers: _selected == null ? {} : {
            Marker(markerId: const MarkerId('sel'), position: _selected!,
                infoWindow: const InfoWindow(title: 'Selected Location')),
          },
        ),
        // Instruction pill — top center
        SafeArea(child: Align(
          alignment: Alignment.topCenter,
          child: Padding(padding: const EdgeInsets.only(top: 12),
            child: Material(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(8),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: const Text('Tap the map to select your business location',
                    style: TextStyle(color: Colors.white70, fontSize: 13))),
            )),
        )),
      ]),
    );
  }
}
