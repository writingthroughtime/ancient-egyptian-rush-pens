#!/usr/bin/env python3
"""Add the photo gallery (side-scrolling carousel) to docs/index.html, once.

Run from the docs/ folder:  python3 add_gallery.py
It inserts four pieces into index.html (CSS, the section's HTML, the JavaScript, and
the table-of-contents entry), each at a fixed anchor line, and refuses to run twice.
Photos go in figures/gallery/, captions in data/gallery.json (see make_gallery_json.py).
"""
import re, sys, pathlib

p = pathlib.Path("index.html")
s = p.read_text(encoding="utf-8")
if 'id="gallery"' in s:
    sys.exit("index.html already has the gallery, nothing to do")

def insert(anchor, text, before=True, count=1):
    global s
    n = s.count(anchor)
    if n != count:
        sys.exit(f"anchor not found exactly {count} time(s) ({n}): {anchor[:60]!r}")
    s = s.replace(anchor, text + anchor if before else anchor + text)

# 1. CSS, before the .missing rule
insert(".missing{", r"""/* photo gallery: a looping carousel, only the slots near the viewport hold an <img> */
.carousel{position:relative;margin:6px 0 4px;overflow:hidden;border-radius:6px}
.carousel .track{position:relative;height:var(--slot-h,360px)}
.carousel .slot{position:absolute;top:0;width:var(--slot-w,420px);padding:0 8px;box-sizing:border-box;
  display:flex;flex-direction:column;align-items:center;will-change:transform}
.carousel .slot img{width:100%;height:calc(var(--slot-h,360px) - 54px);object-fit:contain;display:block;
  border-radius:6px;background:rgba(255,255,255,.03);cursor:zoom-in}
.carousel .slot .cap{color:var(--muted);font-size:13px;line-height:1.35;text-align:center;margin-top:6px;
  max-height:40px;overflow:hidden;width:100%}
.carousel .slot .cap b{color:var(--text);font-weight:normal}
.carousel .nav{position:absolute;top:50%;transform:translateY(-50%);z-index:2;width:42px;height:42px;
  border-radius:999px;border:1px solid var(--line);background:rgba(5,5,5,.7);color:var(--text);
  font-size:22px;line-height:1;cursor:pointer;backdrop-filter:blur(4px);transition:background .15s}
.carousel .nav:hover{background:rgba(220,199,160,.18)}
.carousel .nav.prev{left:8px}.carousel .nav.next{right:8px}
.carousel.dragging{cursor:grabbing}
.carousel .pos{position:absolute;right:12px;bottom:8px;font-size:12px;color:var(--muted);
  background:rgba(5,5,5,.6);padding:2px 8px;border-radius:999px}
.lightbox{position:fixed;inset:0;z-index:60;background:rgba(3,3,3,.9);display:flex;flex-direction:column;
  align-items:center;justify-content:center;padding:24px;cursor:zoom-out}
.lightbox img{max-width:96vw;max-height:84vh;object-fit:contain;border-radius:6px}
.lightbox .cap{color:var(--muted);margin-top:12px;font-size:14px;text-align:center;max-width:900px}
""")

# 2. the section, after the nib-finder cards
insert('  <div id="view-nib-finder"></div>\n', r"""
  <div class="part" id="gallery">
    <h2>Photo gallery</h2>
    <p>Photographs from the work. Scroll sideways, drag, or use the arrows; the strip loops. Click a photo to see it
       at full size.</p>
  </div>
  <section class="card" id="gallery-carousel" style="margin-bottom:22px">
    <div id="carousel"><div class="loading">Loading…</div></div>
  </section>
""", before=False)

# 3. the JavaScript, before main()
insert("async function main(){", r"""/* ---------- photo gallery ----------
   data/gallery.json lists the photos in order: [{file, caption}], file relative to figures/gallery/.
   The strip is a ring: slot k shows photo ((k mod n)+n) mod n, so it loops both ways. Only
   the slots within RESERVE of the visible ones exist in the DOM and hold an <img>, so the
   photo files are fetched as they come near and dropped again as they go away. */
const RESERVE=5;
let GAL=null;
async function buildGallery(){
  const box=document.getElementById("carousel");
  let photos=[];
  try{photos=await (await fetch("data/gallery.json")).json();}catch(e){}
  if(!Array.isArray(photos)||!photos.length){box.innerHTML='<div class="missing">No photos yet: put them in <code>figures/gallery/</code> and list them in <code>data/gallery.json</code> (<code>make_gallery_json.py</code> writes the list).</div>';return;}
  box.innerHTML="";
  const car=el("div",{class:"carousel"},box);
  const track=el("div",{class:"track"},car);
  const prev=el("button",{class:"nav prev","aria-label":"previous",text:"‹"},car);
  const next=el("button",{class:"nav next","aria-label":"next",text:"›"},car);
  const pos=el("div",{class:"pos"},car);
  GAL={photos,n:photos.length,center:0,slots:new Map(),car,track,pos,w:420,h:360};
  const size=()=>{
    const W=car.clientWidth||900;
    const perView=W>=1100?3:W>=700?2:1;
    GAL.w=Math.floor(W/perView); GAL.h=Math.round(Math.min(420,Math.max(260,GAL.w*0.8)));
    car.style.setProperty("--slot-w",GAL.w+"px"); car.style.setProperty("--slot-h",GAL.h+"px");
    layoutGallery();
  };
  window.addEventListener("resize",size); size();
  const step=d=>{animateTo(Math.round(GAL.center)+d);};
  prev.addEventListener("click",()=>step(-1)); next.addEventListener("click",()=>step(1));
  // drag with the pointer
  let drag=null;
  car.addEventListener("pointerdown",ev=>{if(ev.target.closest(".nav"))return;drag={x:ev.clientX,c:GAL.center,moved:false,id:ev.pointerId};});
  car.addEventListener("pointermove",ev=>{if(!drag)return;const dx=ev.clientX-drag.x;if(!drag.moved&&Math.abs(dx)<4)return;
    if(!drag.moved){car.setPointerCapture(drag.id);car.classList.add("dragging");}drag.moved=true;GAL.center=drag.c-dx/GAL.w;layoutGallery();});
  const end=()=>{if(drag&&drag.moved)animateTo(Math.round(GAL.center));drag=null;car.classList.remove("dragging");};
  car.addEventListener("pointerup",end); car.addEventListener("pointercancel",end);
  // horizontal wheel or trackpad
  let wheelAcc=0, wheelTimer=null;
  car.addEventListener("wheel",ev=>{const d=Math.abs(ev.deltaX)>Math.abs(ev.deltaY)?ev.deltaX:(ev.shiftKey?ev.deltaY:0);if(!d)return;ev.preventDefault();
    wheelAcc+=d; GAL.center+=d/GAL.w; layoutGallery(); clearTimeout(wheelTimer); wheelTimer=setTimeout(()=>animateTo(Math.round(GAL.center)),120);},{passive:false});
  car.addEventListener("keydown",ev=>{if(ev.key==="ArrowLeft")step(-1);if(ev.key==="ArrowRight")step(1);}); car.tabIndex=0;
}
function animateTo(target){
  const from=GAL.center, t0=performance.now(), dur=260;
  function tick(now){const u=Math.min(1,(now-t0)/dur), e=1-Math.pow(1-u,3);GAL.center=from+(target-from)*e;layoutGallery();if(u<1)requestAnimationFrame(tick);}
  requestAnimationFrame(tick);
}
function layoutGallery(){
  if(!GAL)return;
  const {photos,n,center,slots,track,car,w,h,pos}=GAL;
  const W=car.clientWidth||900, perView=Math.max(1,Math.round(W/w));
  const first=Math.floor(center-perView/2), last=Math.ceil(center+perView/2);
  const lo=first-RESERVE, hi=last+RESERVE;
  for(const[k,node]of slots){if(k<lo||k>hi){node.remove();slots.delete(k);}}
  for(let k=lo;k<=hi;k++){
    let node=slots.get(k);
    if(!node){
      const ph=photos[((k%n)+n)%n];
      node=el("div",{class:"slot"},track);
      const img=el("img",{src:"figures/gallery/"+ph.file,alt:ph.caption||ph.file,loading:"lazy",decoding:"async"},node);
      img.addEventListener("error",()=>{img.replaceWith(el("div",{class:"missing",text:ph.file+" is not there yet"}));});
      img.addEventListener("click",ev=>{if(car.classList.contains("dragging"))return;openLightbox(ph);});
      el("div",{class:"cap",html:ph.caption||("<b>"+ph.file+"</b>")},node);
      slots.set(k,node);
    }
    node.style.transform=`translateX(${(W-w)/2+(k-center)*w}px)`;
  }
  const cur=((Math.round(center)%n)+n)%n;
  pos.textContent=`${cur+1} / ${n}`;
}
function openLightbox(ph){
  const lb=el("div",{class:"lightbox"},document.body);
  el("img",{src:"figures/gallery/"+ph.file,alt:ph.caption||ph.file},lb);
  el("div",{class:"cap",html:ph.caption||ph.file},lb);
  const kill=()=>lb.remove();
  lb.addEventListener("click",kill);
  document.addEventListener("keydown",function esc(ev){if(ev.key==="Escape"){kill();document.removeEventListener("keydown",esc);}});
}

""")

# 4. table of contents entry and the call in main()
def replace(old, new):
    global s
    if s.count(old) != 1:
        sys.exit(f"anchor not found exactly once: {old[:60]!r}")
    s = s.replace(old, new)
replace('      ...cardsOf("nib-finder").map(([id,t])=>[id,t,[]])]]];',
        '      ...cardsOf("nib-finder").map(([id,t])=>[id,t,[]])]],\n    ["gallery","Photo gallery",[]]];')
replace("main(); loadSections();", "main(); loadSections(); buildGallery();")

p.write_text(s, encoding="utf-8")
print("gallery added to index.html")
