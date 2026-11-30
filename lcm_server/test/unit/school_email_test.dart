// The rule for which email addresses may join LCM and which school each belongs to.
import 'package:lcm_server/src/accounts/school_email.dart';
import 'package:test/test.dart';

void main() {
  group('Given an email domain', () {
    test('when it ends in .edu then the school is its last two parts', () {
      expect(schoolDomainOf('student.touro.edu'), 'touro.edu');
      expect(schoolDomainOf('touro.edu'), 'touro.edu');
      expect(schoolDomainOf('Mail.YU.edu'), 'yu.edu');
      expect(schoolDomainOf('cs.stanford.edu'), 'stanford.edu');
    });

    test('when it does not end in .edu then it is not a school', () {
      expect(schoolDomainOf('gmail.com'), isNull);
      expect(schoolDomainOf('touro.edu.co'), isNull);
      expect(schoolDomainOf('student.touro.edu.evil.example'), isNull);
      expect(schoolDomainOf('fake-edu.com'), isNull);
    });

    test('when it is malformed then it is not a school', () {
      expect(schoolDomainOf('edu'), isNull);
      expect(schoolDomainOf('.edu'), isNull);
      expect(schoolDomainOf('touro..edu'), isNull);
      expect(schoolDomainOf('-touro.edu'), isNull);
      expect(schoolDomainOf(''), isNull);
    });
  });

  test('the domain of an address is what follows the last @, lower-cased', () {
    expect(domainOfEmail('Moshe.K@Student.Touro.edu'), 'student.touro.edu');
    expect(domainOfEmail('no-at-sign'), isNull);
    expect(domainOfEmail('@touro.edu'), isNull);
    expect(domainOfEmail('someone@'), isNull);
  });
}
