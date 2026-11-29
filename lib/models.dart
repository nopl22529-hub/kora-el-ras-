import 'package:flutter/material.dart';

/// Original character definition (all designs are original, Egyptian-themed).
class CharacterDef {
  final String id;
  final String nameAr;
  final String nameEn;
  final String number;
  final String rarity; // Common / Rare / Epic / Legendary
  final Color rarityColor;
  final int costCoins;
  final int costGems;
  final Color skin;
  final Color skin2;
  final Color hair;
  final String style; // spiky, pharaoh, curly, ponytail, wrap, afro, robot, crown, mohawk, cap
  final Color shirt;
  final Color shirt2;
  final Color shorts;
  final Color shoe;
  final Color accent;
  final int speedStat; // 40-99
  final int jumpStat;
  final int shotStat;
  final int sizeStat;

  const CharacterDef({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.number,
    required this.rarity,
    required this.rarityColor,
    required this.costCoins,
    required this.costGems,
    required this.skin,
    required this.skin2,
    required this.hair,
    required this.style,
    required this.shirt,
    required this.shirt2,
    required this.shorts,
    required this.shoe,
    required this.accent,
    required this.speedStat,
    required this.jumpStat,
    required this.shotStat,
    required this.sizeStat,
  });

  double get speedPx => 200 + (speedStat - 40) * 2.6; // px/sec
  double get jumpVel => 640 + (jumpStat - 40) * 3.2;
  double get shotPower => 0.75 + (shotStat - 40) * 0.011;
  double get headRadius => 30 + (sizeStat - 40) * 0.12;
}

const List<CharacterDef> kCharacters = [
  CharacterDef(
    id: 'mina', nameAr: 'كابتن مينا', nameEn: 'Captain Mina', number: '10',
    rarity: 'Common', rarityColor: Color(0xFF78909C), costCoins: 0, costGems: 0,
    skin: Color(0xFFF6C48F), skin2: Color(0xFFE0A061), hair: Color(0xFF3B2314), style: 'spiky',
    shirt: Color(0xFFD32F2F), shirt2: Colors.white, shorts: Colors.white,
    shoe: Color(0xFF212121), accent: Color(0xFFFFD54F),
    speedStat: 62, jumpStat: 62, shotStat: 62, sizeStat: 60,
  ),
  CharacterDef(
    id: 'pharaoh', nameAr: 'الفرعون', nameEn: 'The Pharaoh', number: '7',
    rarity: 'Rare', rarityColor: Color(0xFF1E88E5), costCoins: 0, costGems: 0,
    skin: Color(0xFFD99A5B), skin2: Color(0xFFB57A3E), hair: Color(0xFF111111), style: 'pharaoh',
    shirt: Color(0xFFF9A825), shirt2: Color(0xFF1565C0), shorts: Color(0xFF1565C0),
    shoe: Color(0xFF5D4037), accent: Color(0xFFFFD54F),
    speedStat: 55, jumpStat: 58, shotStat: 82, sizeStat: 66,
  ),
  CharacterDef(
    id: 'alex', nameAr: 'الإسكندراني', nameEn: 'The Alexandrian', number: '11',
    rarity: 'Rare', rarityColor: Color(0xFF1E88E5), costCoins: 0, costGems: 0,
    skin: Color(0xFFFFD7A8), skin2: Color(0xFFEAB078), hair: Color(0xFF6D3B1F), style: 'curly',
    shirt: Color(0xFF1E88E5), shirt2: Colors.white, shorts: Color(0xFF0D47A1),
    shoe: Colors.white, accent: Color(0xFF1E88E5),
    speedStat: 84, jumpStat: 78, shotStat: 55, sizeStat: 56,
  ),
  CharacterDef(
    id: 'bent', nameAr: 'بنت البلد', nameEn: 'Bent El Balad', number: '9',
    rarity: 'Rare', rarityColor: Color(0xFF1E88E5), costCoins: 400, costGems: 0,
    skin: Color(0xFFF9CFA5), skin2: Color(0xFFEAA06A), hair: Color(0xFF2B1608), style: 'ponytail',
    shirt: Color(0xFF8E24AA), shirt2: Color(0xFFFFD54F), shorts: Color(0xFF4A148C),
    shoe: Color(0xFFEC407A), accent: Colors.white,
    speedStat: 72, jumpStat: 76, shotStat: 66, sizeStat: 58,
  ),
  CharacterDef(
    id: 'saidi', nameAr: 'الصعيدي', nameEn: 'The Saidi', number: '5',
    rarity: 'Epic', rarityColor: Color(0xFF8E24AA), costCoins: 600, costGems: 0,
    skin: Color(0xFFC98A5A), skin2: Color(0xFFA96F42), hair: Color(0xFF222222), style: 'wrap',
    shirt: Color(0xFF2E7D32), shirt2: Colors.white, shorts: Color(0xFF1B5E20),
    shoe: Color(0xFF37474F), accent: Color(0xFFA5D6A7),
    speedStat: 58, jumpStat: 88, shotStat: 70, sizeStat: 70,
  ),
  CharacterDef(
    id: 'nubian', nameAr: 'النوبي', nameEn: 'The Nubian', number: '8',
    rarity: 'Epic', rarityColor: Color(0xFF8E24AA), costCoins: 800, costGems: 5,
    skin: Color(0xFF8D5A33), skin2: Color(0xFF6F4525), hair: Color(0xFF111111), style: 'afro',
    shirt: Color(0xFFFDD835), shirt2: Color(0xFF212121), shorts: Color(0xFF212121),
    shoe: Color(0xFF212121), accent: Color(0xFFFDD835),
    speedStat: 82, jumpStat: 72, shotStat: 74, sizeStat: 62,
  ),
  CharacterDef(
    id: 'robot', nameAr: 'الروبوت', nameEn: 'The Robot', number: '00',
    rarity: 'Epic', rarityColor: Color(0xFF8E24AA), costCoins: 1200, costGems: 10,
    skin: Color(0xFFCFD8DC), skin2: Color(0xFF90A4AE), hair: Color(0xFF00E5FF), style: 'robot',
    shirt: Color(0xFF455A64), shirt2: Color(0xFF00E5FF), shorts: Color(0xFF263238),
    shoe: Color(0xFF263238), accent: Color(0xFF00E5FF),
    speedStat: 66, jumpStat: 66, shotStat: 86, sizeStat: 74,
  ),
  CharacterDef(
    id: 'wahsh', nameAr: 'الوحش', nameEn: 'The Beast', number: '66',
    rarity: 'Epic', rarityColor: Color(0xFF8E24AA), costCoins: 1500, costGems: 10,
    skin: Color(0xFFC98A5A), skin2: Color(0xFFA96F42), hair: Color(0xFF00BFA5), style: 'mohawk',
    shirt: Color(0xFF2E7D32), shirt2: Color(0xFFC8E6C9), shorts: Color(0xFF1B5E20),
    shoe: Color(0xFF263238), accent: Color(0xFF00E676),
    speedStat: 70, jumpStat: 70, shotStat: 80, sizeStat: 78,
  ),
  CharacterDef(
    id: 'star', nameAr: 'النجم الصغير', nameEn: 'Little Star', number: '3',
    rarity: 'Rare', rarityColor: Color(0xFF1E88E5), costCoins: 500, costGems: 0,
    skin: Color(0xFFFFD7A8), skin2: Color(0xFFEAB078), hair: Color(0xFF4E2A12), style: 'cap',
    shirt: Color(0xFFFB8C00), shirt2: Colors.white, shorts: Color(0xFFEF6C00),
    shoe: Color(0xFF6D4C41), accent: Colors.white,
    speedStat: 78, jumpStat: 82, shotStat: 58, sizeStat: 52,
  ),
  CharacterDef(
    id: 'legend', nameAr: 'الأسطورة', nameEn: 'The Legend', number: '99',
    rarity: 'Legendary', rarityColor: Color(0xFFF9A825), costCoins: 2500, costGems: 25,
    skin: Color(0xFFF6C48F), skin2: Color(0xFFE0A061), hair: Color(0xFF111111), style: 'crown',
    shirt: Color(0xFF212121), shirt2: Color(0xFFFFD54F), shorts: Color(0xFF212121),
    shoe: Color(0xFFFFD54F), accent: Color(0xFF212121),
    speedStat: 90, jumpStat: 90, shotStat: 92, sizeStat: 76,
  ),
];

CharacterDef characterById(String id) =>
    kCharacters.firstWhere((c) => c.id == id, orElse: () => kCharacters.first);

class AccessoryDef {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descAr;
  final int costCoins;
  final double speedMul;
  final double jumpMul;
  final double shotMul;
  final IconData icon;
  const AccessoryDef({
    required this.id, required this.nameAr, required this.nameEn, required this.descAr,
    required this.costCoins, required this.speedMul, required this.jumpMul, required this.shotMul,
    required this.icon,
  });
}

const List<AccessoryDef> kAccessories = [
  AccessoryDef(id: 'boots', nameAr: 'جزمة برق', nameEn: 'Lightning Boots', descAr: 'سرعة +12%', costCoins: 300, speedMul: 1.12, jumpMul: 1, shotMul: 1, icon: Icons.bolt),
  AccessoryDef(id: 'glasses', nameAr: 'نضارة نجم', nameEn: 'Star Glasses', descAr: 'شوط +15%', costCoins: 350, speedMul: 1, jumpMul: 1, shotMul: 1.15, icon: Icons.visibility),
  AccessoryDef(id: 'capacc', nameAr: 'كاب طيران', nameEn: 'Flying Cap', descAr: 'نط +12%', costCoins: 300, speedMul: 1, jumpMul: 1.12, shotMul: 1, icon: Icons.flight),
  AccessoryDef(id: 'crownacc', nameAr: 'تاج الأسطورة', nameEn: 'Legend Crown', descAr: 'كل حاجة +8%', costCoins: 800, speedMul: 1.08, jumpMul: 1.08, shotMul: 1.08, icon: Icons.workspace_premium),
];

AccessoryDef? accessoryById(String? id) {
  if (id == null) return null;
  for (final a in kAccessories) {
    if (a.id == id) return a;
  }
  return null;
}

class PowerDef {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descAr;
  final int cost; // power meter cost
  final IconData icon;
  final Color color;
  const PowerDef({required this.id, required this.nameAr, required this.nameEn, required this.descAr, required this.cost, required this.icon, required this.color});
}

const List<PowerDef> kPowers = [
  PowerDef(id: 'fire', nameAr: 'كورة نار', nameEn: 'Fire Ball', descAr: 'الشوطة الجاية أقوى بكتير', cost: 30, icon: Icons.local_fire_department, color: Colors.deepOrange),
  PowerDef(id: 'freeze', nameAr: 'تجميد الخصم', nameEn: 'Freeze', descAr: 'جمّد الخصم ثانيتين ونص', cost: 40, icon: Icons.ac_unit, color: Colors.lightBlue),
  PowerDef(id: 'biggoal', nameAr: 'جون كبير', nameEn: 'Big Goal', descAr: 'كبّر جون الخصم 7 ثواني', cost: 35, icon: Icons.open_in_full, color: Colors.green),
  PowerDef(id: 'smallgoal', nameAr: 'جوني صغير', nameEn: 'Small Goal', descAr: 'صغّر جونك للدفاع 7 ثواني', cost: 35, icon: Icons.close_fullscreen, color: Colors.teal),
  PowerDef(id: 'giant', nameAr: 'عملاق', nameEn: 'Giant', descAr: 'كبّر حجمك 6 ثواني', cost: 45, icon: Icons.height, color: Colors.purple),
  PowerDef(id: 'double', nameAr: 'جون مضاعف', nameEn: 'Double Goal', descAr: 'الجون الجاي يتحسب اتنين', cost: 50, icon: Icons.exposure_plus_2, color: Colors.amber),
  PowerDef(id: 'powershot', nameAr: 'شوطة صاروخ', nameEn: 'Power Shot', descAr: 'شوطة مستقيمة بسرعة الصاروخ', cost: 40, icon: Icons.rocket_launch, color: Colors.red),
  PowerDef(id: 'invisible', nameAr: 'كورة خفية', nameEn: 'Invisible Ball', descAr: 'الكورة تختفي 3 ثواني', cost: 35, icon: Icons.visibility_off, color: Colors.blueGrey),
];

class StadiumDef {
  final String id;
  final String nameAr;
  final int fansRequired;
  final Color skyTop;
  final Color skyBottom;
  final Color stand;
  const StadiumDef({required this.id, required this.nameAr, required this.fansRequired, required this.skyTop, required this.skyBottom, required this.stand});
}

const List<StadiumDef> kStadiums = [
  StadiumDef(id: 'hara', nameAr: 'ملعب الحارة', fansRequired: 0, skyTop: Color(0xFFFF9E57), skyBottom: Color(0xFFFFE0B2), stand: Color(0xFF6D4C41)),
  StadiumDef(id: 'cairo', nameAr: 'استاد القاهرة', fansRequired: 200, skyTop: Color(0xFF102A5C), skyBottom: Color(0xFF33589E), stand: Color(0xFF1B2A4A)),
  StadiumDef(id: 'nile', nameAr: 'ملعب النيل', fansRequired: 500, skyTop: Color(0xFF4FC3F7), skyBottom: Color(0xFFB3E5FC), stand: Color(0xFF2E7D32)),
];

String leagueForFans(int fans) {
  if (fans >= 1000) return 'ماسي';
  if (fans >= 500) return 'دهبي';
  if (fans >= 200) return 'فضي';
  return 'برونز';
}
