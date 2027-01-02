import {supabase} from "./supabase-client.js";

const esc = v => String(v ?? "").replace(/[&<>"']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));

/* Turn plain text into safe HTML paragraphs. Supports [label](https://...) and bare links. */
function linkify(text){
  const links = [];
  let html = esc(text);
  html = html.replace(/\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)/g, (m, label, url) => {
    links.push('<a href="' + url + '" target="_blank" rel="noopener">' + label + "</a>");
    return "\u0000" + (links.length - 1) + "\u0000";
  });
  html = html.replace(/(https?:\/\/[^\s<]+|www\.[^\s<]+)/g, m => {
    const clean = m.replace(/[.,;:!?]+$/, "");
    const trail = m.slice(clean.length);
    const href = clean.startsWith("www.") ? "https://" + clean : clean;
    links.push('<a href="' + href + '" target="_blank" rel="noopener">' + clean + "</a>");
    return "\u0000" + (links.length - 1) + "\u0000" + trail;
  });
  return html.replace(/\u0000(\d+)\u0000/g, (m, i) => links[Number(i)]);
}
function renderBody(text){
  return String(text || "").trim().split(/\n{2,}/).filter(Boolean)
    .map(p => "<p>" + linkify(p).replace(/\n/g, "<br>") + "</p>").join("");
}
const fmtDate = v => { try { return new Date(v).toLocaleDateString(undefined, {day:"numeric", month:"short", year:"numeric"}); } catch { return ""; } };
const mediaTag = (m, cls) => m.kind === "video"
  ? '<video controls preload="metadata" playsinline' + (cls ? ' class="' + cls + '"' : "") + ' src="' + esc(m.url) + '"></video>'
  : '<img src="' + esc(m.url) + '" alt="' + esc(m.caption || "VEERORA update") + '" loading="lazy"' + (cls ? ' class="' + cls + '"' : "") + ">";

async function getPosts(limit){
  const {data, error} = await supabase.from("posts").select("*").eq("status", "published")
    .order("published_at", {ascending:false}).limit(limit || 50);
  if(error){ console.error(error); return []; }
  return data || [];
}
async function getMedia(ids){
  if(!ids.length) return [];
  const {data} = await supabase.from("post_media").select("*").in("post_id", ids).order("sort_order", {ascending:true});
  return data || [];
}

function card(p, base){
  const href = base + "post.html?id=" + encodeURIComponent(p.id);
  return '<article class="post-card reveal visible"><a class="post-card-link" href="' + href + '">' +
    '<div class="post-thumb">' + (p.thumbnail_path ? '<img src="' + esc(p.thumbnail_path) + '" alt="' + esc(p.thumbnail_text) + '" loading="lazy">' : "") + "</div>" +
    '<div class="post-card-body"><span class="post-section">' + esc(p.section) + "</span>" +
    '<p class="post-card-text">' + esc(p.thumbnail_text) + "</p>" +
    '<span class="post-readmore">Read more</span></div></a></article>';
}

async function initHome(){
  const grid = document.querySelector("[data-posts-home]");
  if(!grid) return;
  const ps = await getPosts(6);
  const section = grid.closest("section");
  if(!ps.length){ if(section) section.hidden = true; return; }
  grid.innerHTML = ps.map(p => card(p, "updates/")).join("");
  if(section) section.hidden = false;
}

async function initList(){
  const grid = document.querySelector("[data-posts-list]");
  if(!grid) return;
  const ps = await getPosts(100);
  if(!ps.length){ grid.innerHTML = '<p class="post-list-empty">Updates will appear here soon.</p>'; return; }
  grid.innerHTML = ps.map(p => card(p, "")).join("");
}

async function initRead(){
  const mount = document.querySelector("[data-post-read]");
  if(!mount) return;
  const id = new URLSearchParams(location.search).get("id");
  let post = null;
  if(id && /^[0-9a-f-]{36}$/i.test(id)){
    const {data, error} = await supabase.from("posts").select("*").eq("id", id).eq("status", "published").maybeSingle();
    if(!error) post = data;
  }
  if(!post){
    mount.innerHTML = '<div class="post-empty"><h1>Update not found</h1><p>This update is not available. It may have been removed or not published yet.</p><a class="button" href="index.html">Back to updates</a></div>';
    return;
  }
  document.title = (post.title || post.thumbnail_text) + " | VEERORA MUN 2027";
  const media = await getMedia([post.id]);
  const gallery = media.length
    ? '<div class="post-gallery">' + media.map(m => "<figure>" + mediaTag(m) + "</figure>").join("") + "</div>" : "";
  const meta = '<div class="post-meta"><span class="post-section">' + esc(post.section) + "</span><span>" + esc(fmtDate(post.published_at || post.created_at)) + "</span></div>";
  mount.innerHTML = '<a class="post-back" href="index.html">← All updates</a>' +
    '<article class="post-article">' +
      (post.thumbnail_path ? '<img class="post-hero" src="' + esc(post.thumbnail_path) + '" alt="' + esc(post.thumbnail_text) + '">' : "") +
      '<div class="post-article-head">' + meta +
        "<h1>" + esc(post.title || post.thumbnail_text) + "</h1>" +
      "</div>" +
      (post.body && post.body.trim() ? '<div class="post-body">' + renderBody(post.body) + "</div>" : "") +
      gallery +
    "</article>";
}

initHome();
initList();
initRead();
