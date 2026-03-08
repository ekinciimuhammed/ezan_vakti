#!/bin/bash

# Proje dizinine git
cd "/Users/muhammedekinci/Desktop/ezan_vakti"

echo "🚀 Uygulama ikonu güncelleniyor..."
flutter pub run flutter_launcher_icons

echo "📦 APK oluşturuluyor..."
flutter build apk --release

if [ $? -eq 0 ]; then
    echo "✅ APK başarıyla oluşturuldu!"
    echo "📂 Masaüstüne kopyalanıyor..."
    cp build/app/outputs/flutter-apk/app-release.apk ~/Desktop/ezan_vakti.apk
    echo "🎉 İşlem tamam! APK masaüstünde: ezan_vakti.apk"
else
    echo "❌ Hata: APK oluşturulamadı."
    exit 1
fi
