# AQWAA Academy

واجهة Flutter تعليمية بالعربية والإنجليزية للطالب وولي الأمر والمعلم والإدارة. تشمل إدارة الكورسات والدروس والاختبارات ومتابعة الواجبات والدرجات.

## تشغيل النسخة العامة

تستخدم هذه النسخة بيانات تجريبية محلية. عناوين الخدمة الفعلية ومساراتها وإعدادات تسجيل الدخول الخاصة غير منشورة. تستخدم اختبارات الواجهة مسارات افتراضية. استخدم بيانات وهمية فقط.

```sh
flutter pub get
flutter gen-l10n
flutter run -d chrome
```

## الاختبارات

```sh
flutter test
```

The public Flutter build runs with local demo data. Network fixtures use synthetic paths for UI tests. This repository contains no backend deployment or live sign-in configuration.
