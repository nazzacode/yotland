.pragma library
// What a line in Super+D means, said or typed: a program to open, a way to leave, or a search as ever. No AI, no Qt: tests/spoken_test.js. Letters by range: Qt's JavaScript has no \p{L}

const POLITE = /^(?:(?:hey|hi|ok|okay|please|yotland|yotty|yotti|yott?ie|yacht(?:y|ie|i)|yacht ?land|yot ?land|(?:can|could|would|will) you(?: please)?|i(?: would|'d) like(?: you)? to|i want(?: you)? to|just)(?=[\s,.!?]|$)[\s,.!?]*)+/i;
const AFTER = /(?:[\s,]+(?:for me|please|yotland|yotty|yotti|yott?ie|yacht(?:y|ie|i)|yacht ?land|yot ?land|now|thanks|thank you))+$/i;
const VERB = /^(open up|open|start up|start|launch|show me|show)(?=\s|$)\s*/i;
const NOT_VERB = [ // "open source licence", "startup", "show business": the first word belongs to the next
    /^open (?:source|sourced|air|access|office|street ?map|ai|web ?ui|weights?|sans|letters?|questions?|day|world|space|plan|minded|end|ended|mic|sea|water|university|gl|cl|cv|ssl|ssh|vpn|bsd|wrt)\b/i,
    /^start (?:menu|page|date|time|line)\b/i, /^show (?:business|jumping|notes|room|case)\b/i];
const SMALL = /^(?:(?:my|the|a|an|up|our)\s+)+/i;
const PAGE = /^(?:(?:my|the|new|a)|drafts?|apps?|applications?|programs?|windows?|pages?|tabs?|websites?|sites?|again)$/; // may stand round a program's name
const THING = "(?: (?:the |my |this )?(?:computer|machine|pc|laptop|desktop|system))?";
const LEAVE = [ // id and first name in Services/Leaving.qml. by = said, it may happen by itself; the others wait for Enter
    { id: "lock", name: "lock", by: true, is: /^(?:lock (?:the |my |this )?(?:screen|computer|machine|pc|laptop|desktop|system)|good ?night)$/ },
    { id: "lock", name: "lock", is: /^lock(?: it| up)?$/ },
    { id: "sleep", name: "sleep", by: true, is: /^(?:go to sleep|put (?:the |my |this )?(?:computer|machine|pc|laptop|desktop) to sleep)$/ },
    { id: "logout", name: "log out", is: /^(?:log|sign)(?: me)? ?(?:out|off)$/ },
    { id: "restart", name: "restart", is: new RegExp("^(?:restart|reboot)" + THING + "$") },
    { id: "off", name: "power off", is: new RegExp("^(?:shut ?down|power ?off|turn off)" + THING + "$|^(?:shut|turn) (?:the |my |this )?(?:computer|machine|pc|laptop|desktop) (?:down|off)$") }];
const QUESTION = /^(?:what|who|whom|whose|when|where|why|which|how|is|are|am|was|were|do|does|did|can|could|should|would|will|has|have|tell me|show me (?:how|what|where|why)|explain|define|translate|summari[sz]e|convert|calculate)(?:'s|'re)?\b/i;

const DO = /^(?:cue|queue|q|play|pause|resume|stop|skip|next|previous|last|set|turn|make|switch|go|change|another|new|do not disturb|name|call|rename|volume|brightness|glass|light|dark|write|tell|send|draft)\b/i; // said, and nothing to open: bin/ask knows it, or asks

function words(t) { return t.toLowerCase().split(/[^a-z0-9\u00c0-\uffff]+/).filter(w => w); }
function squeeze(t) { return words(t).join(""); }
function inside(small, big) { // the words of one stand together in the other
    for (let i = 0; small.length && i + small.length <= big.length; i++)
        if (small.every((w, j) => w === big[i + j]))
            return i;
    return -1;
}
// the one program that is clearly meant, else ""
function program(said, names) {
    const mine = words(said), tight = mine.join(""), once = names.filter((n, i) => n && names.indexOf(n) === i);
    if (!tight)
        return "";
    const same = once.find(n => squeeze(n) === tight);
    if (same)
        return same;
    const some = once.filter(n => inside(mine, words(n)) >= 0);
    if (some.length)
        return some.length === 1 && tight.length > 2 ? some[0] : "";
    const held = once.filter(n => { // "substack draft": its name, and round it only words for a page
        const w = words(n), at = inside(w, mine);
        return at >= 0 && mine.every((x, i) => i >= at && i < at + w.length || PAGE.test(x));
    }).sort((a, b) => b.length - a.length);
    if (held.length || !mine.some(w => /^drafts?$/.test(w)))
        return held[0] ?? "";
    const about = mine.filter(w => !PAGE.test(w)); // "substack draft": of Substack Dashboard and Substack Reader, the one you write in
    const write = about.length ? once.filter(n => inside(about, words(n)) === 0 && /\b(?:dashboard|editor|writer|studio)\b/i.test(n)) : [];
    return write.length === 1 ? write[0] : "";
}
function question(t) { return QUESTION.test(t) || /\?\s*$/.test(t); }

// text: the line · names(): every program's name, asked for only when needed · said: it came from the microphone
// → { kind: "search" | "open" | "leave" | "wait", query: what to look for, name | id: what is clearly meant, run: may happen by itself, ask: may go to Claude }
function read(text, names, said) {
    const line = text.trim().replace(/\s+/g, " ");
    const bare = line.replace(/[\s.,;:!?…]+$/, "");
    const told = question(line.replace(POLITE, "")) || DO.test(line.replace(POLITE, ""));
    const plain = { kind: "search", query: said && !told ? bare : text, ask: !said || told, run: false };
    if (!/^[a-z\u00c0-\uffff]/i.test(line))
        return plain;
    const start = bare.replace(POLITE, ""), polite = start !== bare, core = start.replace(AFTER, "").replace(/[\s,]+$/, "");
    if (!core)
        return polite && (said || /\s/.test(bare)) ? { kind: "wait", query: "", ask: false, run: false } : plain;
    const low = core.toLowerCase().replace(/,/g, "");
    const leave = LEAVE.find(l => l.is.test(low));
    if (leave)
        return { kind: "leave", query: leave.name, id: leave.id, run: !!said && !!leave.by, ask: false };
    const verb = core.match(VERB);
    if (!verb || QUESTION.test(core) || NOT_VERB.some(n => n.test(core)))
        return plain;
    const rest = core.slice(verb[0].length).replace(SMALL, "").trim();
    if (!rest || /^(?:my|the|a|an|me)$/i.test(rest))
        return said || polite ? { kind: "wait", query: "", ask: false, run: false } : plain;
    const all = names(), whole = squeeze(core);
    if (all.some(n => squeeze(n).startsWith(whole))) // a program that is itself called "Open …" or "Show …"
        return plain;
    const name = program(rest, all);
    if (!name && !/^(?:open|launch)/i.test(verb[1]) && words(rest).length > 2) // "start …", "show …" of no program: as ever
        return plain;
    return { kind: "open", query: name || rest, name: name, run: !!said && name !== "", ask: false };
}
// is the row that Enter would take the one that was said?
function sure(line, item) {
    if (!line?.run || !item)
        return false;
    return line.kind === "leave" ? item.id === "desk:" + line.id : line.kind === "open" && item.type === "app" && squeeze(item.name ?? "") === squeeze(line.name);
}
