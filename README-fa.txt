1) flutter create --org com.roojino --project-name roojino_app --platforms android roojino_app_tmp
2) محتوای این پوشه (lib, assets, pubspec.yaml, analysis_options.yaml, android/app/build.gradle, android/app/src/main/AndroidManifest.xml) را روی پروژه‌ی ساخته‌شده کپی کنید.
3) flutter pub get && flutter analyze && flutter run

iOS (روی مک):
- پوشه ios/ با Bundle ID برابر com.roojino.app اضافه شده است (iOS 12+، بدون RunnerTests).
- بعد از flutter pub get: cd ios && pod install
- در Xcode فایل ios/Runner.xcworkspace را باز کنید و در Signing & Capabilities تیم خودتان (Team) را انتخاب کنید.
- اگر flutter create روی پروژه اجرا کردید و ios/ را بازنویسی کرد، Bundle ID را دوباره com.roojino.app بگذارید.

--- نسخه v2 ---
شامل: منبع تسنیم (روشن/خاموش در /admin/sources)، برچسب «منبع» زیر هر نماد در سایت و اپ، و گزینه «پرداخت بازار» در منوی مدیریت.
بعد از آپلود سایت: /admin/cache (views + bootstrap + opcache) و یک بار «اجرا» در /admin/sources.
