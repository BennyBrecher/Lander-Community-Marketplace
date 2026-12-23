// Every word a student reads about meals, written once: the times, Home's row, the give sheet, the pass, the two
// questions that ask first, the line LCM writes in the chat, and the practice copy's refusals. Plain functions with
// no screen in them, so a test checks each one.
//
// Times are printed on the college's wall clock (college_time.dart), like the app's other times: "4:30 PM".
//
// A sentence that can wrap (a toast, a question, a line in a chat) keeps its time on one line: where it ends with
// the time, its last space is the kind a line never breaks at ([keepLastTwo]); where the time is in its middle, the
// time's own space is ([unbroken]). So no line ever ends "... until 10:30" with "PM." alone under it.
import '../../../../core/backend/backend.dart';
import '../../../../core/demo/outcome.dart';
import '../../../../core/util/words.dart';
import 'college_time.dart';
import 'meal.dart';
import 'meal_asks.dart';

const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

// ─── Times and days ───────────────────────────────────────────────────────────

/// "4:30 PM": [moment] on the college's wall clock.
String mealClock(DateTime moment) {
  final CollegeWall wall = collegeWall(moment);
  return '${_hour12(wall.hour)}:${_two(wall.minute)} ${wall.hour < 12 ? 'AM' : 'PM'}';
}

/// "6:14:07 PM": the same with its seconds, for the pass's moving clock.
String mealClockWithSeconds(DateTime moment) {
  final CollegeWall wall = collegeWall(moment);
  return '${_hour12(wall.hour)}:${_two(wall.minute)}:${_two(wall.second)} ${wall.hour < 12 ? 'AM' : 'PM'}';
}

int _hour12(int hour) => hour % 12 == 0 ? 12 : hour % 12;

String _two(int n) => n.toString().padLeft(2, '0');

/// "Wednesday".
String mealWeekday(MealDay day) => _weekdays[day.weekday - 1];

/// "Wednesday, December 9": the day as the pass prints it.
String mealDayWords(MealDay day) => '${mealWeekday(day)}, ${_months[day.month - 1]} ${day.day}';

/// "Wed 9 Dec": the day in the short form the app's chats use.
String mealShortDay(MealDay day) =>
    '${mealWeekday(day).substring(0, 3)} ${day.day} ${_months[day.month - 1].substring(0, 3)}';

/// "today's lunch", "tonight's dinner": the meal while its day is still today.
String mealOfToday(MealType type) => type == MealType.dinner ? "tonight's dinner" : "today's lunch";

/// "Wednesday's dinner": the meal by its weekday, for words that are read on another day too.
String mealOfDay(MealType type, MealDay day) => "${mealWeekday(day)}'s ${type.word}";

// ─── Home's row ───────────────────────────────────────────────────────────────

const String mealsRowTitle = 'Meals today';
const String giveMealAction = 'Give my meal';
const String claimAction = 'Claim';
const String takeBackAction = 'Take back';
const String passAction = 'Pass';
const String chatAction = 'Chat';

/// A student's name as a stub of the row has room for it: the first name and the last name's first letter ("Dov
/// B."), the way the approved sketch of the pass wrote names. A name of one word (a username) stays whole. The
/// pass, the chat and the notices give the whole name.
String shortName(String name) {
  final List<String> words = name.trim().split(RegExp(r'\s+')).where((String w) => w.isNotEmpty).toList();
  if (words.length < 2) return name.trim();
  // The initial never stands alone on a line ("Lunch for Shmuel" / "T." at 375, 2026-12-21).
  return '${words.first}\u00A0${words.last[0].toUpperCase()}.';
}

/// "Lunch from Dov B.": another student's meal.
String mealFromWords(MealOffer offer) => '${offer.type.label} from ${shortName(offer.giver.name)}';

/// "until 4:30 PM": under another student's meal.
String mealUntilWords(MealOffer offer) => 'until ${mealClock(offer.releaseAt)}';

/// "Your lunch": the student's own meal.
String yourMealWords(MealOffer offer) => 'Your ${offer.type.word}';

/// Under the student's own meal: still up (nobody has it yet), or who claimed it.
String yourMealStateWords(MealOffer offer) => offer.claimer == null
    ? 'Up until ${mealClock(offer.releaseAt)}'
    : 'Claimed by ${shortName(offer.claimer!.name)}';

/// "Yours until 4:30 PM": under a meal the student claimed.
String yoursUntilWords(MealOffer offer) => 'Yours until ${mealClock(offer.releaseAt)}';

/// The row's one line when nobody is giving a meal: what it says, the words that are a link, and its full stop. The
/// link opens the Looking For form with Meal and "Ask for a meal" chosen, so it says that, as the form and the
/// chooser do, in both builds (2026-12-20; it said "Post a request").
const String noMealsWords = 'Nobody is giving a meal right now. Want one? ';
const String noMealsLinkOnServer = 'Ask for a meal';
const String noMealsLinkInPractice = 'Ask for a meal';
const String noMealsLink = usesServer ? noMealsLinkOnServer : noMealsLinkInPractice;
const String noMealsEnd = '.';

// ─── Giving ───────────────────────────────────────────────────────────────────

const String giveSheetTitle = 'Give my meal';
const String giveSheetIntro = 'The first student to claim it gets it. At its release time an unclaimed meal is free for '
    'everyone, so giving and claiming both stop then.';
const String chooseMealWords = 'Choose a meal';

/// "Give my lunch": the sheet's button once a meal is picked.
String giveButtonWords(MealType type) => 'Give my ${type.word}';

/// "Free for everyone at 4:30 PM": under a meal in the sheet.
/// "at" and the time hold together (round 4 R5: "12:40" and "PM." were split at 390).
String releasedAtWords(MealPeriod period) => 'Free for everyone at\u00A0${unbroken(mealClock(period.releaseAt))}';

/// "You already gave today's lunch.": under a meal in the sheet that cannot be given again, and the refusal.
String alreadyGaveWords(MealType type) => 'You already gave ${mealOfToday(type)}.';

/// "Your lunch is up until 4:30 PM.": the toast once it is given.
String mealIsUpWords(MealType type, DateTime releaseAt) =>
    keepLastTwo('Your ${type.word} is up until ${mealClock(releaseAt)}.');

// ─── Taking a meal back, and releasing one ────────────────────────────────────

String takeBackTitle(MealOffer offer) => 'Take your ${offer.type.word} back?';
String takeBackMessage(MealOffer offer) => keepLastTwo(
      'Nobody has claimed it. It comes off Home, and you can give it again before ${mealClock(offer.releaseAt)}.',
    );
const String takeBackConfirm = 'Take it back';
const String takeBackCancel = 'Leave it up';
const String takeBackNotDone = 'Not taken back';
String tookBackToast(MealOffer offer) => 'Your ${offer.type.word} is yours again.';

const String releaseAction = 'Release this meal';
const String releaseTitle = 'Release this meal?';
String releaseMessage(MealPass pass) =>
    "${pass.giver.name}'s ${pass.type.word} goes back up for someone else until "
    '${unbroken(mealClock(pass.goodUntil))}, and ${pass.giver.name} is told.';
const String releaseConfirm = 'Release it';
const String releaseCancel = 'Keep it';
const String releaseNotDone = 'Not released';
String releasedToast(MealPass pass) =>
    keepLastTwo('Released. It is up for someone else until ${mealClock(pass.goodUntil)}.');

// ─── The pass ─────────────────────────────────────────────────────────────────

const String passTitle = 'Meal pass';
const String passClaimedWord = 'Claimed';
const String passOverWord = 'Over';
const String passGivesWord = 'gives';
const String passReceivesWord = 'receives';
const String passClaimedAtLabel = 'Claimed at';
const String passGoodUntilLabel = 'Good until';
const String passEndedAtLabel = 'Ended at';
const String passRightNowLabel = 'Right now';
const String passClockNote = 'The clock keeps moving, so a saved screenshot is easy to spot.';
const String openChatAction = 'Open chat';

/// True once [now] has reached the pass's release time: the pass is over.
bool passIsOver(MealPass pass, DateTime now) => !now.isBefore(pass.goodUntil);

/// The pass's one sentence: "Eli Birnbaum gave tonight's dinner to Noam Sternberg." while the pass is good, and by
/// the weekday once it is over ("... gave Wednesday's dinner to ..."). Each name is kept on one line (its spaces
/// are the kind a line never breaks at), so the sentence never ends with a surname alone on its last line.
String passSentence(MealPass pass, DateTime now) {
  // A trade's pass says what the reader picks up, and under whose name (no "gave", which reads like a claim).
  if (pass.isTrade) return passPickUpWords(pass);
  final String meal = passIsOver(pass, now) ? mealOfDay(pass.type, pass.day) : mealOfToday(pass.type);
  return '${unbroken(pass.giver.name)} gave $meal to ${unbroken(pass.receiver.name)}.';
}

/// Under a name on a trade's pass: what that student gives ("gives Baked Ziti"; "gives their lunch" when the dish is
/// not known).
String passGivesDishWords(String? dish, MealType type) => dish == null ? 'gives their ${type.word}' : 'gives $dish';

/// The band's word: "Traded" on a trade's pass, "Claimed" on any other (P11, 2026-12-20).
String passStateWord(MealPass pass) => pass.isTrade ? 'Traded' : passClaimedWord;

/// "Traded at" or "Claimed at".
String passAtLabel(MealPass pass) => pass.isTrade ? 'Traded at' : passClaimedAtLabel;

/// A trade's other side, under the reader's own line: "Eitan Roth picks up your Teriyaki Salmon under your name."
/// [gave] is the dish the reader gave, or null when it is not known ("your lunch"). No pronoun is guessed.
String passOtherSideWords(MealPass pass, String? gave) =>
    '${unbroken(pass.giver.name)} picks up your ${gave ?? pass.type.word} under your name.';

/// "10:30 PM tonight", "4:30 PM today": beside "Good until".
String passGoodUntilWords(MealPass pass) =>
    '${mealClock(pass.goodUntil)} ${pass.type == MealType.dinner ? 'tonight' : 'today'}';

/// Under the facts of a pass that is over: after the release time nobody needs one.
String passOverNote(MealPass pass) =>
    'This pass is over. Since ${unbroken(mealClock(pass.goodUntil))} ${pass.type.word} is free for everyone, '
    'with no pass.';

/// What the pass page says when the pass cannot be shown, over its reason.
const String passNotShownTitle = 'No pass to show';

// ─── The chat ─────────────────────────────────────────────────────────────────

/// The word in front of a meal chat's title: "Meal · Lunch, Tue 29 Sep".
const String mealChatLabel = 'Meal';

/// "Lunch, Tue 29 Sep": what a meal's chat is about.
String mealChatTitle(MealType type, MealDay day) => '${type.label}, ${mealShortDay(day)}';

/// The line LCM writes in the two students' chat when a meal is claimed. Nobody types it. "Dov Brenner gave Tuesday's
/// dinner to Ari Tennenbaum. Claimed 6:42 PM."
String claimedLine({
  required String giver,
  required String receiver,
  required MealType type,
  required MealDay day,
  required DateTime claimedAt,
}) =>
    keepLastTwo('$giver gave ${mealOfDay(type, day)} to $receiver. Claimed ${mealClock(claimedAt)}.');

/// The line LCM writes when the student who claimed a meal releases it.
String releasedLine({
  required String receiver,
  required MealType type,
  required MealDay day,
  required DateTime releaseAt,
}) =>
    keepLastTwo(
        '$receiver released ${mealOfDay(type, day)}. It is up for a claim again until ${mealClock(releaseAt)}.');

// ─── Dishes ───────────────────────────────────────────────────────────────────

/// The give sheet's dish question, and its first choice.
const String whatDidYouOrderWords = 'What did you order?';
const String notSureWords = 'Not sure';

/// The ask's dish question, and its first choice.
const String whichDishWords = 'Which dish?';
const String anyDishWords = 'Any dish';

/// The trade's two questions, and the "want" question's first choice.
const String iHaveWords = 'I have';
const String iWantWords = 'I want';
const String anythingElseWords = 'Anything else';
const String chooseDishWords = 'Choose a dish';

/// "Lunch · Teriyaki Salmon", or "Lunch" when the giver did not say.
String mealWithDish(MealType type, String? dish) => dish == null ? type.label : '${type.label} · $dish';

/// What a list of today's dishes says when the college has none for that meal.
String noDishesWords(MealType type) => 'No ${type.word} dishes are listed for today.';

// ─── Home's row: the three kinds of meal, and the way in ──────────────────────

/// The small label on each kind of card.
const String freeLabel = 'Free';
const String tradeLabel = 'Trade';
const String wantedLabel = 'Wanted';

/// The one way in to the three actions, and its three choices.
const String mealActionsWords = 'Give, ask or trade';
const String askForMealAction = 'Ask for a meal';
const String tradeMyMealAction = 'Trade my meal';
const String mealActionsTitle = 'Meals';
const String giveMealHint = 'You have a meal you will not eat. The first student to claim it gets it.';
const String askMealHint = 'You have no meal. Students who have one can give you theirs.';
const String tradeMealHint = 'You have a meal and want another dish. LCM finds you a trade.';

/// Button words on the cards.
const String giveToAskAction = 'Give my meal';
const String tradeAction = 'Trade';
const String deleteAction = 'Delete';

/// The second line of an ask's card: "Any lunch dish", or the dish.
String askWantsWords(MealAsk ask) => ask.dishName == null ? 'Any ${ask.type.word} dish' : ask.dishName!;

/// "Lunch for Shmuel T.": the first line of another student's ask (its WANTED label says it is asked for).
String askFromWords(MealAsk ask) => '${ask.type.label} for ${shortName(ask.asker.name)}';

/// "Your lunch ask": the first line of the student's own ask.
String yourAskWords(MealAsk ask) => 'Your ${ask.type.word} ask';

/// "Pizza for Teriyaki Salmon": what a trade post offers and wants.
String tradeOfferWords(MealTrade trade) => '${trade.haveDishName} for ${trade.wantDishName ?? 'anything else'}';

/// "Lunch from Eitan R.": the first line of another student's trade post (its TRADE label says it is a trade).
String tradeFromWords(MealTrade trade) => '${trade.type.label} from ${shortName(trade.owner.name)}';

/// "Your lunch trade": the first line of the student's own post.
String yourTradeWords(MealTrade trade) => 'Your ${trade.type.word} trade';

// ─── The ask and the trade, on the Looking For form ───────────────────────────

const String mealKindWords = 'Meal';
const String askOrTradeQuestion = 'Ask or trade?';
const String whichMealQuestion = 'Which meal?';
const String noteLabel = 'Note';
const String notePlaceholder = 'Anything the giver should know';
const int askNoteMaxLength = 140;
const String askIntro = 'Your ask goes on the Bounty Board and on Home. A student with a meal can give you theirs, and '
    'you pick it up under their name. It ends at the meal\'s release time.';
const String tradeIntro = 'Your trade goes on the Bounty Board and on Home. When another student\'s trade fits, LCM '
    'trades the two meals at once. Anyone can also press Trade on yours.';
const String postAskAction = 'Post ask';
const String postTradeAction = 'Post trade';

/// "Posted. Your lunch ask is on the Bounty Board." and the trade's.
String askPostedWords(MealType type) => 'Posted. Your ${type.word} ask is on the Bounty Board.';
String tradePostedWords(MealType type) => 'Posted. Your ${type.word} trade is on the Bounty Board.';
String tradePairedToast(MealTrade trade) => 'Traded at once. Your pass is on Home.';

/// The form's line when no meal time is open now.
String noMealOpenWords(MealDay? nextDay, MealType? nextType) => nextDay == null || nextType == null
    ? 'No meal is open now.'
    : 'No meal is open now. The next one is ${mealOfDay(nextType, nextDay)}.';

/// The note's tag on the Bounty Board and in the form's preview.
const String askTag = 'MEAL';
const String tradeTag = 'TRADE';

/// The line on a note where a request has its price: meals are free.
const String mealNoteLine = 'Free';

/// The status line on a note: "Ends 4:30 PM" (the note's MEAL or TRADE tag already says what it is), and on the
/// student's own "Your trade · ends 4:30 PM". A note is narrow (two columns at 375 wide), so the shorter the better.
///
/// A clock time never breaks between its digits and AM or PM, and the owner's line breaks, if it must, before "ends"
/// ("Your ask · ends 4:30" then "PM" alone was seen at 393 wide, 2026-12-21).
String mealNoteStatusWords(String? mine, DateTime releaseAt) => mine == null
    ? 'Ends ${unbroken(mealClock(releaseAt))}'
    : '$mine · ends\u00A0${unbroken(mealClock(releaseAt))}';

/// [words] with every clock time in it ("4:30 PM") kept on one line: the space before AM or PM never breaks.
String keepTimesWhole(String words) =>
    words.replaceAllMapped(RegExp(r'(\d{1,2}:\d{2}) (AM|PM)'), (Match m) => '${m[1]}\u00A0${m[2]}');

/// What a trade note says under its dishes: "Lunch trade".
String tradeNoteDetails(MealTrade trade) => '${trade.type.label} trade';

// ─── Answering an ask, and taking a trade ─────────────────────────────────────

String giveToAskTitle(MealAsk ask) => 'Give ${ask.asker.name} your ${ask.type.word}?';

/// What the title ("Give Dovid your lunch?") does not say already: how the meal is picked up, without guessing a
/// pronoun.
String giveToAskMessage(MealAsk ask) => '${unbroken(ask.asker.name)} picks it up under your name.';
const String giveToAskConfirm = 'Give my meal';
const String giveToAskNotDone = 'Not given';
String gaveToAskToast(MealAsk ask) => 'Given. ${ask.asker.name} picks it up under your name.';

String takeTradeTitle(MealTrade trade) => 'Trade with ${trade.owner.name}?';

/// "You give your Teriyaki Salmon lunch and get their 2 Slices of Pizza."
String takeTradeMessage(MealTrade trade, String give) =>
    'You give your $give ${trade.type.word} and get their ${trade.haveDishName}.';
const String takeTradeConfirm = 'Trade';

/// After taking a trade or claiming a meal while the student had an ask up for that meal time.
String askCameDownWords(MealType type) => 'Your ${type.word} ask came down.';
const String takeTradeNotDone = 'Not traded';
const String whatDoYouHave = 'What do you have?';

String deleteAskTitle(MealAsk ask) => 'Delete your ${ask.type.word} ask?';
String deleteTradeTitle(MealTrade trade) => 'Delete your ${trade.type.word} trade?';
/// "It comes off the Bounty Board and Home. You can post again before 4:30 PM." (the meal's release time).
String deleteWantMessage(DateTime releaseAt) =>
    'It comes off the Bounty Board and Home. You can post again before ${unbroken(mealClock(releaseAt))}.';
const String deleteConfirm = 'Delete';
const String deleteCancel = 'Keep it';
const String deleteNotDone = 'Not deleted';
const String deletedToast = 'Deleted.';

// ─── The pass, for a meal under another student's name ────────────────────────

/// "Pick up 2 Slices of Pizza. It is under Dovid Brenner's name.", or without a dish.
String passPickUpWords(MealPass pass) => pass.dishName == null
    ? "It is under ${unbroken(pass.giver.name)}'s name."
    : "Pick up ${pass.dishName}. It is under ${unbroken(pass.giver.name)}'s name.";

const String cancelTradeAction = 'Cancel trade';
const String cancelTradeTitle = 'Cancel this trade?';
String cancelTradeMessage(MealPass pass) =>
    'Both meals go back to their owners and ${pass.giver.name} is told. You can trade again before '
    '${unbroken(mealClock(pass.goodUntil))}.';
const String cancelTradeConfirm = 'Cancel trade';
const String cancelTradeCancel = 'Keep it';
const String cancelTradeNotDone = 'Not canceled';
const String tradeCanceledToast = 'Trade canceled. Your meal is yours again.';

// ─── Lines LCM writes in a chat ───────────────────────────────────────────────

/// When a meal is given to a student who asked: "Dov Brenner gave Tuesday's lunch to Ari Tennenbaum, who asked for
/// it. 12:40 PM."
String givenToAskLine({
  required String giver,
  required String receiver,
  required MealType type,
  required MealDay day,
  required DateTime at,
}) =>
    keepLastTwo('$giver gave ${mealOfDay(type, day)} to $receiver, who asked for it. ${mealClock(at)}.');

/// When two meals are traded: "Dov Brenner and Ari Tennenbaum traded Tuesday's lunch: Baked Ziti for Teriyaki
/// Salmon. 12:40 PM."
String tradedLine({
  required String first,
  required String firstDish,
  required String second,
  required String secondDish,
  required MealType type,
  required MealDay day,
  required DateTime at,
}) =>
    keepLastTwo('$first and $second traded ${mealOfDay(type, day)}: $firstDish for $secondDish. ${mealClock(at)}.');

/// When a trade is canceled.
String tradeCanceledLine({required String who, required MealType type, required MealDay day}) =>
    '$who canceled the trade of ${mealOfDay(type, day)}. Both meals went back to their owners.';

// ─── Refusals (the practice copy's; the server sends its own) ─────────────────

const NotAllowed mealsForStudents = NotAllowed('Meals are for students. Sign in with a student account.');
const NotAllowed mealGone = NotAllowed('This meal is no longer on LCM.');
const NotAllowed mealIsYourOwn = NotAllowed('This is your own meal, so there is nobody to claim it from.');
const NotAllowed someoneWasFaster = NotAllowed('Someone claimed it a moment before you.');
const NotAllowed onlyGiverTakesBack = NotAllowed('Only the student who gave this meal can take it back.');
const NotAllowed alreadyTakenBack = NotAllowed('You already took this meal back.');
const NotAllowed onlyClaimerReleases = NotAllowed('Only the student who claimed this meal can release it.');
// True for both readers (2026-12-17): it was "Only the two students on a meal pass can open it.", which a student who
// had released the meal, and so had been one of the two, also read.
const NotAllowed passIsForTheTwo =
    NotAllowed('A meal pass opens only for the student who gave the meal and the student who holds it now.');
const NotAllowed nobodyHoldsIt = NotAllowed('Nobody holds this meal right now, so it has no pass.');

/// The meal is not served on [day]: "There is no dinner on Friday.", or, on a day with no meals at all, "No meals
/// are listed for Saturday."
NotAllowed mealNotServed(MealType type, MealDay day, {required bool anyMealThatDay}) => NotAllowed(
      anyMealThatDay
          ? 'There is no ${type.word} on ${mealWeekday(day)}.'
          : 'No meals are listed for ${mealWeekday(day)}.',
    );

/// "Lunch is already free for everyone since 4:30 PM.": its release time has passed.
NotAllowed mealAlreadyFree(MealType type, DateTime releaseAt) =>
    NotAllowed(keepLastTwo('${type.label} is already free for everyone since ${mealClock(releaseAt)}.'));

NotAllowed alreadyGave(MealType type) => NotAllowed(alreadyGaveWords(type));

/// "Dov Brenner took this meal back."
NotAllowed giverTookItBack(String giver) => NotAllowed('$giver took this meal back.');

/// "Ari Tennenbaum already claimed it, so it is theirs now.": the giver may not take a claimed meal back.
NotAllowed alreadyClaimedBy(String claimer) => NotAllowed('$claimer already claimed it, so it is theirs now.');

/// "This meal already ended at 4:30 PM."
NotAllowed mealAlreadyEnded(DateTime releaseAt) =>
    NotAllowed(keepLastTwo('This meal already ended at ${mealClock(releaseAt)}.'));

/// What a request about meals answered, as one sentence for a toast or a red line: the refusal's own words, or why
/// it did not get through (nothing was typed, so there are no entries to speak of).
String mealProblemWords(Outcome outcome) => switch (outcome) {
      NotAllowed(:final String reason) => reason,
      Invalid(:final Map<String, String> problems) => problems.values.first,
      final Failed failed => failed.plainSentence,
      Succeeded() => '',
    };

NotAllowed dishNotOnMenu(MealType type) => NotAllowed('That dish is not on today\'s ${type.word} menu.');
NotAllowed alreadyAsked(MealType type) => NotAllowed('You already asked for ${mealOfToday(type)}.');
NotAllowed alreadyHaveMeal(MealType type) => NotAllowed('You already have ${mealOfToday(type)}.');
NotAllowed askerHasMeal(String asker, MealType type) => NotAllowed('$asker already has ${mealOfToday(type)}.');
const NotAllowed askGone = NotAllowed('This ask is no longer on LCM.');
const NotAllowed askIsYourOwn = NotAllowed('This is your own ask.');
const NotAllowed onlyAskerDeletes = NotAllowed('Only the student who asked can delete this.');
const NotAllowed askAnswered = NotAllowed('Someone gave a meal for this ask a moment before you.');
NotAllowed alreadyTrading(MealType type) =>
    NotAllowed('You already have a ${type.word} trade up. Delete it first, or wait for it.');
NotAllowed tradeWhileGiving(MealType type) =>
    NotAllowed('Your ${type.word} is up for anyone to claim. Take it back first to trade it.');
NotAllowed giveWhileTrading(MealType type) =>
    NotAllowed('You have a ${type.word} trade up. Delete it first to give your ${type.word}.');
const NotAllowed tradeGone = NotAllowed('This trade is no longer on LCM.');
const NotAllowed tradeIsYourOwn = NotAllowed('This is your own trade.');
const NotAllowed onlyOwnerDeletesTrade = NotAllowed('Only the student who posted this trade can delete it.');
const NotAllowed tradeAlreadyPaired = NotAllowed('Someone traded with this a moment before you.');
const NotAllowed sameDishTrade = NotAllowed('That is the same dish. Pick another one.');
const NotAllowed pickWhatYouHave = NotAllowed('Pick what you have.');
const NotAllowed notATrade = NotAllowed('This meal is not part of a trade.');
const NotAllowed onlyTradersCancel = NotAllowed('Only the two students in this trade can cancel it.');
const NotAllowed partOfATrade = NotAllowed('This meal is part of a trade. Cancel the trade instead.');
