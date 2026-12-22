# روژینو (com.roojino.app) — راهنمای ساخت

## FlutLab
1. پروژه‌ی Flutter بسازید و فایل‌های این زیپ را با همان مسیرها جایگزین کنید (`lib/`, `android/`, `assets/`, `pubspec.yaml`).
2. آیکون‌ها (`assets/icon/app_icon.png` و `android/app/src/main/res/mipmap-*/ic_launcher.png`) آماده‌اند؛ اجرای flutter_launcher_icons لازم نیست. برای آیکون دلخواه خودتان، فایل‌های بالا را با PNG جدید (۱۰۲۴×۱۰۲۴) جایگزین کنید.
3. Pub get را بزنید، سپس Build:
   - گوشی واقعی: android-arm64
   - شبیه‌ساز: android-x86 (x86_64)
   - ظاهر سریع: Web
4. APK را از دکمه‌ی دانلود بعد از Build بگیرید. بدون keystore با کلید debug امضا می‌شود (برای تست).

## اجرا روی کامپیوتر
```
flutter pub get
flutter run -d chrome
```

## Codemagic (AAB برای بازار)
1. پروژه را در یک ریپوی GitHub بگذارید (`codemagic.yaml` در ریشه).
2. در Codemagic: Add application ← ریپو ← workflow با نام `roojino-android-release`.
3. Teams ← Code signing identities ← Android keystores: keystore خودتان را با نام `roojino_keystore` آپلود کنید.
4. Start new build؛ در پایان فایل `.aab` را از Artifacts دانلود کنید.

## Firebase (اختیاری)
بدون `google-services.json` هم اپ ساخته می‌شود و قیمت‌ها با پولینگ ۱۵ ثانیه‌ای کار می‌کنند. برای پوش، فایل را در `android/app/` بگذارید.
