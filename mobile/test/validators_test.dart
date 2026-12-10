import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/validation/form_validators.dart';

void main() {
  group('FormValidators', () {
    test('validates email addresses strictly', () {
      expect(FormValidators.email(''), isNotNull);
      expect(FormValidators.email('no-es-correo'), isNotNull);
      expect(FormValidators.email('usuario@'), isNotNull);
      expect(FormValidators.email('admin@cinseven.app'), isNull);
    });

    test('validates strongPassword and passwordStrength', () {
      expect(FormValidators.strongPassword('short'), isNotNull);
      expect(FormValidators.strongPassword('alllowercase1'), isNotNull);
      expect(FormValidators.strongPassword('ALLUPPER1'), isNotNull);
      expect(FormValidators.strongPassword('NoDigitsHere'), isNotNull);
      expect(FormValidators.strongPassword('CinSeven2026'), isNull);

      expect(FormValidators.passwordStrength('123'), PasswordStrength.weak);
      expect(FormValidators.passwordStrength('Abc12345'), PasswordStrength.medium);
      expect(
        FormValidators.passwordStrength('CinSeven#2026'),
        PasswordStrength.strong,
      );
    });

    test('validates confirmPassword equality', () {
      expect(FormValidators.confirmPassword('', 'Secret123'), isNotNull);
      expect(
        FormValidators.confirmPassword('Other123', 'Secret123'),
        isNotNull,
      );
      expect(
        FormValidators.confirmPassword('Secret123', 'Secret123'),
        isNull,
      );
    });

    test('validates card details and expiration', () {
      expect(FormValidators.cardholderName('A'), isNotNull);
      expect(FormValidators.cardholderName('Ana 123'), isNotNull);
      expect(FormValidators.cardholderName('Ana López'), isNull);

      expect(FormValidators.cardNumber('4242 4242'), isNotNull);
      expect(FormValidators.cardNumber('4242 4242 4242 4242'), isNull);

      final now = DateTime(2026, 6, 15);
      expect(FormValidators.cardExpiry('13/28', now: now), isNotNull);
      expect(FormValidators.cardExpiry('01/25', now: now), isNotNull);
      expect(FormValidators.cardExpiry('12/28', now: now), isNull);

      expect(FormValidators.cardCvv('12'), isNotNull);
      expect(FormValidators.cardCvv('123'), isNull);
      expect(FormValidators.cardCvv('1234'), isNull);
    });

    test('validates dates, 24h times, lists, slugs and numbers', () {
      expect(FormValidators.isoDate('2026-02-30'), isNotNull);
      expect(FormValidators.isoDate('2026-12-25'), isNull);
      expect(FormValidators.isoDate('', required: false), isNull);

      expect(FormValidators.time24h('25:00'), isNotNull);
      expect(FormValidators.time24h('19:30'), isNull);

      expect(FormValidators.timesList('13:00, 99:00'), isNotNull);
      expect(FormValidators.timesList('13:00, 16:30, 21:00'), isNull);

      expect(FormValidators.slug('Sala Nueva!'), isNotNull);
      expect(FormValidators.slug('sala-imax-2'), isNull);

      expect(FormValidators.positiveInt('-5', min: 0), isNotNull);
      expect(FormValidators.positiveInt('150', min: 0, max: 1000), isNull);

      expect(FormValidators.ticketCode('CS'), isNotNull);
      expect(FormValidators.ticketCode('CS123ABC'), isNull);

      expect(FormValidators.reviewComment('ab'), isNotNull);
      expect(FormValidators.reviewComment('Excelente película'), isNull);
    });
  });
}
