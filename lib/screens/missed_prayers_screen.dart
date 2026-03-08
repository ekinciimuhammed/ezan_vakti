import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/theme_helper.dart';

class MissedPrayersScreen extends StatefulWidget {
  const MissedPrayersScreen({super.key});

  @override
  State<MissedPrayersScreen> createState() => _MissedPrayersScreenState();
}

class _MissedPrayersScreenState extends State<MissedPrayersScreen> {
  final Map<String, int> _missedPrayers = {
    'Sabah': 0,
    'Öğle': 0,
    'İkindi': 0,
    'Akşam': 0,
    'Yatsı': 0,
    'Vitr': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadMissedPrayers();
  }

  Future<void> _loadMissedPrayers() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _missedPrayers.keys.forEach((key) {
        _missedPrayers[key] = prefs.getInt('missed_$key') ?? 0;
      });
    });
  }

  Future<void> _updateMissedPrayer(String prayer, int change) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      int currentValue = _missedPrayers[prayer] ?? 0;
      int newValue = currentValue + change;
      if (newValue < 0) newValue = 0; // Don't allow negative numbers
      _missedPrayers[prayer] = newValue;
      prefs.setInt('missed_$prayer', newValue);
    });
  }

  @override
  Widget build(BuildContext context) {
    int total = _missedPrayers.values.reduce((a, b) => a + b);

    return Scaffold(
      backgroundColor: const Color(0xFF1B2030),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Kaza Takibi', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: CustomPaint(
        painter: StarryBackgroundPainter(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Total Counter Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.withValues(alpha: 0.8), Colors.purple.withValues(alpha: 0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text('Toplam Kaza Borcu', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      '$total',
                      style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // List View for individual prayers
              Expanded(
                child: ListView(
                  children: _missedPrayers.keys.map((prayer) {
                    return _buildPrayerTile(prayer);
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrayerTile(String prayer) {
    int count = _missedPrayers[prayer] ?? 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Name and count
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(prayer, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('$count Kaza', style: const TextStyle(color: Colors.amber, fontSize: 14)),
            ],
          ),
          
          // Action Buttons
          Row(
            children: [
              _buildActionButton(Icons.remove, Colors.redAccent, () => _updateMissedPrayer(prayer, -1)),
              const SizedBox(width: 16),
              _buildActionButton(Icons.add, Colors.greenAccent, () => _updateMissedPrayer(prayer, 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onPressed) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }
}
