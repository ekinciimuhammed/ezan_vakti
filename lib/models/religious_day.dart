class ReligiousDay {
  final int id;
  final String name;
  final DateTime date;

  ReligiousDay({
    required this.id,
    required this.name,
    required this.date,
  });

  factory ReligiousDay.fromJson(Map<String, dynamic> json) {
    return ReligiousDay(
      id: json['id'] as int,
      name: json['name'] as String,
      date: DateTime.parse(json['date']),
    );
  }
}
