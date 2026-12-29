.pragma library
// A sum typed in Super+D: digits, + - * / × ÷ ^ ( ) . and % (hundredths). Read by hand, nothing is ever run as code. tests/sum_test.js

function looks(t) { return /^[\d\s.+\-*\/×÷x^()%=]*$/.test(t) && /\d/.test(t); } // still being typed: not a question for anyone

// "48 × 12.5" → "600"; no sum, half a sum or no answer → ""
function read(text) {
    const s = text.trim().replace(/=$/, "").replace(/×|x/g, "*").replace(/÷/g, "/");
    if (s.length > 200 || !looks(s) || !/\d\s*[+\-*\/^%]|\)\s*[+\-*\/^%]/.test(s) || /^(?:\d{4}-\d{1,2}-\d{1,2}|\d{1,2}-\d{1,2}-\d{4})$/.test(s)) // a date is no sum
        return "";
    const t = s.match(/\d+\.?\d*|\.\d+|[+\-*\/^()%]|\S/g) ?? [];
    let i = 0;
    function sum() {
        let v = product();
        while (t[i] === "+" || t[i] === "-")
            v = t[i++] === "+" ? v + product() : v - product();
        return v;
    }
    function product() {
        let v = sign();
        while (t[i] === "*" || t[i] === "/")
            v = t[i++] === "*" ? v * sign() : v / sign();
        return v;
    }
    function sign() { // -2^2 = -4
        if (t[i] === "-" || t[i] === "+")
            return t[i++] === "-" ? -sign() : sign();
        return power();
    }
    function power() { // from the right: 2^3^2 = 2^9
        const v = atom();
        if (t[i] !== "^")
            return v;
        i++;
        return Math.pow(v, sign());
    }
    function atom() {
        let v = NaN;
        if (t[i] === "(") {
            i++;
            v = sum();
            if (t[i++] !== ")")
                return NaN;
        } else if (/^[\d.]/.test(t[i] ?? "")) {
            v = Number(t[i++]);
        }
        while (t[i] === "%") {
            i++;
            v /= 100;
        }
        return v;
    }
    const v = sum();
    if (i < t.length || !isFinite(v))
        return "";
    return String(Number(v.toPrecision(12))); // 0.1 + 0.2 = 0.3
}
