import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/esmaul_husna.dart';
import '../models/religious_day.dart';
import '../models/quran.dart';

class DataService {
  static Future<List<EsmaulHusna>> loadEsmaulHusna() async {
    final String response = await rootBundle.loadString('assets/json/esmaul_husna.json');
    final List<dynamic> data = json.decode(response);
    return data.map((json) => EsmaulHusna.fromJson(json)).toList();
  }

  static Future<List<ReligiousDay>> loadReligiousDays() async {
    final String response = await rootBundle.loadString('assets/json/religious_days.json');
    final List<dynamic> data = json.decode(response);
    return data.map((json) => ReligiousDay.fromJson(json)).toList();
  }

  static Future<List<Surah>> loadQuran() async {
    // 1. Load Arabic text
    final String arResponse = await rootBundle.loadString('assets/json/quran_ar.json');
    final Map<String, dynamic> arData = json.decode(arResponse);
    final List<dynamic> arSurahs = arData['data']['surahs'];

    // 2. Load Turkish text
    final String trResponse = await rootBundle.loadString('assets/json/quran_tr.json');
    final Map<String, dynamic> trData = json.decode(trResponse);
    final List<dynamic> trSurahs = trData['data']['surahs'];

    // 3. Combine them
    List<Surah> surahs = [];
    for (int i = 0; i < arSurahs.length; i++) {
        Surah surah = Surah.fromJson(arSurahs[i]);
        
        // Match translations
        for (int j = 0; j < surah.ayahs.length; j++) {
            // Check if Turkish translation array matches length
            if (trSurahs[i]['ayahs'] != null && j < trSurahs[i]['ayahs'].length) {
                surah.ayahs[j].translation = trSurahs[i]['ayahs'][j]['text'];
            }
        }
        surahs.add(surah);
    }
    
    return surahs;
  }

  static Future<List<dynamic>> loadCities() async {
    final String response = await rootBundle.loadString('assets/json/turkiye_iller_ilceler.json');
    return json.decode(response);
  }
}
