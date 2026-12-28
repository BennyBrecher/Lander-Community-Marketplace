// Every number of the recommended row (SDD 4.7; export F, spec 4.3), in one place. interest_strategy.dart says how
// they are put together. They are plain numbers, not rules of the dashboard's Rules page; the points an action earns
// and the half-life of an interest are, and those are read from there.
import 'recommendations_service.dart';

/// How many cards the row on Home has.
const recommendedRowLength = 8;

/// The most one call answers with: the page behind "See all".
const longestRecommendedRow = 40;

/// A student is established, and the row is chosen by their own interests, once their faded scores over the item
/// categories add up to this. Three opened listings do it, or one bookmark, on the day itself.
const establishedScore = 3.0;

/// What a listing gets for being new: this much when it is posted, and half as much after each [freshnessHalfLife].
const freshnessPoints = 2.0;
const freshnessHalfLife = Duration(days: 7);

/// How much of an interest counts for the other categories of its family (the ones under the same parent): someone
/// who looks at phones is shown laptops too, at half the weight.
const familyShare = 0.5;

/// What a listing gets for being marked as useful for the student's own major. A small push, never the whole reason.
const majorBoost = 1.0;

/// Popularity is the points other students earned on a listing in this long...
const popularityWindow = Duration(days: 7);

/// ...counted up to this many...
const popularityCap = 20.0;

/// ...and divided by this, so it gives 0 to 4.
const popularityDivisor = 5.0;

/// The places in every [recommendedRowLength] that are kept for categories the student does not follow, counted
/// from 1. A row that shows only what someone already looks at would never show them anything else.
const keptPlaces = {4, 8};

/// Below this interest a category counts as one the student does not follow.
const followedInterest = 1.0;

/// How many whole UTC days before today a view still counts, for leaving out a listing the student has opened and
/// for popularity. It is as long as the hourly clean-up keeps the rows. The query names the day itself, so the row
/// does not depend on the hour the clean-up last ran.
const viewDaysCounted = listingViewDaysKept;
