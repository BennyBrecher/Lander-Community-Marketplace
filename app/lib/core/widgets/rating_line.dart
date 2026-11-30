// A person's rating in one line: a small gold star, then the rating in words ("4.6 from 5 students"). Shown wherever
// a person is (a listing's seller, a service's owner, the Account page, a chat, a Looking For post), SRS 3.7: "the
// user's ratings will display their new rating".
//
// It takes plain words, not a rating, so core stays free of any feature: the caller reads the rating
// (features/auth/data/ratings.dart) and hands in [words] and what VoiceOver says, [spoken]. A star is never the only
// sign: the number and the words always come with it (spec 7; spec 8, rule 14: only what the data holds, in plain
// words).
import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

class RatingLine extends StatelessWidget {
  const RatingLine({required this.words, required this.spoken, this.style = AppType.footnote, super.key});

  /// "4.6 from 5 students".
  final String words;

  /// "Rated 4.6 out of 5 by 5 students".
  final String spoken;

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final double size = (style.fontSize ?? 13) + 2;
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(AppIcons.rating, size: size, color: AppColors.ratingStar),
          const SizedBox(width: AppSpace.s4),
          Flexible(child: Text(words, maxLines: 1, overflow: TextOverflow.ellipsis, style: style)),
        ],
      ),
    );
  }
}
