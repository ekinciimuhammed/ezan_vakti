import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  /// Get coordinates from a city name using geocoding or REST API fallback.
  static Future<Location?> getCoordinatesFromCity(String cityName) async {
    try {
      List<Location> locations = await locationFromAddress(cityName);
      if (locations.isNotEmpty) {
        return locations.first;
      }
    } catch (e) {
      // Ignore and fallback
    }

    try {
      final url = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(cityName)}&format=json&limit=1');
      final response = await http.get(url, headers: {
        'User-Agent': 'EzanVaktiApp/1.0',
      });
      
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        if (data.isNotEmpty) {
          final lat = double.tryParse(data[0]['lat'].toString()) ?? 0.0;
          final lon = double.tryParse(data[0]['lon'].toString()) ?? 0.0;
          return Location(
            latitude: lat,
            longitude: lon,
            timestamp: DateTime.now(),
          );
        }
      }
    } catch (e) {
      // Ignore
    }
    
    return null;
  }

  /// Request location permission and get the current position.
  static Future<Position?> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled don't continue
      // accessing the position and request users of the 
      // App to enable the location services.
      return Future.error('Konum servisleri kapalı.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Konum izinleri reddedildi.');
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return Future.error(
        'Konum izinleri kalıcı olarak reddedildi, ayarlardan açmalısınız.');
    } 

    return await Geolocator.getCurrentPosition();
  }
}
