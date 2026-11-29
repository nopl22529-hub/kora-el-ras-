import 'package:flutter/material.dart';
import 'ads.dart';
import 'characters.dart';
import 'screens.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdsService.init();
  final store = GameStore();
  await store.init();
  SpriteCache.preloadAll();
  runApp(KoraApp(store: store));
}

class KoraApp extends StatelessWidget {
  final GameStore store;
  const KoraApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isAr = store.lang == 'ar';
        return MaterialApp(
          title: 'كورة الراس: أبطال مصر',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0), brightness: Brightness.light),
            useMaterial3: true,
          ),
          builder: (context, child) => Directionality(
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: SplashScreen(store: store),
        );
      },
    );
  }
}
