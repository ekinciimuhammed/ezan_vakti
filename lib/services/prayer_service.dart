import 'package:adhan/adhan.dart';
import 'package:intl/intl.dart';

class PrayerService {
  final Coordinates coordinates;
  late final CalculationParameters params;
  late final PrayerTimes prayerTimes;

  PrayerService(double latitude, double longitude)
      : coordinates = Coordinates(latitude, longitude) {
    // We can use a common parameter like Turkey (Diyanet) or Muslim World League
    // For general purpose, let's use Muslim World League as default, but you can change it to turkey.
    params = CalculationMethod.turkey.getParameters();
    // Use Turkey's calculation method since the user asked in Turkish.
    prayerTimes = PrayerTimes.today(coordinates, params);
  }

  /// Get the time for a specific prayer formatted as HH:mm
  String getFormattedTime(DateTime time) {
    return DateFormat.Hm().format(time); // HH:mm format
  }

  /// Get all prayer times for today (Map of strings for UI)
  Map<String, String> getTodayPrayerTimes() {
    return {
      'İmsak (Fajr)': getFormattedTime(prayerTimes.fajr),
      'Güneş (Sunrise)': getFormattedTime(prayerTimes.sunrise),
      'Öğle (Dhuhr)': getFormattedTime(prayerTimes.dhuhr),
      'İkindi (Asr)': getFormattedTime(prayerTimes.asr),
      'Akşam (Maghrib)': getFormattedTime(prayerTimes.maghrib),
      'Yatsı (Isha)': getFormattedTime(prayerTimes.isha),
    };
  }

  /// Get all prayer times for today
  Map<Prayer, DateTime> getTodayTimes() {
    return {
      Prayer.fajr: prayerTimes.fajr,
      Prayer.sunrise: prayerTimes.sunrise,
      Prayer.dhuhr: prayerTimes.dhuhr,
      Prayer.asr: prayerTimes.asr,
      Prayer.maghrib: prayerTimes.maghrib,
      Prayer.isha: prayerTimes.isha,
    };
  }

  /// Get all prayer times for tomorrow
  Map<Prayer, DateTime> getTomorrowTimes() {
    DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
    PrayerTimes tomorrowTimes = PrayerTimes(coordinates, DateComponents.from(tomorrow), params);
    return {
      Prayer.fajr: tomorrowTimes.fajr,
      Prayer.sunrise: tomorrowTimes.sunrise,
      Prayer.dhuhr: tomorrowTimes.dhuhr,
      Prayer.asr: tomorrowTimes.asr,
      Prayer.maghrib: tomorrowTimes.maghrib,
      Prayer.isha: tomorrowTimes.isha,
    };
  }

  /// Get the current next prayer
  Prayer getNextPrayer() {
    Prayer next = prayerTimes.nextPrayer();
    if (next == Prayer.none) {
      // If none, it means Isha has passed, so the next prayer is Fajr tomorrow
      return Prayer.fajr;
    }
    return next;
  }

  /// Get the time of the next prayer
  DateTime? getNextPrayerTime() {
    Prayer next = getNextPrayer();
    if (next == Prayer.fajr && prayerTimes.nextPrayer() == Prayer.none) {
      // It's after Isha, so we need tomorrow's Fajr
      DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
      PrayerTimes tomorrowTimes = PrayerTimes(coordinates, DateComponents.from(tomorrow), params);
      return tomorrowTimes.fajr;
    }
    return prayerTimes.timeForPrayer(next);
  }

  /// Returns the name of the prayer based on the enum
  String getPrayerName(Prayer prayer) {
    if (prayerTimes.nextPrayer() == Prayer.none && prayer == Prayer.fajr) {
      return 'Yarının İmsak';
    }
    
    switch (prayer) {
      case Prayer.fajr:
        return 'İmsak';
      case Prayer.sunrise:
        return 'Güneş';
      case Prayer.dhuhr:
        return 'Öğle';
      case Prayer.asr:
        return 'İkindi';
      case Prayer.maghrib:
        return 'Akşam';
      case Prayer.isha:
        return 'Yatsı';
      case Prayer.none:
        return 'Bilinmiyor';
    }
  }
}
