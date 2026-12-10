# بناء IPA لآيفون — HOPE JOURNEY

> للبناء **غير الموقّع** بدون حساب Apple أو شهادة، راجع [IOS_UNSIGNED_BUILD.md](IOS_UNSIGNED_BUILD.md). هذا الملف يشرح التوقيع الكامل للنشر.

## الخلاصة

لا يمكن بناء ملف `.ipa` صالح وموقّع على ويندوز. أدوات مثل **xcross** ليست بديلًا حقيقيًا: آبل تشترط macOS + Xcode + شهادة توقيع وبروفايل توفير (Provisioning Profile). هذا المشروع يحتوي مجلد `ios/` كاملًا، لكن التحويل إلى IPA يتم على **ماك** أو **ماك سحابي** (Codemagic أو GitHub Actions).

الأمر المعتمد في الـCI هو:

```bash
flutter build ipa --release --build-name=1.5 --build-number=<رقم> --export-method app-store
```

## ما الموجود في المشروع

- `ios/Runner/Info.plist` مع أوصاف الكاميرا والصور والشبكة المحلية؛ إذن الإشعارات يطلبه النظام وقت التشغيل (لا يحتاج وصفًا في Info.plist).
- `ios/Podfile` يفعّل `PERMISSION_CAMERA=1` الضروري لمكتبة permission_handler.
- Bundle ID: `com.hopejourney.app` (نفس معرّف تطبيق أندرويد).
- `codemagic.yaml`: Workflow جاهز على mac_mini_m2.
- `.github/workflows/ios.yml`: Workflow جاهز على `macos-15` مع استيراد شهادة وبروفايل.
- الكود نفسه (Flutter) يعمل على أندرويد وآيفون من نفس `lib/`.

## ما يحتاجه المستخدم قبل أول بناء

1. **حساب Apple Developer Program** مدفوع (99 دولارًا/سنة)، وتفعيل App ID بالمعرّف `com.hopejourney.app`.
2. **شهادة توزيع Apple Distribution** (`.p12`) وكلمة مرورها.
3. **Provisioning Profile** من نوع App Store لهذا الـBundle ID.
4. أو بدلًا من الشهادة اليدوية: **App Store Connect API Key** (Issuer ID + Key ID + ملف `.p8`) مع Codemagic أو Xcode automatic signing.
5. (اختياري) بريد لاستلام إشعار البناء: إشعارات البريد معطّلة افتراضيًا في `codemagic.yaml`؛ إن أردتها أضف بريدك وافتح كتلة `publishing`.

## Codemagic (الأسهل)

1. ارفع المشروع إلى GitHub/GitLab/Bitbucket.
2. أنشئ تطبيقًا في Codemagic واختر المستودع.
3. أضف تكامل **App Store Connect** باسم `HopeJourneyASC` (أو غيّر الاسم في `codemagic.yaml`).
4. أضف شهادة التوزيع والبروفايل من تبويب Code signing، أو اترك التكامل ينشئهما.
5. شغّل Workflow باسم `HOPE JOURNEY — iOS IPA`.
6. نزّل الـIPA من `build/ios/ipa/` في Artifacts.

## GitHub Actions

أضف الأسرار التالية في المستودع:

- `APPLE_CERTIFICATE_BASE64` — ملف `.p12` بترميز base64.
- `APPLE_CERTIFICATE_PASSWORD` — كلمة مرور `.p12`.
- `APPLE_PROVISIONING_PROFILE_BASE64` — ملف `.mobileprovision` بترميز base64.
- `KEYCHAIN_PASSWORD` — كلمة عشوائية لسلسلة المفاتيح المؤقتة.

ثم شغّل Workflow **iOS IPA** يدويًا من تبويب Actions، ونزّل الـIPA من Artifacts.

## ملاحظات مهمة

- **لا تحاول تثبيت Xcode أو أدوات iOS على ويندوز**، ولا تبنِ IPA محليًا. الناتج المحلي الوحيد المتحقق هو APK أندرويد.
- التوقيع مرتبط بـBundle ID؛ إذا غيّرت `com.hopejourney.app` يجب تحديث App ID والبروفايل في Apple Developer وكل ملفات الـCI.
- إشعارات iOS المحلية تعمل بعد موافقة المستخدم. إشعارات الخلفية (Push) تحتاج FCM/APNs كما في `FIREBASE_SETUP.md`.
- لاحقًا عند إضافة Firebase: أضف `GoogleService-Info.plist` إلى `ios/Runner/` وفعّل Push Notifications وBackground Modes في Xcode.
