class Ayah {
  final int number; // Global verse number
  final String text;
  final int numberInSurah;
  final int juz;
  final int page;
  String? translation; // Populated later by combining datasets

  Ayah({
    required this.number,
    required this.text,
    required this.numberInSurah,
    required this.juz,
    required this.page,
    this.translation,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      number: json['number'] as int,
      text: json['text'] as String,
      numberInSurah: json['numberInSurah'] as int,
      juz: json['juz'] as int,
      page: json['page'] as int,
    );
  }
}

class Surah {
  final int number;
  final String name; // Arabic name
  final String englishName;
  final String englishNameTranslation;
  final String revelationType;
  final List<Ayah> ayahs;

  Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishNameTranslation,
    required this.revelationType,
    required this.ayahs,
  });

  factory Surah.fromJson(Map<String, dynamic> json) {
    final List<dynamic> ayahsJson = json['ayahs'] ?? [];
    List<Ayah> parsedAyahs = ayahsJson.map((e) => Ayah.fromJson(e)).toList();

    return Surah(
      number: json['number'] as int,
      name: json['name'] as String,
      englishName: json['englishName'] as String,
      englishNameTranslation: json['englishNameTranslation'] as String,
      revelationType: json['revelationType'] as String,
      ayahs: parsedAyahs,
    );
  }
}
