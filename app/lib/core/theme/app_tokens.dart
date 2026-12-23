// THIS IS WHERE THE COLOURS LIVE. Every colour, text size, gap, corner, shadow and timing in LCM is named here, once.
//
// A "token" is a named design value kept in one file. A screen never types a colour like Color(0xFF002F87); it
// writes AppColors.brandBlue. That way a change to the look is one edit here, and
// test/no_literal_colours_test.dart fails `flutter test` if any other file under lib/ makes a colour of its own.
//
// The values come from docs/design/lcm-design-spec.md, section 2 (tokens), 3.2 (glass tints), 4.0 (the shell's
// sizes) and 6 (motion). The section number is beside each group so the two can be compared line by line.
//
// How to read a colour: 0xAARRGGBB. AA is how solid it is (FF = fully solid, 00 = invisible), then red, green, blue.
import 'package:flutter/material.dart';

/// Spec 2.1: the brand colours and the neutral greys. The number in each comment is the contrast ratio against
/// white (how readable it is, 1 to 21; text needs 4.5 or more).
abstract final class AppColors {
  // --- Brand ---
  /// Lander blue. Selected tab, main button, avatar disc, the cork, links on glass. 11.96
  static const Color brandBlue = Color(0xFF002F87);

  /// The darkest blue. The wall behind the corkboard, board glass tint, text on yellow. 15.81
  static const Color brandBlueDeep = Color(0xFF011F55);

  /// A brighter blue for links and switches on solid (not glass) surfaces. 8.27
  static const Color brandBlueBright = Color(0xFF103CCC);

  /// Flame yellow: the accent. NEVER text on a light surface (1.58 - unreadable).
  static const Color brandFlame = Color(0xFFFFC600);

  // --- Neutrals ---
  /// The page background.
  static const Color canvas = Color(0xFFF4F6FA);

  /// [colour] with none of it showing: where a fade INTO [colour] starts. (A fade from plain transparent would pass
  /// through grey on its way.) Here so that no screen writes an opacity of its own.
  static Color clearOf(Color colour) => colour.withValues(alpha: 0);

  /// Panels, fields, paper.
  static const Color surface = Color(0xFFFFFFFF);

  /// Wells, icon tiles, loading placeholders.
  static const Color surfaceSunken = Color(0xFFE9EDF4);

  /// Main text, prices, icons. 18.72
  static const Color ink = Color(0xFF0B1220);

  /// Supporting text and kickers. 8.86
  static const Color inkSecondary = Color(0xFF3F4A63);

  /// Placeholders in solid fields. NEVER on glass. 5.74
  static const Color inkTertiary = Color(0xFF5B6680);

  /// One-point lines only.
  static const Color separator = Color(0xFFD9DFEA);

  /// Field outlines. 4.49
  static const Color fieldBorder = Color(0xFF66779B);

  /// Errors and "Sign out". 9.49
  static const Color danger = Color(0xFF90050A);

  /// "Active", "You are the top bidder". 6.61
  static const Color success = Color(0xFF0B6B3A);

  /// A greyed-out button you can still read: a plain cool grey, so it never looks like a faded blue button
  /// (its text is [inkSecondary], 6.8 to 1).
  static const Color disabledFill = Color(0xFFDDE2EB);

  static const Color white = Color(0xFFFFFFFF);

  /// White at 80 %: the small print on the sign-in screen's deep-blue background (10.4 to 1). Spec 4.1.
  static const Color whiteSoft = Color(0xCCFFFFFF);

  static const Color transparent = Color(0x00000000);

  /// Pure black. Used only by the glass lab, as the worst thing that could ever scroll behind light glass.
  static const Color black = Color(0xFF000000);

  // --- Status chips (text on fill) ---
  static const Color statusActiveText = Color(0xFF0B6B3A);
  static const Color statusActiveFill = Color(0xFFE3F4EA);
  static const Color statusPendingText = Color(0xFF6B4E00);
  static const Color statusPendingFill = Color(0xFFFFF4CC);
  static const Color statusSoldText = Color(0xFF3F4A63);
  static const Color statusSoldFill = Color(0xFFE9EDF4);

  /// The green and amber fills one step deeper, for a chip on a table row the mouse has tinted: the pale fill
  /// would fade into the tint. Each is its fill with 16 % of its own text colour laid over it.
  static const Color statusActiveFillOnTint = Color(0xFFC0DECE);
  static const Color statusPendingFillOnTint = Color(0xFFE7D9AB);

  // --- See-through helpers ---
  /// The dimming behind a sheet: ink at 20 %.
  static const Color scrim = Color(0x330B1220);

  /// The fill of an "inset chip" (a flat chip inside a sheet): ink at 6 %.
  static const Color insetChipFill = Color(0x0F0B1220);

  /// A flat round button inside the action bar or a sheet (not glass): ink at 6 %, the same as an inset chip.
  static const Color quietFill = Color(0x0F0B1220);

  /// A grey laptop button under the mouse: ink at 12 %, and pressed, at 16 %. On the page it darkens from (230, 233,
  /// 237) to (216, 218, 223), the step a line of the rail takes. (It used to turn [surfaceSunken], at most 7 of 255
  /// away and lighter, which nobody could see: 2026-12-22.) Bright blue words on it read at 5.9 and at 5.4.
  static const Color quietFillHover = Color(0x1F0B1220);
  static const Color quietFillPressed = Color(0x290B1220);

  /// Dotted rules on paper: ink at 30 %.
  static const Color dottedRule = Color(0x4D0B1220);

  /// The pale blue disc behind a small icon or the verified chip.
  static const Color emblemFill = Color(0xFFE3EBFA);

  /// The "pretend glass" on a picture (save disc, tags): white at 84 %, no blur. Spec 3.2, tier `faux`.
  static const Color fauxGlass = Color(0xD6FFFFFF);

  /// The hairline between the pages of a drawn book cover. Spec 5.4.
  static const Color bookHairline = Color(0xFF9AA7C0);

  /// The near-black blue every soft shadow is made of. Spec 2.6.
  static const Color shadowBase = Color(0xFF000A28);

  /// The same blue with nothing showing (0 %): where a shadow fades out to.
  static const Color shadowClear = Color(0x00000A28);

  /// The soft shade across the top of a seller's photo on the listing's page (the same blue at 40 %), so the
  /// white clock and battery icons read on any photo. It fades to [shadowClear].
  static const Color photoShade = Color(0x66000A28);

  /// The veil laid over the picture of a bookmarked listing that was deleted (SRS 3.2: "a semi-transparent
  /// obfuscation overlay"): the page colour at 85 %, so the picture shows only faintly and the ink words on it
  /// ("Item No Longer Available") read at over 12 to 1 on any picture.
  static const Color unavailableVeil = Color(0xD9F4F6FA);

  // SRS slice 4: chats and notifications (spec 4.14, added by the SRS, 2026-10-25).

  /// A message you sent: the pale blue of the emblem disc, with ink words (16.4 to 1). Pale, not solid blue, so
  /// a long chat does not turn the page blue (spec 1, "blue is an event").
  static const Color bubbleMine = Color(0xFFE3EBFA);

  /// A message from the other student: white paper with a one-point [separator] outline on the pale page.
  static const Color bubbleTheirs = surface;

  /// The swipe action that pins a chat: flame, the colour that means "this is pinned" (spec 2.4), with
  /// [brandBlueDeep] words on it (the only text colour allowed on yellow).
  static const Color pinAction = brandFlame;

  /// The swipe action that deletes a chat: the danger red with white words (9.49 to 1).
  static const Color deleteAction = danger;

  // The desktop dashboards (features/admin/presentation/dashboard_desktop*.dart), added 2026-12-02.

  /// The row of a desktop table the mouse is over: a paler step of [emblemFill], so the row reads as picked out
  /// and its words lose nothing (ink on it 16.5, [inkSecondary] 7.8, [brandBlueBright] 7.3, [danger] 8.4).
  static const Color rowHover = Color(0xFFEBF1FB);

  /// A scrollbar's thumb, which the desktop dashboards always show: 3.38 on white, 3.12 on the page colour (3 is
  /// the standard for a shape).
  static const Color scrollThumb = Color(0xFF7E8CAA);

  /// A red button while the mouse is over it: [danger], one step deeper. White words on it read at 12.47.
  static const Color dangerDeep = Color(0xFF6E0408);

  // The students' laptop frame (core/router/student_frame.dart), added 2026-12-15.

  /// A line of the students' rail the mouse is over while the rail is in the board's deep blue (Services, Bounties):
  /// white at 12 %. (On a light page it is [quietFill], as on the dashboards' rail.) White words on it read at 12.9.
  static const Color railHoverOnBoard = Color(0x1FFFFFFF);

  /// The grip set into the students' rail's edge, which hides the rail. On the white rail it is [surfaceSunken], on the
  /// board's rail white at 14 %. With the rail hidden it stands alone on the page and is a touch stronger: a deeper
  /// grey, or white at 22 %. Then its three dots, on a light page and on the board.
  static const Color railGripOnBoard = Color(0x24FFFFFF);
  static const Color railGripAlone = Color(0xFFDDE2EC);
  static const Color railGripAloneOnBoard = Color(0x38FFFFFF);
  static const Color railGripDot = Color(0xFF8E97AA);
  static const Color railGripDotOnBoard = Color(0xBFFFFFFF);

  /// The scrollbar of the meal pass's ticket on its deep-blue dialog (a short laptop window): white at 60 %.
  static const Color passScrollThumb = Color(0x99FFFFFF);

  /// A rating's star and a chosen star when rating someone (SRS slice 5): the flame pin's own dark gold, so it reads
  /// as gold and still stands out from white paper and the pale page (4.6 to 1 on white). A star is never alone: the
  /// number and the words ("4.6 from 5 students") always sit beside it (spec 7).
  static const Color ratingStar = Color(0xFF8C6900);
}

/// Spec 2.2: one "paper stock" - the set of colours a drawn picture (a tile) is cut from.
@immutable
class PaperStock {
  const PaperStock({
    required this.name,
    required this.ground,
    required this.shape,
    required this.main,
    required this.second,
    required this.light,
    required this.accent,
    required this.dark,
    required this.reliefShadow,
  });

  final String name;

  /// The flat background of the tile.
  final Color ground;

  /// The plain backdrop shape behind the object (circle, arch or tilted square).
  final Color shape;

  /// Colour roles A to E: an object is drawn as steps, each naming one of these.
  final Color main; // A
  final Color second; // B
  final Color light; // C
  final Color accent; // D
  final Color dark; // E

  /// The soft shadow under each cut-out shape, which makes it look like layered paper.
  final Color reliefShadow;
}

/// The four stocks. A listing's id picks one by formula, so it looks the same on every screen.
abstract final class AppStocks {
  static const PaperStock sky = PaperStock(
    name: 'sky',
    ground: Color(0xFFE3EBFA),
    shape: Color(0xFFC9D8F6),
    main: Color(0xFF002F87),
    second: Color(0xFF103CCC),
    light: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC600),
    dark: Color(0xFF011F55),
    reliefShadow: Color(0x38011F55), // 22 %
  );
  static const PaperStock flame = PaperStock(
    name: 'flame',
    ground: Color(0xFFFFF3C4),
    shape: Color(0xFFFFE48A),
    main: Color(0xFF002F87),
    second: Color(0xFF103CCC),
    light: Color(0xFFFFFFFF),
    accent: Color(0xFF011F55),
    dark: Color(0xFF002F87),
    reliefShadow: Color(0x38011F55), // 22 %
  );
  static const PaperStock mist = PaperStock(
    name: 'mist',
    ground: Color(0xFFEEF1F6),
    shape: Color(0xFFDCE2EE),
    main: Color(0xFF002F87),
    second: Color(0xFF103CCC),
    light: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC600),
    dark: Color(0xFF011F55),
    reliefShadow: Color(0x38011F55), // 22 %
  );
  static const PaperStock ink = PaperStock(
    name: 'ink',
    ground: Color(0xFF002F87),
    shape: Color(0xFF103CCC),
    main: Color(0xFFFFFFFF),
    second: Color(0xFF9DB4F0),
    light: Color(0xFFDCE6FF),
    accent: Color(0xFFFFC600),
    dark: Color(0xFF011F55),
    reliefShadow: Color(0x5900081E), // 35 %
  );

  /// In the order the spec's formula counts them: hash mod 4.
  static const List<PaperStock> all = <PaperStock>[sky, flame, mist, ink];
}

/// Spec 5.4: the colours of one drawn book cover - the cover itself, the lettering on it, and the accent shape.
@immutable
class CoverColours {
  const CoverColours({required this.cover, required this.text, required this.accent});

  final Color cover;
  final Color text;
  final Color accent;
}

/// The six cover colour sets. A textbook's id picks one by formula, so the same book always has the same cover.
/// Lettering on every cover reads at 8.27 to 1 or better.
abstract final class AppCovers {
  static const List<CoverColours> all = <CoverColours>[
    CoverColours(cover: AppColors.brandBlue, text: AppColors.white, accent: AppColors.brandFlame),
    CoverColours(cover: AppColors.brandBlueDeep, text: AppColors.white, accent: AppColors.brandFlame),
    CoverColours(cover: AppColors.brandBlueBright, text: AppColors.white, accent: AppColors.brandFlame),
    CoverColours(cover: AppColors.brandFlame, text: AppColors.brandBlueDeep, accent: AppColors.brandBlue),
    CoverColours(cover: AppBoard.paperBlue, text: AppColors.brandBlueDeep, accent: AppColors.brandBlueBright),
    CoverColours(cover: Color(0xFFEEF1F6), text: AppColors.brandBlueDeep, accent: AppColors.brandBlueBright),
  ];

  /// A sefer (a Jewish religious book): deep blue with gold lettering, the way the real ones are bound.
  static const CoverColours sefer = CoverColours(
    cover: AppColors.brandBlueDeep,
    text: AppColors.brandFlame,
    accent: AppColors.brandFlame,
  );

  /// How much darker the spine is than the cover: 18 %.
  static const double spineDarken = 0.18;
}

/// Spec 2.3: the corkboard on the Services page - wall, cork, frame, paper, pins, string, tape.
///
/// 2026-09-30, Benny: "its weird that you made the corkboard itself blue when the og goalboard had a good accurate
/// irl corkboard color and design so restor that but dont get rid of the nice onbrand blue rather use it in the
/// background of that page". So the cork is the original Goal Billboard's warm cork again
/// (reports/corkboard-ref/dashboard_tokens_corkboard.css), the Lander blue it used to be is now the page around
/// the board (the wall), and the pins, string and tape stay in Lander colours.
abstract final class AppBoard {
  /// The wall: the page around the board, Lander blue, a shade deeper at the bottom.
  static const Color wallTop = AppColors.brandBlue;
  static const Color wallBottom = Color(0xFF002A7A);

  /// The wall behind the board, top to bottom.
  static const LinearGradient wall = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[wallTop, wallBottom],
  );

  /// The cork's base colour: the original board's `--cork-base`.
  static const Color cork = Color(0xFF9D7641);

  // The crumbs cork is pressed from. The first two are the original board's own flecks.
  static const Color corkFleckDark = Color(0x383C280F); // rgb(60, 40, 15) at 22 %
  static const Color corkFleckMid = Color(0x4D785A2D); // rgb(120, 90, 45) at 30 %
  static const Color corkFleckLight = Color(0x59E0BD85); // a pale crumb, rgb(224, 189, 133) at 35 %
  static const Color corkPit = Color(0x731E1406); // a hole where a crumb fell out, rgb(30, 20, 6) at 45 %
  static const Color corkFibre = Color(0x4D5A3D18); // a strand of bark, rgb(90, 61, 24) at 30 %

  // Soft patches a little lighter or darker than the base, so the cork is never one flat colour.
  static const Color corkPatchLight = Color(0x29D9AE6E); // 16 %
  static const Color corkPatchDark = Color(0x294A3212); // 16 %

  // Shade on the cork, all in the cork's own dark brown, rgb(20, 12, 2) (the original board's inset shadow).
  static const Color vignette = Color(0x47140C02); // 28 %, along the cork's edges
  static const Color corkFrameShade = Color(0x8C140C02); // 55 %: the frame's shadow on the cork, at the frame
  static const Color corkShadowClear = Color(0x00140C02); // the same brown with nothing showing: where shade ends

  // The routed lip where the cork meets the frame (the original board's inner ring).
  static const Color corkLipShade = Color(0x8C1C1204); // rgb(28, 18, 4) at 55 %: the rebate's shadow
  static const Color corkLipLight = Color(0x1AFFEECD); // rgb(255, 238, 205) at 10 %: the catch-light on the lip

  static const Color frameLight = Color(0xFFFFFFFF);
  static const Color frameDark = Color(0xFFDDE4F1);
  static const Color frameEdge = Color(0xFF9FB0D0);

  static const Color paperWhite = Color(0xFFFFFFFF);
  static const Color paperBlue = Color(0xFFE6ECF8);
  static const Color paperYellow = Color(0xFFFFE68A);

  // A pin is a ball shaded softly from a lit spot to a darker edge, like the original board's brass pins: no
  // white shine and no outline in another colour (review round 3: the glossy pins looked like toys). Card pins
  // are Lander blue; the masthead's, the labels', the featured card's and a pinned business's are flame. Each
  // pin's rim is its own darkest shade. A pin always goes through paper, so the rim is measured against the
  // paper: the blue rim 12+ : 1, the flame rim 4+ : 1 (3 : 1 is the standard for a shape).
  static const Color pinBlueHighlight = Color(0xFF3F62B0);
  static const Color pinBlue = AppColors.brandBlue;
  static const Color pinBlueShade = AppColors.brandBlueDeep;
  static const Color pinBlueRim = AppColors.brandBlueDeep;
  static const Color pinFlameHighlight = Color(0xFFFFD966);
  static const Color pinFlame = Color(0xFFFFC600);
  static const Color pinFlameShade = Color(0xFFB38600);
  static const Color pinFlameRim = Color(0xFF8C6900);

  // The string: a round cord in Lander blue. Its deep-blue body is the edge you see against the cork (3.84 : 1)
  // and the paper (15.81 : 1); a Lander-blue core along its top makes it look round.
  static const Color threadBody = AppColors.brandBlueDeep;
  static const Color threadCore = AppColors.brandBlue;
  static const Color threadShadow = Color(0x66140C02); // the cork's dark brown at 40 %

  static const Color tapeFlame = Color(0xCCFFC600); // 80 %
  static const Color tapeWhite = Color(0xBFFFFFFF); // 75 %: over the cork it reads 3.06 : 1
  static const Color tapeStripe = Color(0x2EFFFFFF); // 18 %
  static const Color tapeShadow = Color(0x40140C02); // the cork's dark brown at 25 %

  /// The dimming over the board while a business flyer is open: 50 %.
  static const Color flyerDim = Color(0x80000A28);

  // These two are written as red, green, blue (0 to 255) and an opacity (0 to 1), so each is EXACTLY the colour
  // its file typed by hand before it had a name here. test/core/tokens_test.dart checks that.

  /// The big faint category stamp at the top right of a flyer: Lander blue at 12 %.
  static const Color flyerStamp = Color.fromRGBO(0x00, 0x2F, 0x87, 0.12);

  /// The dashed cut lines of a flyer's tear-off strip: ink at 35 %.
  static const Color tearOffDash = Color.fromRGBO(0x0B, 0x12, 0x20, 0.35);
}

/// Spec 3.2: the see-through colour ("tint") laid on each kind of glass.
///
/// These are FLOORS. The contrast sums in spec 3.5 assume at least this much tint, so a value here may be raised
/// and never lowered. "light" is glass on the bright pages; "board" is glass over the blue corkboard.
abstract final class AppGlassTints {
  static const Color clearLight = Color(0x73FFFFFF); // white 45 %
  static const Color clearBoard = Color(0x8C011F55); // deep blue 55 %
  static const Color chromeLight = Color(0xA6FFFFFF); // white 65 %
  static const Color chromeBoard = Color(0xCC011F55); // deep blue 80 %
  static const Color fieldLight = Color(0xCCFFFFFF); // white 80 %
  static const Color fieldBoard = Color(0xDB011F55); // deep blue 86 %
  // Sheets are raised from the spec's floors (88 % and 90 %) to 95 %: at the floor, the cards of the page under
  // the filters sheet read through it as a second, ghostly layer of text (review round 1, capture 07).
  static const Color sheetLight = Color(0xF2FFFFFF); // white 95 %
  // The sign-in card keeps the spec's sheet floors: nothing but the blue gradient is behind its words, and the
  // picture tucked behind its top edge must show through (review round 2, capture 01).
  static const Color cardLight = Color(0xE0FFFFFF); // white 88 %
  static const Color cardBoard = Color(0xE6011F55); // deep blue 90 %
  static const Color sheetBoard = Color(0xF2011F55); // deep blue 95 %

  /// What glass becomes when it must not be see-through at all (spec 3.3, mode `solid`).
  static const Color solidLight = Color(0xFFFFFFFF);
  static const Color solidBoard = Color(0xFF011F55);

  /// The thin outline a solid surface gets in place of the glass rim, so it still reads as a separate piece.
  static const Color solidOutlineLight = Color(0xFFD9DFEA);
  static const Color solidOutlineBoard = Color(0xFF2F5FC4);
}

/// Spec 2.5: text styles. No font family is set, so an iPhone uses its own system font (SF Pro).
///
/// `height` is line height divided by font size (Flutter's way of writing it). Styles carry [AppColors.ink] by
/// default; use `.copyWith(color: ...)` for anything else.
///
/// `letterSpacing` ("tracking") is the gap added between letters. Apple sets a different one for each size of
/// its system font: big type is loosened a little, body type is tightened. iOS does that by itself for a native
/// app, but Flutter does not, so the numbers are written here (they are the ones Apple publishes for its text
/// styles). Every style sets one on purpose: a style with none would pick up Material's wider default.
abstract final class AppType {
  static const List<FontFeature> _sameWidthDigits = <FontFeature>[FontFeature.tabularFigures()];

  // Apple's tracking for the system font, by point size.
  static const double _track11 = 0.06;
  static const double _track12 = 0;
  static const double _track13 = -0.08;
  static const double _track15 = -0.23;
  static const double _track17 = -0.43;
  static const double _track20 = -0.45;
  static const double _track22 = -0.26;
  static const double _track28 = 0.38;
  static const double _track34 = 0.40;

  static const TextStyle wordmark = TextStyle(
    fontSize: 96,
    fontWeight: FontWeight.w800,
    height: 88 / 96,
    letterSpacing: -4,
    color: AppColors.white,
  );
  static const TextStyle display = TextStyle(
    fontSize: 34,
    letterSpacing: _track34,
    fontWeight: FontWeight.w700,
    height: 41 / 34,
    color: AppColors.ink,
  );
  static const TextStyle title1 = TextStyle(
    fontSize: 28,
    letterSpacing: _track28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
    color: AppColors.ink,
  );
  static const TextStyle title2 = TextStyle(
    fontSize: 22,
    letterSpacing: _track22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
    color: AppColors.ink,
  );
  static const TextStyle title3 = TextStyle(
    fontSize: 20,
    letterSpacing: _track20,
    fontWeight: FontWeight.w600,
    height: 25 / 20,
    color: AppColors.ink,
  );
  static const TextStyle headline = TextStyle(
    fontSize: 17,
    letterSpacing: _track17,
    fontWeight: FontWeight.w600,
    height: 22 / 17,
    color: AppColors.ink,
  );
  static const TextStyle body = TextStyle(
    fontSize: 17,
    letterSpacing: _track17,
    fontWeight: FontWeight.w400,
    height: 22 / 17,
    color: AppColors.ink,
  );
  static const TextStyle bodyReading = TextStyle(
    fontSize: 17,
    letterSpacing: _track17,
    fontWeight: FontWeight.w400,
    height: 25 / 17,
    color: AppColors.ink,
  );
  static const TextStyle subhead = TextStyle(
    fontSize: 15,
    letterSpacing: _track15,
    fontWeight: FontWeight.w400,
    height: 20 / 15,
    color: AppColors.ink,
  );
  static const TextStyle subheadStrong = TextStyle(
    fontSize: 15,
    letterSpacing: _track15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    color: AppColors.ink,
  );
  static const TextStyle footnote = TextStyle(
    fontSize: 13,
    letterSpacing: _track13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
    color: AppColors.inkSecondary,
  );
  static const TextStyle footnoteStrong = TextStyle(
    fontSize: 13,
    letterSpacing: _track13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
    color: AppColors.ink,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    letterSpacing: _track12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    color: AppColors.inkSecondary,
  );

  /// A "kicker" is the small line of CAPITALS above a heading. The caller writes the text in capitals.
  static const TextStyle kicker = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 14 / 11,
    letterSpacing: 0.8,
    color: AppColors.inkSecondary,
  );

  /// Tab labels. Nothing in the app is smaller than 11, with one exception: these, on a phone (see
  /// [tabLabelSmallest]).
  static const TextStyle tabLabel = TextStyle(
    fontSize: 11,
    letterSpacing: _track11,
    fontWeight: FontWeight.w600,
    height: 13 / 11,
    color: AppColors.ink,
  );

  /// The smallest the tab labels are ever drawn, in points on the screen. Five words share the tab bar and the
  /// longest, "Looking For", is 65 wide at 11: on a phone it does not fit its pill at that size, so all five share a
  /// smaller one (about 10.5 on the 440-wide reference phone, 8.7 on a 393-wide iPhone, 8.1 on the 375-wide one;
  /// `fitTabLabels` in core/glass/glass_bar.dart). 6 is what a 320-wide screen needs (an iPhone SE with Display Zoom),
  /// so that no word is squeezed alone there. Below this they stop shrinking and the room around them does.
  static const double tabLabelSmallest = 6;

  // Numbers use "tabular figures": every digit is the same width, so a price or a countdown does not wobble.
  static const TextStyle price = TextStyle(
    fontSize: 20,
    letterSpacing: _track20,
    fontWeight: FontWeight.w700,
    height: 24 / 20,
    color: AppColors.ink,
    fontFeatures: _sameWidthDigits,
  );
  static const TextStyle priceSmall = TextStyle(
    fontSize: 17,
    letterSpacing: _track17,
    fontWeight: FontWeight.w700,
    height: 22 / 17,
    color: AppColors.ink,
    fontFeatures: _sameWidthDigits,
  );
  static const TextStyle countdown = TextStyle(
    fontSize: 22,
    letterSpacing: _track22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
    color: AppColors.ink,
    fontFeatures: _sameWidthDigits,
  );

  /// Text inside chrome (the fixed glass controls) stops growing at 130 % of the user's chosen text size, so a
  /// tab label can never push the tab bar apart. Everything else follows the user's setting to 200 %.
  static const double chromeMaxTextScale = 1.3;

  /// Above this text size a row that puts a label beside its value (a fact on a panel, a listing beside its Edit)
  /// puts one under the other instead, so the words get the row's whole width and are not squeezed into half of
  /// it. The same point at which the Services board becomes one column (spec 7).
  static const double stackRowsAbove = 1.3;
}

/// Spec 2.6: gaps, on a 4-point grid. A "point" is Flutter's layout unit; this phone draws 3 real pixels per point.
abstract final class AppSpace {
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s56 = 56;

  /// The page margin: content starts this far from the screen edge.
  static const double gutter = 20;

  /// The margin for glass controls (a little tighter than content).
  static const double chromeInset = 16;

  /// Between two cards in a row.
  static const double cardGap = 12;

  /// Between two rows on Home.
  static const double rowGap = 36;

  /// Between two groups on a grouped-list page (Account, Settings).
  static const double groupGap = 28;
}

/// Spec 2.6: corner sizes. "Squircle" corners (Apple's smooth corner) are drawn with Flutter's
/// RoundedSuperellipseBorder; plain corners with RoundedRectangleBorder.
abstract final class AppRadius {
  static const double paper = 3; // anything pinned to the board: paper is cut, not moulded
  static const double tag = 6;
  static const double thumb = 12;
  static const double field = 16;
  static const double tile = 18;
  static const double panel = 20;
  static const double feature = 22;
  static const double detail = 28;
  static const double sheet = 36;
}

/// Spec 2.6: shadows. Light comes from the upper left, everywhere. A surface has a shadow OR an outline, never
/// both. Glass uses the package's own shadow and is not listed here.
abstract final class AppShadows {
  static const List<BoxShadow> button = <BoxShadow>[
    BoxShadow(color: Color(0x66002F87), offset: Offset(0, 6), blurRadius: 16, spreadRadius: -6),
  ];
  static const List<BoxShadow> book = <BoxShadow>[
    BoxShadow(color: Color(0x59011F55), offset: Offset(0, 10), blurRadius: 18, spreadRadius: -8),
  ];
  // Paper and pins sit on the tan cork, so their shadows are the cork's warm brown, rgb(40, 25, 5) (the original
  // board's), not the blue the rest of the app's shadows are made of. Offsets and blurs are unchanged.
  static const List<BoxShadow> paper = <BoxShadow>[
    BoxShadow(color: Color(0x47281905), offset: Offset(0, 1), blurRadius: 1), // 28 %
    BoxShadow(color: Color(0x80281905), offset: Offset(0, 8), blurRadius: 14, spreadRadius: -6), // 50 %
  ];
  static const List<BoxShadow> pin = <BoxShadow>[
    BoxShadow(color: Color(0x66281905), offset: Offset(2, 4), blurRadius: 5), // 40 %
  ];
  static const List<BoxShadow> frame = <BoxShadow>[
    BoxShadow(color: Color(0x8C000000), offset: Offset(0, 18), blurRadius: 40, spreadRadius: -12),
  ];
  static const List<BoxShadow> lift = <BoxShadow>[
    BoxShadow(color: Color(0x38011F55), offset: Offset(0, 12), blurRadius: 32, spreadRadius: -8),
  ];

  /// The soft shadow a SOLID stand-in for glass gets, so it still floats above the page.
  static const List<BoxShadow> solidChrome = <BoxShadow>[
    BoxShadow(color: Color(0x29000A28), offset: Offset(0, 6), blurRadius: 18, spreadRadius: -6),
  ];
}

/// Spec 4.0: the sizes of the shell - the frame every screen sits inside.
abstract final class AppMetrics {
  /// The header row: account button, title pill, settings button.
  static const double headerHeight = 52;

  /// The optional second row under the header (Home's search row, Services' jump strip).
  static const double secondRowHeight = 64;
  static const double secondRowTopGap = 6;
  static const double secondRowBottomGap = 10;

  /// Round glass buttons and the controls in the second row.
  static const double controlSize = 48;

  static const double titlePillHeight = 40;
  static const double titlePillMinWidth = 96;
  static const double titlePillSidePadding = 20;

  /// The least room each side of a title in its pill, where the bar leaves a long title too little for the usual 20.
  /// (12 until the simulator review of 2026-12-17: 8 keeps every tab's title whole 8 points from the bell at 375.)
  static const double titlePillTightSidePadding = 8;

  /// The least room between a title's pill and the round buttons beside it, once the title has too little room for
  /// its usual sides (a 375-wide phone left "Bounty Board" touching the bell).
  static const double titlePillButtonGap = 8;

  /// The blue disc inside the account button.
  static const double avatarDisc = 36;

  /// The floating tab bar.
  static const double tabBarHeight = 64;
  static const double tabBarSideInset = 20;

  /// How far the row of tabs is inset from each end of the pill. The glass package's default is 4, but it insets
  /// only the row of plain labels and not the selected tab's white copy drawn over the pill, so with five tabs the
  /// two copies of an end tab's label sat 3 points apart ("Bookmarks" read as "3ookmarks", simulator capture
  /// srs-s1/11, 2026-10-25). At 0 both copies line up exactly.
  static const double tabBarRowPadding = 0;

  /// The corner radius of the selected tab's pill. A full capsule (28 on the 56-tall pill) curves in so far at
  /// the bottom that, in a fifth of the bar, it cut the foot of the "B" in "Bookmarks" (simulator capture
  /// srs-s1/11, 2026-10-25); at 22 the pill still reads as a pill and the longest label sits inside it.
  static const double tabIndicatorRadius = 22;

  /// How far the selected tab's pill stops short of the edges of its fifth of the bar (the glass package's own
  /// number; the solid stand-in draws the same).
  static const double tabPillInset = 4;

  /// The least room on each side of the longest tab label inside the selected tab's pill. The labels are drawn at
  /// the largest size that leaves it (the reference phone leaves 5.1 at the normal 11 points).
  static const double tabLabelPillAir = 5;

  /// The same on the bar the Post button narrows, where a selected tab's pill is nearly its whole fifth and "Looking
  /// For" nearly fills it: 1.5, which with [tabIndicatorRadiusNarrow]'s squarer corners keeps every letter on the pill.
  static const double tabLabelNarrowPillAir = 1.5;

  /// The pill's corners there, for "Looking For": at 22 they would cut the foot of the "L" and the "r". ("Services",
  /// a shorter word at the bar's round end, keeps 22: a squarer pill would stick out of that end.)
  static const double tabIndicatorRadiusNarrow = 18;

  /// The least distance between an end of the bar and the first or last label. The bar's ends are round, and at
  /// the labels' height the glass has already curved about 6 points in, so a label nearer than this touches the rim.
  /// It matters where the Post button narrows the bar: there the labels are set clear of both ends and of
  /// the selected tab's pill (`tabLabelShifts` in core/glass/glass_bar.dart).
  static const double tabBarEndAir = 8;

  /// How far the tab bar's bottom edge floats above the bottom of the screen.
  static const double tabBarBottomGap = 20;

  /// The same in a tab of Safari 26 or newer on an iPhone. There the page ends 16 points above Safari's floating
  /// address bubble (measured on iOS 26.5, 2026-12-23), so 20 more left 36 points of empty page between the two. At 4
  /// the bar ends 20 above the bubble, as far as it keeps from the screen's sides. Not in older Safaris or other
  /// browsers: they have a solid toolbar at the page's foot, and 4 above that would look stuck to it
  /// (core/backend/browser_window.dart).
  static const double tabBarBottomGapInBrowserTab = 4;

  /// How far up from the bottom of the screen the tab bar reaches: the pill (64) and the gap under it (20).
  static const double tabBarReach = tabBarHeight + tabBarBottomGap;

  /// THE SOFT EDGE. Content scrolls under the floating bars, but it is never readable there: a solid cover in
  /// the page colour hides everything behind the bars, then fades away over these 16 points past the bar's
  /// edge (core/widgets/chrome_backing.dart). A page's content starts, and ends, just outside those 16 points,
  /// so at rest nothing is ever dimmed. (It was 24 until review round 2: the longer fade read as a grey band.)
  static const double chromeFade = 16;

  /// Space to leave under the last thing on a page so the tab bar never covers it: the bar and its gap (84) and
  /// the soft edge (16). Add the phone's bottom safe area to it.
  static const double contentBottomAllowance = tabBarReach + chromeFade;

  // Icon sizes (spec 2.7).
  static const double tabIcon = 26;
  static const double chromeIcon = 24;
  static const double discIcon = 20;

  /// The smallest tap area allowed (spec 7): 44 x 44, even when the thing drawn is smaller.
  static const double minTapTarget = 44;

  /// The turning logo beside words that say what is loading ("Opening LCM…"): the picture has clear space
  /// around its arrows, so at 22 they look the size of the plain spinner it replaced (iOS's, 20 across).
  static const double spinnerInline = 22;

  /// The turning logo alone in the middle of an empty page (web/index.html draws it at this size too, while the
  /// app downloads).
  static const double spinnerPage = 96;
}

/// Spec 4.3, 4.5 and 4.6: the sizes of the listing cards and of the pages they open.
abstract final class AppCards {
  // Feature card (row 01): a big picture with the title under it.
  static const double featureWidth = 260;
  static const double featureTileHeight = 214;

  // Standard card: every ordinary row.
  static const double standardWidth = 172;
  static const double standardTileHeight = 142;

  // Standard card in a two-column grid (search results, "See all").
  static const double gridWidth = 194;
  static const double gridTileHeight = 160;

  /// How much lower the right-hand column of a grid sits, so the grid does not look like a spreadsheet.
  static const double gridStagger = 24;

  // Ticket (row 03, auctions): a square picture on the left, the countdown on the right.
  static const double ticketWidth = 300;
  static const double ticketHeight = 112;
  static const double ticketPadding = 14;
  static const double timeBarHeight = 4;

  // Shelf card (row 04, textbooks): a book cover standing on its own.
  static const double shelfWidth = 124;
  static const double shelfCoverHeight = 166;

  /// Between a picture and the words under it.
  static const double tileToText = 10;

  /// The save (bookmark) disc on a picture: 36 across inside a 44 tap area, 8 in from the corner.
  static const double saveDisc = 36;
  static const double saveDiscInset = 8;

  /// An "inset chip": the flat chip used inside sheets and forms. 36 tall inside a 44 tap row.
  static const double insetChipHeight = 36;
  static const double insetChipPadding = 14;

  // The listing's own page.
  static const double detailTileHeight = 364;

  /// How far the text panel rides up over the bottom of the picture.
  static const double detailPanelOverlap = 28;
  static const double actionBarHeight = 72;
  static const double actionBarBottomGap = 28;
  static const double actionBarInnerGap = 8;

  /// The buttons inside the action bar, and the round stepper buttons in the bid sheet.
  static const double actionButton = 56;

  /// The round Post button beside the tab bar, and the gap between the two.
  static const double postButton = 64;
  static const double postButtonGap = 8;

  /// Rows on a form or a facts list.
  static const double formRow = 56;
  static const double factRow = 52;
  static const double sortRow = 48;

  /// One column of numbers in a card's small table of counts (the dashboard's Matching card): wide enough for its
  /// heading ("Out of date") on one line.
  static const double countColumn = 72;

  /// The message box in the message sheet.
  static const double messageBox = 120;

  // Account (spec 4.11): the three number panels, the "My listings" rows and their small pictures.
  static const double statPanelHeight = 76;
  static const double myListingRow = 88;
  static const double myListingThumbWidth = 72;
  static const double myListingThumbHeight = 60;
  static const double verifiedChipHeight = 32;

  /// Account's big avatar disc.
  static const double profileDisc = 96;

  /// Settings (spec 4.12): the small square tile an icon sits in, and the corner of that tile.
  static const double settingsIconTile = 32;
  static const double settingsIconTileRadius = 9;

  /// A segmented control (Saved's sort): 36 tall inside a 44 tap area.
  static const double segmentedHeight = 36;

  /// Saved's stacked auction tickets are as wide as the page between its gutters (spec 4.10).
  static const double savedTicketWidth = 400;

  // SRS slice 4 (spec 4.14): Chat Archives, a conversation, the count badges and the notification banner.

  /// One conversation's row in Chat Archives: at least this tall (it grows with large text).
  static const double chatRow = 76;

  /// The picture or initials at the start of a chat row.
  static const double chatAvatar = 48;

  /// Each button the swipe reveals at the end of a chat row (Pin or Unpin, Delete).
  static const double swipeAction = 84;

  /// A message bubble is at most this share of the page's width, so the side it sits on is always clear.
  static const double bubbleMaxShare = 0.78;

  /// The corner of a message bubble.
  static const double bubbleRadius = 18;

  /// The round Send button beside the conversation's text box, and the box's least height.
  static const double sendButton = 44;

  /// The smallest a count badge is (one digit); more digits make it wider, never taller.
  static const double countBadge = 18;

  /// The white ring around a count badge, so it reads on the blue tab pill as well as on white glass.
  static const double countBadgeRing = 2;

  /// The notification banner's least height.
  static const double bannerHeight = 72;
}

/// Hefker meals (features/listings/meals), added 2026-12-16: Home's "Meals today" row and the meal pass a student
/// shows at the cafeteria counter. Every colour here is one the app already has, given the name of its job on the
/// pass, so the pass can be recoloured in one place.
abstract final class AppMeals {
  /// The ground the pass lies on: the sign-in screen's deep blue, so the white ticket and the notches cut in its
  /// sides stand out at arm's length and in sunlight (white on it reads at 11.96 or better).
  static const LinearGradient passGround = AppGate.background;

  /// The ticket's paper.
  static const Color passPaper = AppColors.surface;

  /// The band across the top of a pass that is good: "Active" green, with white words (6.61).
  static const Color passBand = AppColors.success;

  /// The same band once the release time has passed: grey, with white words (8.86), so "over" is plain at a glance.
  static const Color passBandOver = AppColors.inkSecondary;

  /// The disc of the student who gives (Lander blue) and of the student who receives (green), white letters on both.
  static const Color giverDisc = AppColors.brandBlue;
  static const Color receiverDisc = AppColors.success;

  /// Both discs on a pass that is over.
  static const Color discOver = AppColors.inkTertiary;

  /// The widest the ticket grows, the radius of the two notches where it tears, and its corners.
  static const double passWidth = 400;
  static const double passNotch = 11;
  static const double passCorner = AppRadius.panel;

  /// A student's disc on the pass.
  static const double passDisc = 64;

  /// The button under the ticket ("Open chat"): white on the deep blue, the main button's colours swapped.
  static const double passButton = 52;

  /// One meal on Home's row: its least height, its width in the phone's sideways row, the narrowest it is in the
  /// laptop's line, and the round mark at its start.
  static const double stubHeight = 68;
  static const double stubWidth = 300;
  static const double stubDeskLeast = 300;

  /// The narrowest a laptop's stub is while one of the line has two buttons (Chat and Pass): room for "Lunch from"
  /// and a short name beside them (2026-12-17: at 300 the name was cut).
  static const double stubDeskLeastTwoButtons = 360;
  static const double stubMark = 36;
}

/// The desktop dashboards: the sizes of the console a laptop or desktop browser gets in place of the phone layout
/// (features/admin/presentation/dashboard_desktop.dart). Not in the phone's design spec: added 2026-12-02, when the
/// dashboards were given a layout of their own for a mouse and a keyboard.
abstract final class AppDesk {
  /// From this window width up the dashboards and the status page use the desktop layout. Below it (a phone, a
  /// narrow window) they use the phone layout. 1024 is the narrowest window every table still fits in.
  static const double from = 1024;

  /// The rail down the left side: this wide with its words, from [railWideFrom] up...
  static const double railWide = 232;

  /// ...and this wide, icons only, in a narrower window, so the tables keep the room.
  static const double railNarrow = 72;
  static const double railWideFrom = 1200;

  /// The widest a page's content grows, in the middle of what the rail leaves.
  static const double maxContent = 1360;

  /// The margin each side of a page's content, and the wider one from [gutterRoomyFrom] up.
  static const double gutter = 24;
  static const double gutterRoomy = 32;
  static const double gutterRoomyFrom = 1360;

  /// One row of the rail's navigation: short enough that all fourteen pages show at once in a laptop window 900
  /// points tall. In a shorter window the list scrolls under the dashboard's name.
  static const double navItem = 32;

  /// Buttons, menus and the boxes of a toolbar: all one height, so a toolbar is one straight line.
  static const double control = 36;

  /// A small button at the end of a table row.
  static const double rowControl = 30;

  /// A table's row (at least; a cell that wraps makes its row taller) and its header.
  static const double tableRow = 48;
  static const double tableHead = 36;

  /// The gap between two columns of a table, and the margin at each end of a row.
  static const double tableGap = 16;
  static const double tableSide = 16;

  /// One fact on a panel: the phone's row is 52 tall for a thumb; a mouse needs less.
  static const double factRow = 36;

  /// One column of numbers in a panel's small table of counts: the phone's is 72, for larger type.
  static const double countColumn = 64;

  /// A box to type in.
  static const double field = 40;

  /// A stat tile on the Overview (at least), and a chart's bars.
  static const double tile = 112;
  static const double chart = 132;

  /// The widest a dialog's column of words runs, and the margin around it inside the dialog.
  static const double dialogWidth = 520;
  static const double dialogPadding = 28;

  /// The outline of whatever the keyboard is on: two points, [AppColors.brandBlueBright], this far outside it.
  static const double focusRing = 2;
  static const double focusGap = 2;

  /// The status page's two columns together.
  static const double statusWidth = 960;

  /// The widest a column of reading runs on a page that is not a dashboard (a service's ratings, a text box to write
  /// a rating in), so a line stays short enough to read in a laptop's window.
  static const double readingWidth = 640;

  /// The logo at the top of the rail: this tall. The whole banner when the rail shows its words (about 166 wide),
  /// the arrow cycle alone, this square, when the rail is icons only.
  static const double logo = 32;

  /// The grip set into the students' rail's right edge that hides the rail and shows it again; the radius of its two
  /// rounded corners; and the square its arrow is drawn in, under the mouse or the keyboard.
  static const Size railGrip = Size(10, 64);
  static const double railGripRadius = 5;
  static const double railGripArrow = 12;

  /// The phone's glass tab bar, drawn at the bottom of a laptop's window while the students' rail is hidden: the
  /// width of the reference phone it was made for, so it looks as it does there.
  static const double glassBarWidth = 440;
}

/// Spec 4.1: the sign-in gate. Deep blue at the top shading to Lander blue, with three drawn pictures drifting
/// behind a glass card.
abstract final class AppGate {
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[AppColors.brandBlueDeep, AppColors.brandBlue],
  );

  /// The white border round each drifting picture.
  static const double tileBorder = 4;

  /// How far a picture drifts from its resting place, either way.
  static const double drift = 10;

  /// How long one lap of each picture's drift takes, in seconds, in the order the gate hangs them (the book, the
  /// headphones, the lamp): three different primes, so the three never move in step.
  static const List<int> driftSeconds = <int>[23, 31, 37];

  /// The field's outline when the address is refused.
  static const double errorOutline = 2;
}

/// Spec 2.7: the icons the shell uses. Outline when off, filled when on.
abstract final class AppIcons {
  // The whiteboard drew a handshake for Services, a house for Home and a bookmark for Saved (now Bookmarks). Never
  // a heart. The SRS adds two tabs: a magnifying glass for the Bounty Board (manage_search, a magnifier over lines,
  // so it is not mistaken for Home's plain search button) and a chat bubble for the Chat Archives.
  static const IconData servicesOff = Icons.handshake_outlined;
  static const IconData servicesOn = Icons.handshake_rounded;
  static const IconData bountiesOff = Icons.manage_search_outlined;
  static const IconData bountiesOn = Icons.manage_search_rounded;
  static const IconData homeOff = Icons.home_outlined;
  static const IconData homeOn = Icons.home_rounded;
  static const IconData chatsOff = Icons.chat_bubble_outline_rounded;
  static const IconData chatsOn = Icons.chat_bubble_rounded;
  static const IconData savedOff = Icons.bookmark_border_rounded;
  static const IconData savedOn = Icons.bookmark_rounded;

  static const IconData settings = Icons.settings_outlined;
  static const IconData filters = Icons.tune_rounded;
  static const IconData search = Icons.search_rounded;
  static const IconData add = Icons.add_rounded;
  static const IconData back = Icons.arrow_back_ios_new_rounded;
  static const IconData close = Icons.close_rounded;
  static const IconData chevron = Icons.chevron_right_rounded;
  static const IconData verified = Icons.verified_rounded;
  static const IconData error = Icons.error_rounded;
  static const IconData tick = Icons.check_rounded;
  static const IconData clear = Icons.cancel_rounded;
  static const IconData minus = Icons.remove_rounded;
  static const IconData message = Icons.chat_bubble_outline_rounded;
  static const IconData pickup = Icons.place_outlined;
  static const IconData recent = Icons.history_rounded;
  static const IconData done = Icons.check_circle_rounded;

  /// Choosing a photo for a listing, and changing the one chosen.
  static const IconData addPhoto = Icons.add_photo_alternate_outlined;
  static const IconData photo = Icons.photo_library_outlined;

  /// A pushpin: a business the student pinned on the corkboard (filled), and the "Pin" button before it is (outline).
  static const IconData pinned = Icons.push_pin_rounded;
  static const IconData pin = Icons.push_pin_outlined;

  // Account and Settings rows (spec 4.11, 4.12). All drawn in one colour on the Settings page.
  static const IconData edit = Icons.edit_rounded;
  static const IconData signOut = Icons.logout_rounded;
  static const IconData email = Icons.alternate_email_rounded;
  static const IconData major = Icons.school_outlined;
  static const IconData classYear = Icons.calendar_today_outlined;
  static const IconData appearance = Icons.blur_on_rounded;
  static const IconData bids = Icons.gavel_rounded;
  static const IconData priceDrop = Icons.trending_down_rounded;
  static const IconData haptics = Icons.vibration_rounded;
  static const IconData about = Icons.info_outline_rounded;
  static const IconData team = Icons.groups_outlined;
  static const IconData demoData = Icons.science_outlined;
  static const IconData server = Icons.cloud_outlined;

  // SRS slice 2: deleting a listing, the camera, an auction's end time, a listing that is no longer available,
  // and the Demo controls in Settings (the pretend connection and the clock jump).
  static const IconData delete = Icons.delete_outline_rounded;
  static const IconData camera = Icons.photo_camera_outlined;
  static const IconData endTime = Icons.schedule_rounded;
  static const IconData unavailable = Icons.visibility_off_outlined;
  static const IconData connection = Icons.wifi_rounded;
  static const IconData clockJump = Icons.fast_forward_rounded;

  /// Demo controls' Time of day: the practice clock set to a day and a time.
  static const IconData clock = Icons.schedule_rounded;

  /// A trade's pass: the two meals go both ways.
  static const IconData tradeBothWays = Icons.swap_horiz_rounded;

  /// Food: the Meal menu's rail line and section (a sun read as brightness).
  static const IconData mealMenu = Icons.restaurant_rounded;

  // Signing in and the create-an-account wizard.
  static const IconData username = Icons.person_outline_rounded;
  static const IconData college = Icons.account_balance_outlined;
  static const IconData demoPerson = Icons.person_rounded;

  // SRS slice 3: services (create, the Business Owner chip), the admin dashboard (its role, the review queue,
  // approve and turn down) and the Bookmarks tabs.
  static const IconData createService = Icons.add_business_outlined;
  static const IconData businessOwner = Icons.storefront_rounded;
  static const IconData admin = Icons.admin_panel_settings_outlined;
  static const IconData reviewQueue = Icons.pending_actions_rounded;
  static const IconData approve = Icons.check_circle_outline_rounded;
  static const IconData reject = Icons.block_rounded;
  static const IconData items = Icons.sell_outlined;
  static const IconData services = Icons.handshake_outlined;

  // SRS slice 4: the notification bell, sending a message, pinning a chat, and a message that did not send.
  static const IconData notifications = Icons.notifications_none_rounded;
  static const IconData notificationsOn = Icons.notifications_rounded;
  static const IconData send = Icons.arrow_upward_rounded;
  static const IconData retry = Icons.refresh_rounded;
  static const IconData unpin = Icons.push_pin_rounded;

  // SRS slice 5: the Bounty Board (post a request, claim one, settle one, take one down) and ratings.
  static const IconData postRequest = Icons.post_add_rounded;
  static const IconData claim = Icons.front_hand_outlined;
  static const IconData settle = Icons.task_alt_rounded;
  static const IconData takeDown = Icons.remove_circle_outline_rounded;
  static const IconData rating = Icons.star_rounded;
  static const IconData ratingOff = Icons.star_border_rounded;

  /// A choice not yet made in a list where one is picked (who helped you, when settling a request).
  static const IconData choiceOff = Icons.radio_button_unchecked_rounded;

  // The desktop dashboards' rail and menus (2026-12-02). The other sections reuse icons above: the cloud for AWS,
  // the college, the group, the price tag, the review queue, the flask, the clock-with-arrow.
  static const IconData overview = Icons.space_dashboard_outlined;
  static const IconData health = Icons.monitor_heart_outlined;
  static const IconData signIns = Icons.key_outlined;
  static const IconData figures = Icons.bar_chart_rounded;
  static const IconData openPage = Icons.open_in_new_rounded;

  /// College staff, who join by a developer's invitation (2026-12-20): the rail's page and its button.
  static const IconData staffInvite = Icons.person_add_alt_outlined;

  // The dashboards' marketplace pages (2026-12-13): Categories, Rules, a Looking For post, and the two arrows that
  // move a category up or down its list.
  static const IconData categories = Icons.category_outlined;
  static const IconData rules = Icons.rule_rounded;
  static const IconData lookingFor = Icons.manage_search_rounded;
  static const IconData moveUp = Icons.arrow_upward_rounded;
  static const IconData moveDown = Icons.arrow_downward_rounded;

  /// The small arrow on a button that opens a menu.
  static const IconData menuDown = Icons.expand_more_rounded;

  // Hefker meals (2026-12-16): lunch (a sun) and dinner (a moon) on Home's row, the meal pass, and the arrow from
  // the student who gives to the student who receives.
  static const IconData lunch = Icons.light_mode_outlined;
  static const IconData dinner = Icons.dark_mode_outlined;
  static const IconData mealPass = Icons.confirmation_number_outlined;
  static const IconData handOver = Icons.arrow_forward_rounded;
}

/// Spec 6: how long things take to move, and the shape of the movement (its "curve").
abstract final class AppMotion {
  /// A card or button being pressed.
  static const Duration press = Duration(milliseconds: 120);
  static const Curve pressCurve = Curves.easeOut;

  /// One thing fading into another (changing tab).
  static const Duration fade = Duration(milliseconds: 220);
  static const Curve fadeCurve = Curves.easeInOut;

  /// Something sliding or changing colour (the glass tint between Home and Services).
  static const Duration move = Duration(milliseconds: 300);
  static const Curve moveCurve = Curves.easeInOutCubic;

  /// A picture travelling from one screen to the next.
  static const Duration travel = Duration(milliseconds: 420);
  static const Curve travelCurve = Curves.easeInOutCubicEmphasized;

  /// What every movement becomes when the iPhone's "Reduce Motion" is on: a plain 200 ms cross-fade.
  static const Duration reduced = Duration(milliseconds: 200);

  /// The loading logo's movement, over and over: one smooth full turn, then a short rest. brand_spinner.dart draws
  /// it; web/index.html moves it the same way while the app downloads.
  static const Duration spin = Duration(milliseconds: 1700);
  static const Cubic spinCurve = Cubic(.6, 0, .3, 1);

  /// How far a new tab page rises as it fades in.
  static const double tabRise = 8;
}
