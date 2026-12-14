// The PRACTICE-COPY strip: one slim line across the top of both dashboards in the DEMO build, in both layouts.
//
// The demo build's dashboards run on made-up data kept in memory (data/demo_admin_api.dart): no server, no real
// student, no real college. Someone clicking through must never wonder whether "Stop database" or "Delete for good"
// just did something real, so the strip says so once, where it cannot be missed, on every page of the dashboard.
//
// The SERVER build never shows it: there the dashboards are the real thing. [usesServer] is fixed when the app is
// built, so that build does not even contain the strip.
import 'package:flutter/widgets.dart';

import '../../backend/backend.dart';
import '../../theme/app_tokens.dart';

/// The strip's first two words, set in bold, and the sentence after them.
const String practiceCopyLead = 'Practice copy.';
const String practiceCopyWords =
    'Every name and number on this dashboard is made up, and no button reaches the live site.';

/// What the Test-data college page adds in the demo build, about what its two buttons do HERE.
const String practiceTestDataWords =
    'In this practice copy, Load adds one more made-up college with the sample listings, and Clear removes it.';

/// [child] with the strip above it in the demo build; [child] alone in the server build.
class PracticeCopy extends StatelessWidget {
  const PracticeCopy({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (usesServer) return child;
    final MediaQueryData media = MediaQuery.of(context);
    return Column(
      children: <Widget>[
        PracticeStrip(topInset: media.padding.top),
        Expanded(
          child: MediaQuery(
            // The strip covers the clock strip, so the page below starts under it with no top inset of its own.
            data: media.removePadding(removeTop: true).removeViewPadding(removeTop: true),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// The strip itself: solid pale blue (a sentence never sits on glass), the two words in bold and the sentence.
class PracticeStrip extends StatelessWidget {
  const PracticeStrip({required this.topInset, super.key = const Key('dash-practice-strip')});

  /// The height of the clock strip it covers.
  final double topInset;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    child: ColoredBox(
      color: AppColors.emblemFill,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.s16,
          topInset + AppSpace.s4 + AppSpace.s2,
          AppSpace.s16,
          AppSpace.s4 + AppSpace.s2,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text: '$practiceCopyLead ',
                  style: AppType.footnoteStrong.copyWith(color: AppColors.brandBlue),
                ),
                const TextSpan(text: practiceCopyWords),
              ],
            ),
            key: const Key('dash-practice-words'),
            textAlign: TextAlign.center,
            style: AppType.footnote.copyWith(color: AppColors.ink),
          ),
        ),
      ),
    ),
  );
}
