.pragma library

function score(label, query) {
    label = label.toLowerCase();
    query = query.toLowerCase();
    if (!query.length) return 0;
    var prefix = label.indexOf(query);
    if (prefix >= 0) return 1000 - prefix * 4 - label.length;
    var cursor = 0;
    var result = 0;
    for (var i = 0; i < query.length; i++) {
        var position = label.indexOf(query[i], cursor);
        if (position < 0) return -Infinity;
        result += (position === cursor ? 12 : 0) - position;
        cursor = position + 1;
    }
    return result - label.length / 10;
}
