// The one rule for typing an amount of money, wherever a box asks for dollars: whole dollars only, and a dot is
// answered at once. It stands beside PriceTag (how money is written), so every feature may read it.
//
// The boxes: the bid and offer dialogs, the listing form's price, starting bid and minimum increase, the filters'
// two price boxes, and the most a Looking For post would pay. A dot used to be dropped as it was typed, so "7.5" read
// $75 and "12.50" read $1,250 with nothing said (seen on a laptop, 2026-12-27). Now the box shows the dot, the amount
// counts as not there, and this one sentence says why, in red. A comma is still left out as it is typed, as it always
// was: it stands between thousands ("1,400" for a month's rent), and what it leaves is the amount that was meant.
// (A service's price is not such a box: it takes words, "$15 a cut", exactly as they are typed.)

const String wholeDollarsWords = 'Whole dollars only, no cents.';

/// What a box for dollars lets in: digits, and a dot so that it can be seen and answered. A comma, letters and a
/// minus sign stay out, as they always did.
final RegExp dollarKeys = RegExp('[0-9.]');

/// True when [typed] holds a dot, so it is not an amount in whole dollars.
bool hasCents(String typed) => typed.contains('.');
