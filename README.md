# رحلة أمل — تطبيق المريض (Flutter)

تطبيق أصلي واحد لـ Android وiOS (بدون WebView)، الإصدار 1.5.0 (Android versionName 1.5، versionCode 7).

## التشغيل

```bash
flutter pub get
flutter test
flutter analyze
flutter run
```

## الشاشات المتوفرة

- تسجيل الدخول وحفظ الجلسة، مع إعداد عنوان الخادم أو الرابط الثابت.
- الرئيسية: بيانات حقيقية من `/api/requests` و`/api/patient/case`.
- المستندات: كاميرا الجهاز، معاينة، اختيار النوع، رفع إلى `/api/documents/upload` (JPEG، حد 8 م.ب).
- الدردشة: `/api/chat/messages` و`/api/chat/send` و`/api/chat/read`، تحديث كل 4 ثوانٍ أثناء فتح الشاشة.
- حسابي: تعديل الاسم/المدينة/الصفة عبر `/api/patient/profile`، حالة الإشعارات، عنوان المنصة، تسجيل الخروج.
- إشعارات محلية: `flutter_local_notifications` أثناء عمل التطبيق، اعتمادًا على `/api/chat/state` و`/api/notifications` كل 25 ثانية.

الجلسة تُحفظ بكوكي `hope_patient_session`، وكل طلب تعديل يرسل `X-CSRF-Token` القادم من الخادم. لا توجد endpoints مُختلقة.

## بناء Android الموقّع

ملف التوقيع محلي وغير مرفوع:

`android/key.properties` (مستبعد من Git) يشير إلى `C:/HOPE-JOURNEY/build/apk/keystore.jks` بالمفتاح `hope`.

```bash
flutter build apk --release
# الناتج: build/app/outputs/flutter-apk/app-release.apk
```

يتطلب Android SDK بمنصة 37 وأدوات بناء 37 وJDK 21. السبب أن `flutter_local_notifications` 23 يفرض `compileSdk 37`، وlint في AGP 9.3 يحتاج JDK 21 (يفشل على JDK 17 بـ `NoSuchMethodError: List.removeLast`). إذا كان `JAVA_HOME` مضبوطًا على 17، صدّر مسار JDK 21 قبل البناء:

```bash
export JAVA_HOME='C:\path\to\jdk-21'
flutter build apk --release
```

## iOS

لا يمكن بناء IPA على Windows. المشروع يحتوي:

- `codemagic.yaml` لبناء `flutter build ipa` على macOS مع توقيع App Store.
- `.github/workflows/ios.yml` كبديل على GitHub Actions.
- `ios/Runner/Info.plist` بأوصاف الكاميرا والصور والشبكة المحلية.
- `ios/Podfile` مع تفعيل `PERMISSION_CAMERA` لـ permission_handler.

راجع `docs/IOS_BUILD_AR.md` للتفاصيل والحساب/الشهادة المطلوبة.

## Firebase / الإشعارات الخلفية

معطّلة في 1.5. راجع `docs/FIREBASE_SETUP.md`. لكي تعمل خلفيًا يلزم إضافة endpoint لحفظ رمز الجهاز في `server.py`، وهذا غير موجود حاليًا ولم يُخترع.

## ملاحظة أمان

`android:usesCleartextTraffic="true"` مطلوب للاتصال بخادم محلي عبر HTTP أثناء التجربة. الإنتاج يستخدم HTTPS عبر الرابط الثابت.
