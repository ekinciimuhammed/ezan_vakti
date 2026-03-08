import 'package:flutter/material.dart';
import '../models/quran.dart';
import '../services/data_service.dart';
import 'surah_detail_screen.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({Key? key}) : super(key: key);

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  late Future<List<Surah>> _quranFuture;

  @override
  void initState() {
    super.initState();
    _quranFuture = DataService.loadQuran();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kur'an-ı Kerim"),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Surah>>(
        future: _quranFuture,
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

          final surahs = snapshot.data!;
          return ListView.separated(
            itemCount: surahs.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final surah = surahs[index];
              return ListTile(
                leading: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.star_border_outlined,
                      size: 40,
                      color: Theme.of(context).primaryColor.withOpacity(0.5),
                    ),
                    Text(
                      surah.number.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                title: Text(
                  surah.englishName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  "${surah.englishNameTranslation} • ${surah.ayahs.length} Ayet",
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  surah.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontFamily: 'Amiri', // Optional
                  ),
                  textDirection: TextDirection.rtl,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SurahDetailScreen(surah: surah),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
