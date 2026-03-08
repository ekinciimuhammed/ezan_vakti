import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/religious_day.dart';
import '../services/data_service.dart';

class ReligiousDaysScreen extends StatefulWidget {
  const ReligiousDaysScreen({Key? key}) : super(key: key);

  @override
  State<ReligiousDaysScreen> createState() => _ReligiousDaysScreenState();
}

class _ReligiousDaysScreenState extends State<ReligiousDaysScreen> {
  late Future<List<ReligiousDay>> _religiousDaysFuture;

  @override
  void initState() {
    super.initState();
    _religiousDaysFuture = DataService.loadReligiousDays();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dini Günler"),
        centerTitle: true,
      ),
      body: FutureBuilder<List<ReligiousDay>>(
        future: _religiousDaysFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Hata oluştu: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Veri bulunamadı.'));
          }

          final list = snapshot.data!;
          final now = DateTime.now();

          // Find the next upcoming religious day
          ReligiousDay? nextDay;
          for (var day in list) {
            if (day.date.isAfter(now) || day.date.isAtSameMomentAs(now)) {
              if (nextDay == null || day.date.isBefore(nextDay.date)) {
                nextDay = day;
              }
            }
          }

          return Column(
            children: [
              if (nextDay != null) _buildCountdownCard(nextDay, now),
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final day = list[index];
                    final isPast = day.date.isBefore(now) &&
                        !day.date.isAtSameMomentAs(now);

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isPast
                            ? Colors.grey.shade300
                            : Theme.of(context).primaryColor,
                        child: Icon(
                          Icons.event,
                          color: isPast ? Colors.grey : Colors.white,
                        ),
                      ),
                      title: Text(
                        day.name,
                        style: TextStyle(
                          fontWeight:
                              isPast ? FontWeight.normal : FontWeight.bold,
                          color: isPast ? Colors.grey : Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        DateFormat('dd MMMM yyyy', 'tr_TR').format(day.date),
                        style: TextStyle(
                          color: isPast ? Colors.grey : Colors.black54,
                        ),
                      ),
                      trailing: isPast
                          ? const Text("Geçti",
                              style: TextStyle(color: Colors.grey))
                          : Text(
                              "${day.date.difference(now).inDays} gün kaldı",
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCountdownCard(ReligiousDay day, DateTime now) {
    final difference = day.date.difference(now);
    final days = difference.inDays;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Yaklaşan Dini Gün",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            day.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTimeBox(days.toString(), "Gün"),
              const SizedBox(width: 16),
              const Text("kaldı",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBox(String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    );
  }
}
