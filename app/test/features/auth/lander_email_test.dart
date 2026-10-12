// Unit tests for the Lander-email rule: only @student.touro.edu and @touro.edu addresses get in.
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/features/auth/data/lander_email.dart';

void main() {
  test('accepts the two Lander domains', () {
    expect(isLanderEmail('yadler@student.touro.edu'), isTrue);
    expect(isLanderEmail('professor.k@touro.edu'), isTrue);
  });

  test('ignores capital letters and spaces around the address', () {
    expect(isLanderEmail('  YAdler@Student.Touro.EDU '), isTrue);
  });

  test('refuses every other domain', () {
    expect(isLanderEmail('someone@gmail.com'), isFalse);
    expect(isLanderEmail('someone@touro.com'), isFalse);
    expect(isLanderEmail('someone@lander.edu'), isFalse);
  });

  test('refuses look-alikes: sub-domains, domains that merely end or start the same', () {
    expect(isLanderEmail('x@mail.touro.edu'), isFalse); // a sub-domain is not on the list
    expect(isLanderEmail('x@nottouro.edu'), isFalse); // ends in "touro.edu" but is a different domain
    expect(isLanderEmail('x@touro.edu.evil.com'), isFalse); // starts with it
    expect(isLanderEmail('x@student.touro.edu.co'), isFalse);
  });

  test('refuses addresses that are not one-name-at-one-domain', () {
    expect(isLanderEmail(''), isFalse);
    expect(isLanderEmail('touro.edu'), isFalse); // no @
    expect(isLanderEmail('@touro.edu'), isFalse); // nobody before the @
    expect(isLanderEmail('a@b@touro.edu'), isFalse); // two @
    expect(isLanderEmail('first last@touro.edu'), isFalse); // a space inside
  });

  test('the accepted domains are exactly the two the proposal allows', () {
    expect(landerEmailDomains, <String>['student.touro.edu', 'touro.edu']);
  });
}
