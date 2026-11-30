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

function calculate(input) {
    if (input.length > 128) return null;
    var tokens = input.match(/(?:\d+(?:\.\d*)?|\.\d+)|[()+*/%\-]|\S/g) || [];
    var index = 0;
    function atom() {
        var token = tokens[index++];
        if (token === "(") {
            var value = expression();
            if (tokens[index++] !== ")") throw Error();
            return value;
        }
        if (token === "-" || token === "+") return (token === "-" ? -1 : 1) * atom();
        if (!/^(?:\d+(?:\.\d*)?|\.\d+)$/.test(token)) throw Error();
        return Number(token);
    }
    function product() {
        var value = atom();
        while (["*", "/", "%"].includes(tokens[index])) {
            var operator = tokens[index++];
            var right = atom();
            value = operator === "*" ? value * right : operator === "/" ? value / right : value % right;
        }
        return value;
    }
    function expression() {
        var value = product();
        while (tokens[index] === "+" || tokens[index] === "-") {
            var operator = tokens[index++];
            value += (operator === "+" ? 1 : -1) * product();
        }
        return value;
    }
    try {
        var result = expression();
        return index === tokens.length && isFinite(result) ? Number(result.toPrecision(12)) : null;
    } catch (_) { return null; }
}
