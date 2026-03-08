import 'package:flutter/material.dart';
import 'package:adhan/adhan.dart';
import 'package:intl/intl.dart';
import '../services/theme_helper.dart';
import '../services/hijri_service.dart';
import '../services/preference_service.dart';
import '../services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class MonthlyScheduleScreen extends StatefulWidget {
  const MonthlyScheduleScreen({super.key});

  @override
  State<MonthlyScheduleScreen> createState() => _MonthlyScheduleScreenState();
}

class _MonthlyScheduleScreenState extends State<MonthlyScheduleScreen> {
  bool _isLoading = true;
  String _locationName = 'Konum Aranıyor...';
  List<Map<String, dynamic>> _monthlySchedule = [];

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    try {
      final prefs = await PreferenceService.getLocationPreference();
      bool useGps = prefs['useGps'] ?? true;
      double lat;
      double lng;

      if (useGps) {
        Position? position = await LocationService.getCurrentLocation();
        if (position != null) {
          lat = position.latitude;
          lng = position.longitude;
          _locationName = 'GPS Konumu';
        } else {
          lat = prefs['latitude'] ?? 41.0082;
          lng = prefs['longitude'] ?? 28.9784;
          _locationName = prefs['cityName'] ?? 'Bilinmeyen Şehir';
        }
      } else {
        lat = prefs['latitude'] ?? 41.0082;
        lng = prefs['longitude'] ?? 28.9784;
        _locationName = prefs['cityName'] ?? 'Bilinmeyen Şehir';
      }

      final coordinates = Coordinates(lat, lng);
      final params = CalculationMethod.turkey.getParameters();
      params.madhab = Madhab.hanafi;

      DateTime today = DateTime.now();
      List<Map<String, dynamic>> schedule = [];

      for (int i = 0; i < 30; i++) {
        DateTime date = today.add(Duration(days: i));
        final dateComponents = DateComponents(date.year, date.month, date.day);
        final prayerTimes = PrayerTimes(coordinates, dateComponents, params);

        schedule.add({
          'date': date,
          'hijri': HijriService(date).toString(),
          'fajr': DateFormat.Hm('tr_TR').format(prayerTimes.fajr),
          'sunrise': DateFormat.Hm('tr_TR').format(prayerTimes.sunrise),
          'dhuhr': DateFormat.Hm('tr_TR').format(prayerTimes.dhuhr),
          'asr': DateFormat.Hm('tr_TR').format(prayerTimes.asr),
          'maghrib': DateFormat.Hm('tr_TR').format(prayerTimes.maghrib),
          'isha': DateFormat.Hm('tr_TR').format(prayerTimes.isha),
        });
      }

      setState(() {
        _monthlySchedule = schedule;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1B2030),
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1B2030),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          children: [
            const Text(
              'Aylık İmsakiye',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              _locationName,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: CustomPaint(
        painter: StarryBackgroundPainter(),
        child: Column(
          children: [
            _buildTableHeader(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: _monthlySchedule.length,
                itemBuilder: (context, index) {
                  final day = _monthlySchedule[index];
                  final isToday = index == 0;
                  
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isToday 
                          ? Colors.amber.withValues(alpha: 0.2) 
                          : index.isEven 
                              ? Colors.black.withValues(alpha: 0.2) 
                              : Colors.transparent,
                      border: isToday ? Border.all(color: Colors.amber, width: 1) : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              DateFormat('dd MMM EEEE', 'tr_TR').format(day['date']),
                              style: TextStyle(
                                color: isToday ? Colors.amber : Colors.white,
                                fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                              ),
                            ),
                            Text(
                              day['hijri'],
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildTimeBox('İmsak', day['fajr']),
                            _buildTimeBox('Güneş', day['sunrise']),
                            _buildTimeBox('Öğle', day['dhuhr']),
                            _buildTimeBox('İkindi', day['asr']),
                            _buildTimeBox('Akşam', day['maghrib']),
                            _buildTimeBox('Yatsı', day['isha']),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Colors.black.withValues(alpha: 0.4),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(flex: 3, child: Text('Tarih', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold))),
          Expanded(flex: 7, child: Text('Namaz Vakitleri', textAlign: TextAlign.right, style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildTimeBox(String title, String time) {
    return Column(
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        const SizedBox(height: 2),
        Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
