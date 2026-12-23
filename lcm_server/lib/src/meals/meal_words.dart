// Every sentence the server says about hefker meals, written once: the refusals a student reads, the two lines
// LCM writes into a chat, and the title a meal has in the Chats list and the bell. They are the practice copy's
// sentences (app/lib/features/listings/meals/data/meal_words.dart and rule_one_claim.dart), so both builds read
// alike. Times are printed on the college's wall clock ("4:30 PM", meals/college_time.dart).
import '../generated/protocol.dart';
import 'college_time.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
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

/// "Lunch" at the start of a line, "lunch" inside a sentence.
String mealLabel(MealType type) => switch (type) {
  MealType.lunch => 'Lunch',
  MealType.dinner => 'Dinner',
};

String mealWord(MealType type) => type.name;

/// "Wednesday": the weekday of the college day [dayText] (YYYY-MM-DD).
String mealWeekday(String dayText) =>
    _weekdays[collegeDayParts(dayText).weekday - 1];

/// "Wednesday's dinner": the meal by its weekday, for words that are read on another day too.
String mealOfDay(MealType type, String dayText) =>
    "${mealWeekday(dayText)}'s ${mealWord(type)}";

/// "today's lunch", "tonight's dinner".
String mealOfToday(MealType type) =>
    type == MealType.dinner ? "tonight's dinner" : "today's lunch";

/// "Lunch, Tue 29 Sep": what a meal's chat is about, and its title in the bell.
String mealTitle(MealType type, String dayText) {
  final day = collegeDayParts(dayText);
  final weekday = _weekdays[day.weekday - 1].substring(0, 3);
  final month = _months[day.month - 1].substring(0, 3);
  return '${mealLabel(type)}, $weekday ${day.day} $month';
}

// ─── The lines LCM writes in the two students' chat ──────────────────────────────────────────────────────

/// "Dov gave Tuesday's dinner to Ari. Claimed 6:42 PM.", with the dish when the giver named one: "Dov gave
/// Tuesday's dinner (Teriyaki Salmon) to Ari. Claimed 6:42 PM."
String claimedLine({
  required String giver,
  required String receiver,
  required MealType type,
  required String dayText,
  required DateTime claimedAt,
  String? dish,
}) =>
    '$giver gave ${mealOfDay(type, dayText)}${dish == null ? '' : ' ($dish)'} '
    'to $receiver. Claimed ${collegeClockText(claimedAt)}.';

/// "Dov and Ari traded Tuesday's lunch: Dov gives Teriyaki Salmon, Ari gives 2 Slices of Pizza. Paired 12:10 PM."
String tradedLine({
  required String first,
  required String firstDish,
  required String second,
  required String secondDish,
  required MealType type,
  required String dayText,
  required DateTime at,
}) =>
    '$first and $second traded ${mealOfDay(type, dayText)}: $first gives '
    '$firstDish, $second gives $secondDish. Paired ${collegeClockText(at)}.';

/// "Ari canceled the trade of Tuesday's lunch. Both meals went back."
String tradeCanceledLine({
  required String who,
  required MealType type,
  required String dayText,
}) =>
    '$who canceled the trade of ${mealOfDay(type, dayText)}. '
    'Both meals went back.';

/// "Ari released Tuesday's dinner. It is up for a claim again until 10:30 PM." ("Up", as everywhere else a
/// meal is offered; the practice copy's line is the same.)
String releasedLine({
  required String receiver,
  required MealType type,
  required String dayText,
  required DateTime releaseAt,
}) =>
    '$receiver released ${mealOfDay(type, dayText)}. '
    'It is up for a claim again until ${collegeClockText(releaseAt)}.';

// ─── Refusals ────────────────────────────────────────────────────────────────────────────────────────────

const mealsForStudents =
    'Meals are for students. Sign in with a student account.';

/// A meal that does not exist, one of another college, and (for the pass) one the caller is not on all read the
/// same, so nobody learns which ids exist.
const mealGone = 'This meal is no longer on LCM.';
const mealIsYourOwn =
    'This is your own meal, so there is nobody to claim it from.';
const someoneWasFaster = 'Someone claimed it a moment before you.';
const onlyGiverTakesBack =
    'Only the student who gave this meal can take it back.';
const alreadyTakenBack = 'You already took this meal back.';
const onlyClaimerReleases =
    'Only the student who claimed this meal can release it.';
const nobodyHoldsIt = 'Nobody holds this meal right now, so it has no pass.';

/// "There is no dinner on Friday.", or, on a day with no meals at all, "No meals are listed for Saturday."
String mealNotServed(
  MealType type,
  String dayText, {
  required bool anyMealThatDay,
}) => anyMealThatDay
    ? 'There is no ${mealWord(type)} on ${mealWeekday(dayText)}.'
    : 'No meals are listed for ${mealWeekday(dayText)}.';

/// "Lunch is already free for everyone since 4:30 PM."
String mealAlreadyFree(MealType type, DateTime releaseAt) =>
    '${mealLabel(type)} is already free for everyone since '
    '${collegeClockText(releaseAt)}.';

/// "You already gave today's lunch."
String alreadyGave(MealType type) => 'You already gave ${mealOfToday(type)}.';

/// "Dov took this meal back."
String giverTookItBack(String giver) => '$giver took this meal back.';

/// "Ari already claimed it, so it is theirs now.": the giver may not take a claimed meal back.
String alreadyClaimedBy(String claimer) =>
    '$claimer already claimed it, so it is theirs now.';

/// "This meal already ended at 4:30 PM."
String mealAlreadyEnded(DateTime releaseAt) =>
    'This meal already ended at ${collegeClockText(releaseAt)}.';

// ─── Dishes, asks and trades ─────────────────────────────────────────────────────────────────────────────

/// "That dish is not on today's lunch menu."
String dishNotOnMenu(MealType type) =>
    "That dish is not on today's ${mealWord(type)} menu.";

/// "You already asked for today's lunch."
String alreadyAsked(MealType type) =>
    'You already asked for ${mealOfToday(type)}.';

/// "You already hold a lunch today, so there is nothing to ask for."
String askWhileHolding(MealType type) =>
    'You already hold a ${mealWord(type)} today, so there is nothing to ask '
    'for.';

/// "You have a trade up for today's lunch. Delete it first."
String tradeIsUp(MealType type) =>
    'You have a trade up for ${mealOfToday(type)}. Delete it first.';

/// "You already have a trade up for today's lunch."
String alreadyTrading(MealType type) =>
    'You already have a trade up for ${mealOfToday(type)}.';

const askGone = 'This ask is no longer on LCM.';
const askIsYourOwn = 'This is your own ask, so you cannot give to it.';
const onlyAskerDeletes = 'Only the student who asked can delete this ask.';
const askAlreadyAnswered =
    'Someone gave a meal to this ask a moment before you.';
const askNoLongerOpen = 'This ask is no longer up.';
const maxAskNoteLength = 140;
const askNoteTooLong = 'Keep the note to $maxAskNoteLength letters or fewer.';

const tradeGone = 'This trade is no longer on LCM.';
const tradeIsYourOwn = 'This is your own trade, so you cannot take it.';
const onlyOwnerDeletesTrade =
    'Only the student who posted this trade can delete it.';
const tradeAlreadyTaken = 'Someone traded a moment before you.';
const tradeNoLongerUp = 'This trade is no longer up.';
const tradePairedNoDelete =
    'This trade is already paired. Cancel it from your pass instead.';
const wantSameAsHave = 'Pick a dish other than the one you have.';
const pickWhatYouHave = 'Pick the dish you have.';
const takerSameDish = 'Pick a dish other than the one they have.';
const notATrade = 'This meal is not part of a trade.';
const onlyTradersCancel = 'Only the two students of this trade can cancel it.';
const releaseIsCancel =
    'This meal is part of a trade. Cancel the trade instead.';
const tradeAlreadyCanceled = 'This trade was already canceled.';
