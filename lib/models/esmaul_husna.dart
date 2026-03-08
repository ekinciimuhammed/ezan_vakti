class EsmaulHusna {
  final int id;
  final String name;
  final String nameAr;
  final String meaning;
  final int zikrCount;

  EsmaulHusna({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.meaning,
    required this.zikrCount,
  });

  factory EsmaulHusna.fromJson(Map<String, dynamic> json) {
    return EsmaulHusna(
      id: json['id'] as int,
      name: json['name'] as String,
      nameAr: json['name_ar'] as String,
      meaning: json['meaning'] as String,
      zikrCount: json['zikr_count'] as int,
    );
  }
}
