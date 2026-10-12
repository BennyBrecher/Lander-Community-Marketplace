// The account disc: a solid Lander-blue circle with the student's initials in white.
//
// The small one sits inside the header's account button; the Account page draws a large one. Both can carry the
// same "hero" tag, which makes Flutter fly the small disc across the screen and grow it into the large one when
// the Account page opens (a "hero" is a picture that travels between two screens).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// The tag the header's disc and the Account page's disc share.
const String accountAvatarHeroTag = 'lcm-account-avatar';

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    required this.initials,
    this.size = AppMetrics.avatarDisc,
    this.hero = false,
    this.boardAmount = 0,
    super.key,
  });

  /// One or two capital letters.
  final String initials;
  final double size;

  /// 0 on a light page: a blue disc with white letters. 1 on the blue board: a white disc with blue letters, or
  /// the disc would vanish into the blue glass around it. The school colours swap places, as the tab pill's do.
  final double boardAmount;

  /// True to take part in the flight between the header and the Account page.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final Widget disc = SizedBox.square(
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
    if (!hero) return disc;
    return Hero(tag: accountAvatarHeroTag, child: disc);
  }
}

/// Initials for a person's name: the first letter of the first word and of the last word, in capitals.
/// "Yoni Adler" gives "YA", "Rivka bat Sarah Levi" gives "RL", "Ari" gives "A", a blank name gives "?".
///
/// Every disc in the app (the header, Account, a seller, a business owner) uses this one rule, so a student's
/// initials are the same wherever they appear. They come from the NAME, never the email address: an address
/// like demo@student.touro.edu says nothing about who the student is.
String initialsFromName(String name) {
  final List<String> words = name.trim().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final String first = words.first[0];
  final String last = words.length > 1 ? words.last[0] : '';
  return '$first$last'.toUpperCase();
}
