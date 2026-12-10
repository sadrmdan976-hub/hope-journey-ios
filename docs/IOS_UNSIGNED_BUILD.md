# بناء IPA غير موقّع — HOPE JOURNEY 1.5

## ماذا ينتج؟

ملف `HOPE-JOURNEY-1.5-unsigned.ipa` يحتوي `Payload/Runner.app`، بُني بـ`flutter build ios --release --no-codesign` على ماك (أو ماك سحابي)، **بدون أي شهادة Apple أو Provisioning Profile أو حساب مطوّر مدفوع**.

## قبل أن تبدأ: ماذا يعني "غير موقّع"؟

- لا يُثبَّت بالنقر المزدوج، ولا يُقبل في App Store.
- للتثبيت على آيفون عادي تحتاج أداة إعادة توقيع جانبي مثل Sideloadly أو AltStore؛ هذه الأدوات قد تطلب **Apple ID مجانيًا** خاصًا بك، وقد تنتهي صلاحية التثبيت بعد 7 أيام (قيد أدوات التوقيع المجاني، وليس قيد الملف نفسه).
- على جهاز Jailbroken أو لأغراض البحث والاختبار يمكن تثبيته مباشرة.
- لاحقًا، عند الحصول على شهادة توزيع، يمكن توقيع نفس التطبيق دون تغيير الكود.

## ما تحتاجه

1. حساب مجاني على [Codemagic](https://codemagic.io) أو GitHub.
2. رفع مجلد `mobile_flutter` إلى مستودع GitHub (أو GitLab/Bitbucket مع Codemagic).
3. لا تحتاج حساب Apple Developer، ولا شهادة، ولا بروفايل.

## الطريقة الأولى: Codemagic (أسهل)

1. ارفع المشروع إلى مستودع.
2. في Codemagic: **Add application** واختر المستودع، ونوع المشروع Flutter.
3. الملف `codemagic.yaml` موجود في جذر المشروع، وفيه Workflow باسم **HOPE JOURNEY — iOS unsigned IPA**.
4. شغّل الـWorkflow (زر Start build).
5. بعد النجاح نزّل الـArtifact باسم `HOPE-JOURNEY-1.5-unsigned.ipa`.

المدة المتوقعة: **10–20 دقيقة** للبناء الأول (أقل لاحقًا مع الكاش). الخطة الفردية المجانية تمنح **500 دقيقة macOS M2 شهريًا**؛ بناء واحد يستهلك من هذه الدقائق فقط بمقدار مدة التشغيل.

## الطريقة الثانية: GitHub Actions

1. ارفع المشروع إلى GitHub (المستودع يمكن أن يكون عامًا أو خاصًا).
2. افتح تبويب **Actions** واختر **iOS unsigned IPA**.
3. اضغط **Run workflow** ثم شغّل الفرع المطلوب.
4. بعد انتهاء التشغيل نزّل الـArtifact `HOPE-JOURNEY-ios-unsigned-<رقم>` وفيه ملف الـIPA.

المدة المتوقعة: **10–20 دقيقة**. في المستودعات العامة استهلاك Actions مجاني؛ وفي الخاصة تحصل على 2000 دقيقة شهريًا، لكن macOS يُحتسب بمعامل ×10 (أي ما يعادل نحو **200 دقيقة ماك** شهريًا).

## ما يفعله البناء بالتفصيل

1. `flutter pub get` ثم `flutter analyze` و`flutter test`.
2. `flutter build ios --release --no-codesign --build-name=1.5 --build-number=<رقم>`.
3. نسخ `build/ios/iphoneos/Runner.app` إلى `Payload/`.
4. ضغط المجلد: `zip -qry HOPE-JOURNEY-1.5-unsigned.ipa Payload`.
5. رفع الـIPA كـArtifact قابل للتنزيل.

## ملاحظات

- لا توجد أي خطوات توقيع أو شهادات أو Provisioning في الملفين `codemagic.yaml` و`.github/workflows/ios.yml`.
- لا يمكن تنفيذ هذا البناء على ويندوز؛ يحتاج Xcode على macOS.
- الملف الناتج غير موقّع، فلا ترفعه إلى App Store ولا توزّعه كتطبيق مؤسسي.
