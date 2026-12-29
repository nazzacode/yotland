// The one door between the new tab page and the browser. machine.js registers it for resource://yotland-home/ only and fills
// in `bridge.ask`, which checks every field. The page speaks in JSON strings, so no object of its own ever reaches chrome code.
const MAX = 4000;
export const bridge = { ask: null, live: new Set() };

export class YotlandHomeParent extends JSWindowActorParent {
  actorCreated() { bridge.live.add(this); }
  didDestroy() { bridge.live.delete(this); }
  receiveMessage({ name, data }) {
    if (name !== "ask" || !bridge.ask) return { ok: false };
    const bc = this.browsingContext;
    return bridge.ask(String(data?.json ?? "").slice(0, MAX), {
      url: this.manager.documentURI?.specIgnoringRef,
      origin: this.manager.documentPrincipal?.originNoSuffix,
      top: !!bc && !bc.parent,
      win: bc?.topChromeWindow,
      priv: !!bc?.usePrivateBrowsing,
      gesture: data?.gesture === true,
    });
  }
}

export class YotlandHomeChild extends JSWindowActorChild {
  handleEvent({ detail }) {
    if (typeof detail !== "string" || detail.length > MAX) return;
    this.sendQuery("ask", { json: detail, gesture: this.document.hasValidTransientUserGestureActivation })
      .then(r => this.tell(r), () => {}); // page gone meanwhile
  }
  receiveMessage({ name }) { if (name === "changed") this.tell({ ok: true, changed: true }); }
  tell(answer) {
    const w = this.contentWindow;
    w?.document.dispatchEvent(new w.CustomEvent("yotland-home-answer", { detail: JSON.stringify(answer) }));
  }
}
