const _groupLength = 3;

List<String> phoneGroups(String digits) {
  final groups = <String>[];
  var start = 0;
  while (start < digits.length) {
    var end = (start + _groupLength).clamp(0, digits.length);
    if (digits.length - end == 1) end += 1;
    groups.add(digits.substring(start, end));
    start = end;
  }
  return groups;
}
