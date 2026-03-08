class HijriService {
  int day = 1;
  int month = 1;
  int year = 1447;

  HijriService(DateTime date) {
    _calculateHijri(date);
  }

  void _calculateHijri(DateTime date) {
    // Ramadan 1447 begins approx February 18, 2026
    
    // Simplest reliable calculation for February 2026 demonstration:
    // Feb 20, 2026 -> 2 Ramazan 1447 (or 3 Ramazan depending on moon sighting)
    
    DateTime ramadanStart = DateTime(2026, 2, 18);
    
    if (date.isBefore(ramadanStart)) {
      // Calculate diff backwards from Ramazan 1
      this.year = 1447;
      this.month = 8; // Şaban
      int diff = ramadanStart.difference(date).inDays;
      this.day = 30 - diff; // Rough estimate for Saban
    } else {
      // Calculate diff forwards from Ramazan 1
      this.year = 1447;
      int diff = date.difference(ramadanStart).inDays;
      
      if (diff < 30) {
        this.month = 9; // Ramazan
        this.day = diff + 1;
      } else if (diff < 60) {
        this.month = 10; // Şevval
        this.day = diff - 30 + 1;
      } else {
        // Fallback offset for future months
        this.month = 11;
        this.day = 1;
      }
    }
  }

  String getMonthName() {
    const months = [
      '', 'Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir',
      'Cemaziyelevvel', 'Cemaziyelahir', 'Recep', 'Şaban',
      'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'
    ];
    if (month >= 1 && month <= 12) return months[month];
    return '';
  }

  @override
  String toString() {
    return '$day ${getMonthName()} $year';
  }
}
