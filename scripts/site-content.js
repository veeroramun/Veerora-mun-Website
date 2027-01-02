import {supabase} from "./supabase-client.js";

/* Normalise the page key so the admin preview and the live site match:
   /index.html -> /, /committees/index.html -> /committees, /committees/ -> /committees */
const cleanPath = p => {
  let out = String(p || "/").replace(/index\.html$/i, "").replace(/\/+$/g, "");
  return out || "/";
};
const path = cleanPath(location.pathname);

const nodes = [...document.querySelectorAll("body *")].filter(el =>
  el.children.length === 0 &&
  el.textContent.trim() &&
  !["SCRIPT", "STYLE", "NOSCRIPT", "TITLE", "OPTION"].includes(el.tagName) &&
  !el.closest("header,nav,footer,button,input,textarea,select,[aria-hidden='true'],.intro-screen,.committee-modal,.scroll-progress,.to-top,[data-posts-home],[data-posts-list],[data-post-read],[data-reveal-heading],[data-reveal-lead],[data-reveal-lead-short],[data-committee-lede]")
);
nodes.forEach((el, i) => el.dataset.cmsKey = path + "::" + i);

function apply(edits) {
  nodes.forEach((el, i) => {
    const k = path + "::" + i;
    if (Object.prototype.hasOwnProperty.call(edits || {}, k)) el.textContent = edits[k];
  });
}

async function load() {
  const {data} = await supabase.from("cms_pages").select("content_json").eq("slug", "site-content-published").eq("status", "published").maybeSingle();
  if (data?.content_json) apply(data.content_json);
}

let enabled = false;
document.addEventListener("click", e => {
  if (!enabled) return;
  const el = e.target.closest("[data-cms-key]");
  if (!el) return;
  e.preventDefault(); e.stopPropagation();
  nodes.forEach(n => { if (n !== el && n.isContentEditable) n.contentEditable = "false"; });
  el.contentEditable = "true"; el.spellcheck = true; el.focus();
  const range = document.createRange(); range.selectNodeContents(el); range.collapse(false);
  const sel = window.getSelection(); sel.removeAllRanges(); sel.addRange(range);
  parent.postMessage({type: "veerora:cms-selected", key: el.dataset.cmsKey, text: el.textContent}, "*");
}, true);
document.addEventListener("input", e => {
  const el = e.target.closest("[data-cms-key][contenteditable='true']");
  if (el) parent.postMessage({type: "veerora:cms-inline-edited", key: el.dataset.cmsKey, text: el.textContent}, "*");
}, true);
document.addEventListener("keydown", e => {
  if (!enabled) return;
  const el = e.target.closest("[data-cms-key][contenteditable='true']");
  if (!el) return;
  if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); el.blur(); }
}, true);
document.addEventListener("focusout", e => {
  const el = e.target.closest("[data-cms-key][contenteditable='true']");
  if (el) { parent.postMessage({type: "veerora:cms-inline-edited", key: el.dataset.cmsKey, text: el.textContent}, "*"); el.contentEditable = "false"; }
}, true);
window.addEventListener("message", e => {
  const d = e.data || {};
  if (d.type === "veerora:cms-edit-mode") {
    enabled = !!d.enabled;
    document.body.style.cursor = enabled ? "text" : "";
    nodes.forEach(n => {
      n.style.outline = enabled ? "1px dashed rgba(214,183,115,.35)" : "";
      n.style.outlineOffset = enabled ? "2px" : "";
      if (!enabled && n.isContentEditable) n.contentEditable = "false";
    });
  }
  if (d.type === "veerora:cms-preview-edits") apply(d.edits);
  if (d.type === "veerora:cms-set-text") {
    const el = nodes.find(n => n.dataset.cmsKey === d.key);
    if (el) el.textContent = d.text;
  }
});
if (window.parent === window) load();
