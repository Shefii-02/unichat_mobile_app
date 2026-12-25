/// Reads a number the server sent as a number OR as a string ("1500.00", " 12 "), and never throws: anything else is 0.
/// (Money and counts come back from the API in either form depending on the column; a hard `as num?` cast crashed My Earnings.)
num toNum(Object? v) => v is num ? v : (num.tryParse('${v ?? ''}'.trim()) ?? 0);
