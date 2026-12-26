import 'package:dasboardreport/profile_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ID profil (2.9.52)', () {
    test('format: 4 karakter dari alfabet, tampil sebagai #XXXX', () {
      final id = generateProfileId(nextInt: (_) => 0);
      expect(id, 'AAAA');
      expect(isValidProfileId(id), isTrue);
      expect(displayProfileId(id), '#AAAA');
      expect(displayProfileId(null), '');
      expect(displayProfileId(''), '');
    });

    test('alfabet tidak memakai karakter ambigu 0/O/1/I', () {
      for (final ch in ['0', 'O', '1', 'I']) {
        expect(profileIdAlphabet.contains(ch), isFalse, reason: ch);
        expect(isValidProfileId('A${ch}BC'), isFalse, reason: ch);
      }
      // Huruf kecil / panjang salah juga tidak sah.
      expect(isValidProfileId('abcd'), isFalse);
      expect(isValidProfileId('ABC'), isFalse);
      expect(isValidProfileId('ABCDE'), isFalse);
      expect(isValidProfileId('#ABCD'), isFalse);
    });

    test('acak sungguhan selalu format sah', () {
      for (var i = 0; i < 200; i++) {
        expect(isValidProfileId(generateProfileId()), isTrue);
      }
    });

    test('unik terhadap daftar terpakai, termasuk acak pertama bentrok', () {
      // Sumber acak berurutan: panggilan pertama menghasilkan 'AAAA'
      // (sudah terpakai), panggilan berikutnya 'BBBB'.
      var call = 0;
      int fakeNextInt(int max) {
        final value = call < 4 ? 0 : 1;
        call++;
        return value;
      }

      final id = uniqueProfileId({'AAAA'}, nextInt: fakeNextInt);
      expect(id, 'BBBB');
      expect(id, isNot('AAAA'));
    });

    test('unik: banyak ID berturutan tidak ada yang bentrok', () {
      final used = <String>{};
      for (var i = 0; i < 100; i++) {
        final id = uniqueProfileId(used);
        expect(used.contains(id), isFalse);
        used.add(id);
      }
      expect(used.length, 100);
    });

    test('stabil: ID yang sama selalu tampil sama', () {
      const id = 'A3F9';
      expect(isValidProfileId(id), isTrue);
      expect(displayProfileId(id), '#A3F9');
      expect(displayProfileId(id), displayProfileId(id));
    });
  });
}
