import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';

class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  double? _qiblaDirection;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _calculateQibla();
  }

  Future<void> _calculateQibla() async {
    try {
      Position? position = await LocationService.getCurrentLocation();
      if (position != null) {
        // Mecca Coordinates
        const double meccaLat = 21.422487;
        const double meccaLng = 39.826206;

        double userLat = position.latitude * pi / 180.0;
        double userLng = position.longitude * pi / 180.0;
        double destLat = meccaLat * pi / 180.0;
        double destLng = meccaLng * pi / 180.0;

        double dLng = destLng - userLng;

        double y = sin(dLng) * cos(destLat);
        double x = cos(userLat) * sin(destLat) - sin(userLat) * cos(destLat) * cos(dLng);

        double brng = atan2(y, x);
        brng = brng * 180.0 / pi;
        brng = (brng + 360.0) % 360.0;

        setState(() {
          _qiblaDirection = brng;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Kıble Pusulası', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark 
              ? [const Color(0xFF141E30), const Color(0xFF243B55)]
              : [const Color(0xFF4CA1AF), const Color(0xFFC4E0E5)],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : _errorMessage.isNotEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : StreamBuilder<CompassEvent>(
                      stream: FlutterCompass.events,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text('Pusula okuma hatası: ${snapshot.error}');
                        }

                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        double? direction = snapshot.data?.heading;

                        if (direction == null) {
                          return const Center(
                            child: Text(
                              "Cihazın sensörleri pusula özelliğini desteklemiyor.",
                              style: TextStyle(color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }

                        // Calculate Qibla pointer angle
                        double qiblaAngle = (_qiblaDirection ?? 0) - direction;

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${direction.toStringAsFixed(0)}°',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Kıble Yönü için Kabe İkonunu Takip Edin',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 60),
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                // Compass Background
                                Container(
                                  width: 300,
                                  height: 300,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: theme.colorScheme.primary.withValues(alpha: 0.5),
                                      width: 4,
                                    ),
                                    color: (isDark ? Colors.black87 : Colors.white).withValues(alpha: 0.8),
                                  ),
                                  child: Stack(
                                    children: [
                                      const Align(
                                        alignment: Alignment.topCenter,
                                        child: Padding(
                                          padding: EdgeInsets.all(16.0),
                                          child: Text('K', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                        ),
                                      ),
                                      const Align(
                                        alignment: Alignment.bottomCenter,
                                        child: Padding(
                                          padding: EdgeInsets.all(16.0),
                                          child: Text('G', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                        ),
                                      ),
                                      const Align(
                                        alignment: Alignment.centerRight,
                                        child: Padding(
                                          padding: EdgeInsets.all(16.0),
                                          child: Text('D', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                        ),
                                      ),
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: Padding(
                                          padding: EdgeInsets.all(16.0),
                                          child: Text('B', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // North Needle (red)
                                Transform.rotate(
                                  angle: (direction * (pi / 180) * -1),
                                  child: const Icon(
                                    Icons.navigation,
                                    size: 100,
                                    color: Colors.red,
                                  ),
                                ),
                                // Qibla Needle (Kaaba indicator)
                                Transform.rotate(
                                  angle: qiblaAngle * (pi / 180),
                                  child: const Align(
                                    alignment: Alignment.topCenter,
                                    child: Padding(
                                      padding: EdgeInsets.only(top: 20),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.mosque_rounded,
                                            size: 40,
                                            color: Colors.green,
                                          ),
                                          SizedBox(height: 100), // spacing from center
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 40),
                            // Distance calculation could be added here
                          ],
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
