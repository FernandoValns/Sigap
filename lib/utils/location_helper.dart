import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationHelper {
  static final Geocoding _geocoding = Geocoding();

  static Future<Map<String, dynamic>> getCurrentAddressWithCoordinates() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Layanan GPS tidak aktif. Silakan aktifkan GPS.';
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Izin lokasi ditolak.';
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw 'Izin lokasi ditolak permanen. Ubah di pengaturan HP.';
    }

    Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );

    List<Placemark> placemarks = await _geocoding.placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    String detectedAddress =
        'Titik GPS (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';
    if (placemarks.isNotEmpty) {
      Placemark place = placemarks.first;
      detectedAddress =
          '${place.street ?? ''}, ${place.subLocality ?? ''}, ${place.locality ?? ''}'
              .replaceAll(RegExp(r'^, |, $'), '');
    }

    return {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'address': detectedAddress,
    };
  }
}
