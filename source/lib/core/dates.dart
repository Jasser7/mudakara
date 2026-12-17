const monthNames = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const weekdayShort = ['اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];

DateTime dayOnly(DateTime value) => DateTime(value.year, value.month, value.day);

/// Days since the epoch, which makes "same day" comparisons trivial.
int dayNumber(DateTime value) =>
    dayOnly(value).difference(DateTime(1970)).inDays;

DateTime fromDayNumber(int number) => DateTime(1970).add(Duration(days: number));

String arabicDate(DateTime value) => '${value.day} ${monthNames[value.month - 1]} ${value.year}';

String shortDate(DateTime value) => '${value.day} ${monthNames[value.month - 1]}';

int daysBetween(DateTime from, DateTime to) => dayNumber(to) - dayNumber(from);

String relativeDay(DateTime today, DateTime target) {
  final diff = daysBetween(today, target);
  if (diff == 0) return 'النهاردة';
  if (diff == 1) return 'بكرة';
  if (diff == -1) return 'امبارح';
  if (diff < 0) {
    final n = -diff;
    return n == 2 ? 'من يومين' : 'من $n أيام';
  }
  if (diff == 2) return 'بعد يومين';
  if (diff <= 10) return 'بعد $diff أيام';
  return shortDate(target);
}
