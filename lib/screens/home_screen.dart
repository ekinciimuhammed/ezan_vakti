import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../services/location_service.dart';
import '../services/prayer_service.dart';
import '../services/preference_service.dart';
import '../services/theme_helper.dart';
import '../services/notification_service.dart';
import '../services/hijri_service.dart';
import '../services/data_service.dart';
import '../models/quran.dart';
import 'package:adhan/adhan.dart'; // For Prayer enum
import 'dart:math' as math;

import 'quran_screen.dart';
import 'esmaul_husna_screen.dart';
import 'religious_days_screen.dart';
import 'nearby_mosques_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PrayerService? _prayerService;
  bool _isLoading = true;
  String _errorMessage = '';
  Timer? _timer;
  Duration _timeLeft = Duration.zero;

  bool _useGps = true;
  String _locationDisplay = 'Konum Aranıyor...';
  
  bool _notificationsEnabled = false;
  
  HijriService? _hijriDate;
  
  Ayah? _dailyAyah;
  Surah? _dailySurah;
  final String _dailyHadith = "Sizin en hayırlınız, Kur'an'ı öğrenen ve öğretendir.";
  final String _dailyHadithSource = "Buhârî, Fezâilü'l-Kur'ân 21";

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  String _getHijriMonthName(int month) {
    const months = [
      '', 'Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir',
      'Cemaziyelevvel', 'Cemaziyelahir', 'Recep', 'Şaban',
      'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'
    ];
    if (month >= 1 && month <= 12) return months[month];
    return '';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    try {
      final prefs = await PreferenceService.getLocationPreference();
      bool useGps = prefs['useGps'] ?? true;
      
      bool notifsEnabled = await NotificationService().areNotificationsEnabled();
      
      setState(() {
        _useGps = useGps;
        _notificationsEnabled = notifsEnabled;
        _hijriDate = HijriService(DateTime.now());
      });

      try {
        final surahs = await DataService.loadQuran();
        final random = math.Random(DateTime.now().day + DateTime.now().month);
        final randomSurah = surahs[random.nextInt(surahs.length)];
        final randomAyah = randomSurah.ayahs[random.nextInt(randomSurah.ayahs.length)];
        if (mounted) {
          setState(() {
            _dailySurah = randomSurah;
            _dailyAyah = randomAyah;
          });
        }
      } catch (_) {}

      if (useGps) {
        Position? position = await LocationService.getCurrentLocation();
        if (position != null) {
          setState(() {
            _locationDisplay = 'GPS Konumu (Otomatik)';
            _prayerService = PrayerService(position.latitude, position.longitude);
            _isLoading = false;
          });
          _startCountdownTimer();
          _scheduleNotificationsIfEnabled();
        }
      } else {
        double lat = prefs['latitude'];
        double lng = prefs['longitude'];
        String cityName = prefs['cityName'] ?? 'Bilinmeyen Şehir';

        setState(() {
          _locationDisplay = cityName;
          _prayerService = PrayerService(lat, lng);
          _isLoading = false;
        });
        _startCountdownTimer();
        _scheduleNotificationsIfEnabled();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _scheduleNotificationsIfEnabled() {
    if (_notificationsEnabled && _prayerService != null) {
      // Get all prayer times for today
      final times = {
        Prayer.fajr: _prayerService!.prayerTimes.fajr,
        Prayer.sunrise: _prayerService!.prayerTimes.sunrise,
        Prayer.dhuhr: _prayerService!.prayerTimes.dhuhr,
        Prayer.asr: _prayerService!.prayerTimes.asr,
        Prayer.maghrib: _prayerService!.prayerTimes.maghrib,
        Prayer.isha: _prayerService!.prayerTimes.isha,
      };
      NotificationService().schedulePrayerNotifications(times);
    }
  }

  void _showNotificationSettings() async {
    int currentWarningMinutes = await NotificationService().getWarningMinutes();
    bool currentValue = _notificationsEnabled;
    final TextEditingController minutesController = TextEditingController(text: currentWarningMinutes.toString());

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Bildirim Ayarları'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    title: const Text('Ezan Bildirimleri'),
                    subtitle: const Text('Vakit girdiğinde sesli ezan okur.'),
                    value: currentValue,
                    activeColor: Theme.of(context).colorScheme.primary,
                    onChanged: (val) {
                      setDialogState(() {
                        currentValue = val;
                      });
                    },
                  ),
                  const Divider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Vaktinden Ne Kadar Önce Haber Verilsin?', 
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  TextField(
                    controller: minutesController,
                    keyboardType: TextInputType.number,
                    enabled: currentValue,
                    decoration: const InputDecoration(
                      labelText: 'Dakika (örn: 15)',
                      border: OutlineInputBorder(),
                      suffixText: 'dk',
                    ),
                    onChanged: (val) {
                      final parsed = int.tryParse(val);
                      if (parsed != null && parsed >= 0) {
                        currentWarningMinutes = parsed;
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Vazgeç'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    
                    await NotificationService().setWarningMinutes(currentWarningMinutes);
                    
                    setState(() {
                      _notificationsEnabled = currentValue;
                    });
                    
                    if (_prayerService != null) {
                      final times = {
                        Prayer.fajr: _prayerService!.prayerTimes.fajr,
                        Prayer.sunrise: _prayerService!.prayerTimes.sunrise,
                        Prayer.dhuhr: _prayerService!.prayerTimes.dhuhr,
                        Prayer.asr: _prayerService!.prayerTimes.asr,
                        Prayer.maghrib: _prayerService!.prayerTimes.maghrib,
                        Prayer.isha: _prayerService!.prayerTimes.isha,
                      };
                      await NotificationService().toggleNotifications(currentValue, times);
                    }
                    
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(currentValue 
                              ? 'Bildirimler açıldı. (Uyarı: $currentWarningMinutes dk)' 
                              : 'Ezan bildirimleri kapatıldı.'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  },
                  child: const Text('Kaydet'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _startCountdownTimer() {
    _timer?.cancel();
    _updateTimeLeft();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _updateTimeLeft();
        });
      }
    });
  }

  void _updateTimeLeft() {
    if (_prayerService == null) return;
    
    DateTime? nextTime = _prayerService!.getNextPrayerTime();
    if (nextTime != null) {
      final now = DateTime.now();
      _timeLeft = nextTime.difference(now);
      
      if (_timeLeft.isNegative && _timeLeft.inSeconds < -60) {
        setState(() {
          _prayerService = PrayerService(
            _prayerService!.coordinates.latitude, 
            _prayerService!.coordinates.longitude
          );
        });
        _scheduleNotificationsIfEnabled();
      }
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return "00:00:00";
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  void _showLocationDialog() {
    final TextEditingController cityController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Bölge Seçimi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.gps_fixed),
                title: const Text('Mevcut Konumu Kullan (GPS)'),
                onTap: () async {
                  Navigator.pop(context);
                  setState(() { _isLoading = true; _errorMessage = ''; });
                  await PreferenceService.saveLocationPreference(useGps: true);
                  _initializeData();
                },
              ),
              const Divider(),
              const Text('Veya Şehir Ara', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: cityController,
                decoration: const InputDecoration(
                  hintText: 'Örn: İstanbul, Ankara, Berlin',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Vazgeç'),
            ),
            ElevatedButton(
              onPressed: () async {
                String city = cityController.text.trim();
                if (city.isNotEmpty) {
                  Navigator.pop(context);
                  setState(() { _isLoading = true; _errorMessage = ''; });
                  
                  final loc = await LocationService.getCoordinatesFromCity(city);
                  if (loc != null) {
                    await PreferenceService.saveLocationPreference(
                      useGps: false,
                      latitude: loc.latitude,
                      longitude: loc.longitude,
                      cityName: city.toUpperCase(),
                    );
                    _initializeData();
                  } else {
                    setState(() {
                      _isLoading = false;
                      _errorMessage = 'Şehir bulunamadı, lütfen geçerli bir şehir adı girin.';
                    });
                  }
                }
              },
              child: const Text('Ara'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      drawer: _buildDrawer(theme),
      appBar: AppBar(
        title: const Text('Ezan Vakti', style: TextStyle(fontWeight: FontWeight.w600)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_notificationsEnabled ? Icons.notifications_active : Icons.notifications_off),
            color: _notificationsEnabled ? Colors.yellowAccent : null,
            tooltip: 'Bildirim Ayarları',
            onPressed: _showNotificationSettings,
          ),
          IconButton(
            icon: const Icon(Icons.location_city),
            tooltip: 'Bölge Seç',
            onPressed: _showLocationDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _errorMessage = '';
              });
              _initializeData();
            },
          )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _prayerService != null
                ? ThemeHelper.getBackgroundGradient(_prayerService!.prayerTimes.currentPrayer(), isDark)
                : (isDark ? [const Color(0xFF0F2027), const Color(0xFF203A43)] : [const Color(0xFF4CA1AF), const Color(0xFFC4E0E5)]),
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : _errorMessage.isNotEmpty
                  ? _buildErrorView()
                  : _buildMainContent(theme),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              'Bir Hata Oluştu',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() { _isLoading = true; _errorMessage = ''; });
                    _initializeData();
                  },
                  child: const Text('Tekrar Dene'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
                  onPressed: _showLocationDialog,
                  child: const Text('Konum Değiştir', style: TextStyle(color: Colors.white)),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(ThemeData theme) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.1),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mosque, size: 60, color: theme.colorScheme.primary),
                    const SizedBox(height: 8),
                    Text(
                      "Ezan Vakti",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                    ),
                  ],
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Ana Sayfa'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text("Kur'an-ı Kerim"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const QuranScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.format_list_numbered),
              title: const Text("Esma'ül Hüsna"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const EsmaulHusnaScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Dini Günler'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ReligiousDaysScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.map),
              title: const Text('Yakındaki Camiler'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NearbyMosquesScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyQuoteCard(ThemeData theme, String title, String content, String source) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.format_quote, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, height: 1.5),
          ),
          const SizedBox(height: 8),
          Text(
            source,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(ThemeData theme) {
    if (_prayerService == null) return const SizedBox.shrink();

    final times = _prayerService!.getTodayPrayerTimes();
    final nextPrayer = _prayerService!.getNextPrayer();
    final formattedDate = DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(DateTime.now());

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Column(
        children: [
        const SizedBox(height: 10),
        // Header Section
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _useGps ? Icons.gps_fixed : Icons.location_on, 
                color: Colors.white70, 
                size: 16
              ),
              const SizedBox(width: 8),
              Text(
                _locationDisplay,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formattedDate,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        if (_hijriDate != null)
          Text(
            _hijriDate.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        const SizedBox(height: 20),
        
        // Countdown Section
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
               BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
            border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
          ),
          child: Column(
            children: [
              Text(
                '${_prayerService!.getPrayerName(nextPrayer)} Vaktine Kalan Süre',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _formatDuration(_timeLeft),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        if (_dailyAyah != null && _dailySurah != null)
          _buildDailyQuoteCard(
            theme, 
            "Günün Ayeti", 
            _dailyAyah!.translation ?? _dailyAyah!.text, 
            "${_dailySurah!.name} Suresi, ${_dailyAyah!.numberInSurah}. Ayet"
          ),
          
        _buildDailyQuoteCard(theme, "Günün Hadisi", _dailyHadith, _dailyHadithSource),

        const SizedBox(height: 16),
        
        // Vakitler Listesi
        Container(
          padding: const EdgeInsets.only(top: 24, left: 16, right: 16, bottom: 32),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.95),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(40),
              topRight: Radius.circular(40),
            ),
          ),
          child: ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: times.length,
              itemBuilder: (context, index) {
                String key = times.keys.elementAt(index);
                String value = times.values.elementAt(index);
                String cleanKey = key.split(' ')[0]; // Extract Turkish name (e.g. İmsak)
                
                bool isNext = _prayerService!.getPrayerName(nextPrayer) == cleanKey;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    color: isNext 
                        ? theme.colorScheme.primary.withValues(alpha: 0.15) 
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isNext 
                          ? theme.colorScheme.primary.withValues(alpha: 0.5) 
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cleanKey,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
                          color: isNext ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
                          color: isNext ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
