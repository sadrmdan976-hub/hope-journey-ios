# Firebase / FCM — تجهيز لاحق

## الحالة الآن

- التطبيق يستخدم **إشعارات محلية** عبر `flutter_local_notifications`.
- يفحص التطبيق أثناء عمله `GET /api/chat/state` و`GET /api/notifications` كل فترة، ويعرض إشعارًا محليًا عند وصول رسالة من الإدارة أو إشعار جديد.
- **لا يوجد** في `server.py` حاليًا endpoint لتسجيل توكن FCM. لا تستخدم endpoint وهميًا؛ يجب إضافته لاحقًا في الخادم.
- كود FCM موجود معطّلًا في `lib/services/fcm_service.dart`، والاعتماديات غير مضافة حتى لا يتعطل بناء APK.

## ما تحتاجه لإشعارات الخلفية (Push)

### 1) مشروع Firebase

1. أنشئ مشروعًا في Firebase Console.
2. أضف تطبيق أندرويد بالمعرّف `com.hopejourney.app`.
3. نزّل `google-services.json` وضعه في `android/app/google-services.json`.
4. أضف تطبيق iOS بالمعرّف `com.hopejourney.app`، ونزّل `GoogleService-Info.plist` إلى `ios/Runner/`.
5. فعّل Cloud Messaging، ولآيفون ارفع APNs Key في Firebase.

### 2) اعتماديات Flutter

في `pubspec.yaml` أضف:

```yaml
dependencies:
  firebase_core: ^<أحدث إصدار متوافق مع Flutter 3.50>
  firebase_messaging: ^<أحدث إصدار متوافق>
```

ثم:

```bash
flutter pub get
```

### 3) إعدادات أندرويد

- أضف plugin `com.google.gms.google-services` في Gradle (المستوى المناسب حسب إصدار AGP).
- أضف قناة إشعارات `hope_chat` (موجودة بالفعل في `NotificationService`).
- فعّل الكود المعلّق في `lib/services/fcm_service.dart` داخل `main()`.
- صلاحية `POST_NOTIFICATIONS` موجودة في المانيفست.

### 4) إعدادات iOS

- أضف `GoogleService-Info.plist` إلى `ios/Runner/`.
- فعّل Capability: Push Notifications، وBackground Modes > Remote notifications.
- ارفع APNs Authentication Key في Firebase.
- إشعارات الخلفية تحتاج بناء IPA على ماك/CI؛ راجع `IOS_BUILD_AR.md`.

### 5) الخادم (مطلوب قبل الإرسال الحقيقي)

يجب إضافة endpoint جديد إلى `server.py` مثل:

```text
POST /api/patient/push-token
Body: { "token": "...", "platform": "android|ios" }
```

ويُخزّن التوكن مرتبطًا بالمريض، ثم يرسل الخادم عبر **Firebase Admin SDK / FCM HTTP v1** عند `notify_patient`. هذا الجزء غير منفّذ هنا لأن الخادم الحالي لا يملكه، والمطلوب عدم اختراع endpoints.

### 6) ملاحظة أمنية

- لا تضع مفاتيح FCM أو Service Account داخل تطبيق الهاتف.
- استخدم Service Account على الخادم فقط.
- `google-services.json` ليس سرًا لكنه يحدد المشروع؛ لا تخلط بين مشاريع Firebase.
