// The account disc: the student's profile picture in a circle, or, when they have none, a solid Lander-blue
// circle with their initials in white (SRS 3.1: "if left empty will just be initials").
//
// The small one sits inside the header's account button; the Account page draws a large one. Both can carry the
// same "hero" tag, which makes Flutter fly the small disc across the screen and grow it into the large one when
// the Account page opens (a "hero" is a picture that travels between two screens).
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// The tag the header's disc and the Account page's disc share.
const String accountAvatarHeroTag = 'lcm-account-avatar';

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    required this.initials,
    this.photo,
    this.size = AppMetrics.avatarDisc,
    this.hero = false,
    this.boardAmount = 0,
    super.key,
  });

  /// One or two capital letters, shown when there is no [photo].
  final String initials;

  /// The profile picture's bytes (a JPEG), or null for the initials.
  final Uint8List? photo;
  final double size;

  /// 0 on a light page: a blue disc with white letters. 1 on the blue board: a white disc with blue letters, or
  /// the disc would vanish into the blue glass around it. The school colours swap places, as the tab pill's do.
  final double boardAmount;

  /// True to take part in the flight between the header and the Account page.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final Uint8List? picture = photo;
    final Widget disc = picture != null ? _photoDisc(picture) : _initialsDisc();
    if (!hero) return disc;
    return Hero(tag: accountAvatarHeroTag, child: disc);
  }

  /// The picture, cut to a circle and filling it (a picture that is not square loses a little at its edges).
  Widget _photoDisc(Uint8List picture) {
    return SizedBox.square(
      key: const Key('avatar-photo'),
      dimension: size,
      child: ClipOval(
        child: Image.memory(picture, fit: BoxFit.cover, gaplessPlayback: true, excludeFromSemantics: true),
      ),
    );
  }

  Widget _initialsDisc() {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Color.lerp(AppColors.brandBlue, AppColors.white, boardAmount),
          shape: const CircleBorder(),
        ),
        child: Center(
          // The letters scale with the disc, not with the phone's text-size setting: they are a picture of the
          // student, and VoiceOver reads the button's name ("Account") instead.
          child: Text(
            initials,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: Color.lerp(AppColors.white, AppColors.brandBlue, boardAmount),
              fontSize: size * 0.39,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
              height: 1,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

/// Initials for a person's name: the first letter of the first word and of the last word, in capitals.
/// "Yoni Adler" gives "YA", "Rivka bat Sarah Levi" gives "RL", "Ari" gives "A", a blank name gives "?".
/// A username counts its dots and underscores as spaces, so "yoni.adler" gives "YA" too (a new student has no
/// real name yet and appears by their username).
///
/// Every disc in the app (the header, Account, a seller, a business owner) uses this one rule, so a student's
/// initials are the same wherever they appear. They come from the NAME, never the email address: an address
/// like demo@student.touro.edu says nothing about who the student is.
String initialsFromName(String name) {
  final List<String> words = name.trim().split(RegExp(r'[\s._]+')).where((String w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final String first = words.first[0];
  final String last = words.length > 1 ? words.last[0] : '';
  return '$first$last'.toUpperCase();
}
