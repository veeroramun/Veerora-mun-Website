import {supabase} from "./supabase-client.js";

/* Public committee reveal controller. Reads committees.is_active from Supabase
   (set from the admin portal) and shows or hides each committee on the site. */
export const COMMITTEES = {
  WW3: {slug: "world-war-iii.html", name: "World War III"},
  PARL: {slug: "deadlock-parliament.html", name: "Deadlock Session of the Rajya Sabha & Lok Sabha"},
  OLY: {slug: "fate-of-olympus.html", name: "The Fate of Olympus"},
  ATOM: {slug: "atomic-policy-1945.html", name: "The Interim Committee on Atomic Policy, 1945"},
  SPECPOL: {slug: "unga-specpol.html", name: "United Nations General Assembly: Special Political and Decolonization Committee"},
  UNSC: {slug: "unsc.html", name: "United Nations Security Council"},
  IPL: {slug: "ipl-auction.html", name: "Indian Premier League Auction"}
};
export const ORDER = ["WW3", "PARL", "OLY", "ATOM", "SPECPOL", "UNSC", "IPL"];
const DEFAULT_ACTIVE = new Set(["WW3", "PARL", "ATOM", "SPECPOL"]);
const WORD = ["Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven"];

const path = location.pathname.replace(/index\.html$/i, "");
const dir = path.endsWith("/") ? path : path.replace(/[^/]*$/, "");
const depth = dir.split("/").filter(Boolean).length;
const up = "../".repeat(depth);

function syncCards(active) {
  document.querySelectorAll("[data-committee-code]").forEach(el => {
    const on = active.has(el.dataset.committeeCode);
    el.hidden = !on;
    el.classList.toggle("is-revealed", on);
    if (on) el.classList.add("visible");
  });
  document.querySelectorAll("[data-soon-code]").forEach(el => {
    const on = active.has(el.dataset.soonCode);
    el.hidden = on;
  });
}

function syncNav(active) {
  document.querySelectorAll(".committee-nav-dropdown").forEach(drop => {
    const overview = '<a href="' + up + 'committees/index.html">All committees overview</a>';
    drop.innerHTML = overview + ORDER.filter(code => active.has(code)).map(code =>
      '<a href="' + up + 'committees/' + COMMITTEES[code].slug + '">' + COMMITTEES[code].name.replace(/&/g, "&amp;") + "</a>"
    ).join("");
  });
  document.querySelectorAll("[data-footer-committees]").forEach(box => {
    box.innerHTML = '<h3>Seven committees</h3>' + ORDER.filter(code => active.has(code)).map(code =>
      '<a href="' + up + 'committees/' + COMMITTEES[code].slug + '">' + COMMITTEES[code].name.replace(/&/g, "&amp;") + "</a>"
    ).join("");
  });
}

function syncText(active) {
  const n = ORDER.filter(c => active.has(c)).length;
  const hidden = ORDER.length - n;
  const names = ORDER.filter(c => active.has(c)).map(c => COMMITTEES[c].name);
  const list = names.length > 1 ? names.slice(0, -1).join(", ") + " and " + names[names.length - 1] : (names[0] || "");
  document.querySelectorAll("[data-reveal-heading]").forEach(el => {
    el.innerHTML = WORD[n] + " committees revealed.<br><em>" +
      (hidden ? WORD[hidden] + " more coming soon." : "All seven are open.") + "</em>";
  });
  document.querySelectorAll("[data-reveal-lead]").forEach(el => {
    el.textContent = list + (n === 1 ? " is" : " are") + " open now." + (hidden ? " The remaining " + hidden + (hidden === 1 ? " committee will be" : " committees will be") + " announced soon." : "");
  });
  document.querySelectorAll("[data-reveal-lead-short]").forEach(el => {
    el.textContent = n === 0 ? "The first committees will be announced soon." : (n === 1 ? "One committee is" : WORD[n] + " committees are") + " revealed now and ready to explore." + (hidden ? " More will be announced soon." : "");
  });
}

function syncPage(active) {
  const page = document.querySelector("[data-committee-page]");
  if (!page) return;
  const on = active.has(page.dataset.committeePage);
  document.querySelectorAll("[data-committee-full]").forEach(el => el.hidden = !on);
  document.querySelectorAll("[data-committee-soon]").forEach(el => el.hidden = on);
}

let cached = null;
async function getActive() {
  if (cached) return cached;
  try {
    const {data, error} = await supabase.from("committees").select("code,is_active");
    if (error) throw error;
    if (data && data.length) cached = new Set(data.filter(c => c.is_active).map(c => c.code));
    else cached = new Set(DEFAULT_ACTIVE);
  } catch (e) {
    cached = new Set(DEFAULT_ACTIVE);
  }
  return cached;
}

async function run() {
  const active = await getActive();
  window.__veeroraActiveCommittees = active;
  syncCards(active);
  syncNav(active);
  syncText(active);
  syncPage(active);
  document.dispatchEvent(new CustomEvent("veerora:committees-ready", {detail: active}));
}
run();

export const isCommitteeActive = async code => (await getActive()).has(code);
