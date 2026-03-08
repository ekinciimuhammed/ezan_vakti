import 'package:shared_preferences/shared_preferences.dart';

class PreferenceService {
  static const String _useGpsKey = 'use_gps';
  static const String _latKey = 'custom_latitude';
  static const String _lngKey = 'custom_longitude';
  static const String _cityNameKey = 'custom_city_name';

  static Future<void> saveLocationPreference({
    required bool useGps,
    double? latitude,
    double? longitude,
    String? cityName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_useGpsKey, useGps);
    
    if (!useGps && latitude != null && longitude != null && cityName != null) {
      await prefs.setDouble(_latKey, latitude);
      await prefs.setDouble(_lngKey, longitude);
      await prefs.setString(_cityNameKey, cityName);
    } else {
      await prefs.remove(_latKey);
      await prefs.remove(_lngKey);
      await prefs.remove(_cityNameKey);
    }
  }

  static Future<Map<String, dynamic>> getLocationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final bool useGps = prefs.getBool(_useGpsKey) ?? true;
    
    if (useGps) {
      return {'useGps': true};
    } else {
      return {
        'useGps': false,
        'latitude': prefs.getDouble(_latKey),
        'longitude': prefs.getDouble(_lngKey),
        'cityName': prefs.getString(_cityNameKey),
      };
    }
  }
}
