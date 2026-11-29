# كورة الراس: أبطال مصر (Kora El Ras)

لعبة كورة 1 ضد 1 براس كبيرة — ماتشات 90 ثانية، شخصيات مصرية أصلية،
قوى خارقة، ليجات، متجر، ولعب مع صاحبك أونلاين أو شبكة محلية أو بلوتوث.

A big-head 1v1 soccer game: 90-second matches, original Egyptian-themed
characters, superpowers, leagues, shop, and friend play via online server,
local network, or Bluetooth/Nearby.

> Inspired by the *mechanics* of the big-head soccer genre only. All
> characters, names, art and text are original. Character sprites are
> Kenney "Toon Characters 1" (CC0) + our recolored variants — see CREDITS.md.

## المميزات / Features

- تسجيل دخول وحساب جديد وضيف، والجلسة بتفضل محفوظة (Login/Register/Guest, persistent session)
- 10 شخصيات تشتريها وتطورها، ببطاقات وقدرات وندرة (10 buyable/upgradeable characters)
- متجر: إكسسوارات بتأثر على القدرات، باكات كروت، عملات وجواهر (Shop, accessories, card packs)
- 8 قوى خارقة قابلة للتطوير (8 upgradeable superpowers)
- أوضاع: سريع، كارير، كأس مصر، ضربات جزاء، تدريب (Quick / Career / Cup / Penalty / Training)
- ليجات برونز→ماسي، 3 ملاعب، مهام يومية، هدية يومية (Leagues, stadiums, daily missions)
- إعلانات AdMob (Banner / Interstitial / Rewarded) بـ Test IDs
- لعب مع صاحبك: شبكة محلية WiFi، أونلاين بسيرفر، بلوتوث (Nearby Connections)

## البناء / Build

```bash
flutter pub get
flutter run            # تشغيل على جهاز/محاكي
flutter build apk --release
```

GitHub Actions بيبني APK تلقائيا مع كل push على `main`
(`.github/workflows/build-apk.yml`) ويرفعه كـ Artifact باسم `kora-el-ras-apk`.

ملحوظة: الصور والملفات الثنائية (شخصيات، أيقونات، Gradle wrapper) محفوظة
مضغوطة ومشفرة Base64 في `tool/assets.tar.gz.b64`، وخطوة في الـ workflow
بتفكها قبل البناء. لو هتبني محليا من نسخة GitHub، فكها الأول:
`base64 -d tool/assets.tar.gz.b64 | tar -xzf -`

## الإعلانات / AdMob

اللعبة شغالة بـ **Google Test Ad IDs** عشان التجربة. عشان تكسب فلوس لازم
تستبدلها بمعرفات AdMob بتاعتك:

1. اعمل حساب على https://admob.google.com واعمل تطبيق ووحدات إعلانية
   (Banner / Interstitial / Rewarded).
2. استبدل الـ App ID في `android/app/src/main/AndroidManifest.xml`
   (`ca-app-pub-3940256099942544~3347511713`).
3. استبدل وحدات الإعلان في `lib/ads.dart` (`bannerId`, `interstitialId`, `rewardedId`).

## الأونلاين / Online server

السيرفر ملف Dart واحد من غير باكدجات:

```bash
dart run server/main.dart        # بيشتغل على بورت 8765
dart run server/main.dart 9000   # بورت مختلف
```

ارفع السيرفر على أي استضافة (VPS أو Render/Railway بصورة Dart) وحط رابطه
في اللعبة من **الإعدادات ← رابط سيرفر الأونلاين** بصيغة `ws://العنوان:8765`
(أو `wss://` لو ورا HTTPS). السيرفر بيجمع أول لاعبين يتصلوا في ماتش واحد:
الأول هو المضيف (بيحسب الفيزياء) والتاني ضيف.

## الشبكة المحلية / LAN

1. المضيف: **العب مع صاحبك ← اعمل غرفة** — هيظهر عنوان IP وكود غرفة.
2. الضيف: على نفس الواي فاي، اكتب عنوان المضيف ودوس **ادخل غرفة صاحبك**.

## البلوتوث / Bluetooth (Nearby)

أندرويد بس. المضيف يدوس **خلي صاحبك يلاقيني**، والضيف يدوس **دور على
صحابي** ويختار المضيف. اللعبة هتطلب أذونات الموقع والبلوتوث أول مرة.

## البنية / Structure

- `lib/main.dart` — نقطة البداية
- `lib/models.dart` — بيانات الشخصيات/الإكسسوارات/القوى/الملاعب
- `lib/characters.dart` — رسم الشخصيات (Sprites + Fallback painter)
- `lib/store.dart` — الحسابات والحفظ والتقدم
- `lib/game_screen.dart` — محرك الماتش والفيزياء وضربات الجزاء
- `lib/screens.dart` — القوائم: دخول، رئيسية، شخصيات، متجر، قوى، ليجا، مهام، إعدادات، لعب مع صاحبك
- `lib/net.dart` — شبكة محلية + أونلاين + بلوتوث
- `lib/ads.dart` — إعلانات AdMob
- `server/main.dart` — سيرفر الأونلاين
- `assets/characters/` — سبرايتات Kenney CC0 + نسخ ملونة بتاعتنا
