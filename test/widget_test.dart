import 'package:flutter_test/flutter_test.dart';
import 'package:kora_el_ras/models.dart';

void main() {
  test('characters and powers are defined', () {
    expect(kCharacters.length, 10);
    expect(kPowers.length, 8);
    expect(kAccessories.length, 4);
    expect(kStadiums.length, 3);
    expect(characterById('mina').nameAr, 'كابتن مينا');
    expect(leagueForFans(0), 'برونز');
    expect(leagueForFans(1500), 'ماسي');
  });
}
