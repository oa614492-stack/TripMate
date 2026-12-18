import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/models/app_user.dart';
import 'package:tripmate/widgets/form_fields.dart';

void main() {
  test('email validation', () {
    expect(validateEmail('person@example.com'), isNull);
    expect(validateEmail('invalid'), isNotNull);
  });
  test('password validation', () {
    expect(validatePassword('1234567'), isNotNull);
    expect(validatePassword('example123'), isNull);
  });
  test('name validation', () {
    expect(validateName('Omar'), isNull);
    expect(validateName('O'), isNull);
    expect(validateName('🌊'), isNull);
    expect(validateName(' '), isNotNull);
  });
  test('user json model', () {
    final user = AppUser.fromJson('uid1', {
      'name': 'Traveler',
      'email': 'test@example.com',
    });
    expect(user.uid, 'uid1');
    expect(user.name, 'Traveler');
    expect(user.photoUrl, isNull);
    expect(user.phone, isEmpty);
    expect(user.country, isEmpty);
    expect(user.sharePhone, isFalse);
  });
  test('extended profile fields and avatar', () {
    final user = AppUser.fromJson('uid1', {
      'name': 'Omar',
      'email': 'test@example.com',
      'phone': '+201234567890',
      'country': 'Egypt',
      'photoData': 'AQID',
      'shareCountry': true,
    });
    expect(user.phone, '+201234567890');
    expect(user.country, 'Egypt');
    expect(user.avatarBytes, [1, 2, 3]);
    expect(user.shareCountry, isTrue);
    expect(user.sharePhone, isFalse);
  });
}
