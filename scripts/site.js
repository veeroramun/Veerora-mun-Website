const toggle=document.querySelector('.menu');
const links=document.querySelector('.nav-links');
if(toggle&&links){
  const closeMenu=()=>{
    links.classList.remove('open');
    toggle.setAttribute('aria-expanded','false');
    toggle.setAttribute('aria-label','Open navigation');
    toggle.textContent='Menu';
  };
  toggle.addEventListener('click',()=>{
    const open=links.classList.toggle('open');
    toggle.setAttribute('aria-expanded',String(open));
    toggle.setAttribute('aria-label',open?'Close navigation':'Open navigation');
    toggle.textContent=open?'Close':'Menu';
  });
  links.querySelectorAll('a').forEach(a=>a.addEventListener('click',closeMenu));
  document.addEventListener('keydown',e=>{
    if(e.key==='Escape'&&links.classList.contains('open')){
      closeMenu();
      toggle.focus();
    }
  });
  window.addEventListener('resize',()=>{
    if(window.innerWidth>820)closeMenu();
  });
}
document.querySelectorAll('[data-year]').forEach(el=>el.textContent=new Date().getFullYear());

const dropdownGroups=document.querySelectorAll('.nav-group');
dropdownGroups.forEach(group=>{
  const trigger=group.querySelector('.nav-dropdown-toggle');
  const panel=group.querySelector('.nav-dropdown');
  if(!trigger||!panel)return;
  trigger.addEventListener('click',()=>{
    const willOpen=!group.classList.contains('open');
    dropdownGroups.forEach(other=>{
      other.classList.remove('open');
      const button=other.querySelector('.nav-dropdown-toggle');
      if(button)button.setAttribute('aria-expanded','false');
    });
    group.classList.toggle('open',willOpen);
    trigger.setAttribute('aria-expanded',String(willOpen));
  });
  panel.querySelectorAll('a').forEach(link=>link.addEventListener('click',()=>{
    group.classList.remove('open');
    trigger.setAttribute('aria-expanded','false');
    if(links&&links.classList.contains('open'))closeMenuIfAvailable();
  }));
});
function closeMenuIfAvailable(){
  if(!toggle||!links)return;
  links.classList.remove('open');
  toggle.setAttribute('aria-expanded','false');
  toggle.setAttribute('aria-label','Open navigation');
  toggle.textContent='Menu';
}
document.addEventListener('click',event=>{
  if(!event.target.closest('.nav-group')){
    dropdownGroups.forEach(group=>{
      group.classList.remove('open');
      const button=group.querySelector('.nav-dropdown-toggle');
      if(button)button.setAttribute('aria-expanded','false');
    });
  }
});
document.addEventListener('keydown',event=>{
  if(event.key==='Escape'){
    dropdownGroups.forEach(group=>{
      group.classList.remove('open');
      const button=group.querySelector('.nav-dropdown-toggle');
      if(button)button.setAttribute('aria-expanded','false');
    });
  }
});

/* Shared Phase I polish: scroll progress bar, header state and scroll reveal. */
(()=>{
  const bar=document.createElement('div');
  bar.className='scroll-progress';bar.setAttribute('aria-hidden','true');document.body.appendChild(bar);
  const header=document.querySelector('.site-header');
  let raf=false;
  const paint=()=>{
    raf=false;
    const max=document.documentElement.scrollHeight-window.innerHeight;
    const p=max>0?Math.min(1,Math.max(0,window.scrollY/max)):0;
    bar.style.transform='scaleX('+p+')';
    if(header)header.classList.toggle('scrolled',window.scrollY>12);
  };
  const onScroll=()=>{if(!raf){raf=true;window.requestAnimationFrame(paint);}};
  window.addEventListener('scroll',onScroll,{passive:true});
  window.addEventListener('resize',onScroll);
  paint();
  if('IntersectionObserver' in window && !window.matchMedia('(prefers-reduced-motion: reduce)').matches){
    const observer=new IntersectionObserver(entries=>entries.forEach(entry=>{
      if(entry.isIntersecting){entry.target.classList.add('visible');observer.unobserve(entry.target);}
    }),{threshold:.1,rootMargin:'0px 0px -6% 0px'});
    document.querySelectorAll('.reveal').forEach(el=>{if(!el.classList.contains('visible'))observer.observe(el);});
  }else{
    document.querySelectorAll('.reveal').forEach(el=>el.classList.add('visible'));
  }
})();

/* Keep the public committee navigation focused on the currently announced committee. */
document.querySelectorAll('.committee-nav-dropdown a').forEach(link=>{
 const href=link.getAttribute('href')||'';
 if(['deadlock-parliament.html','fate-of-olympus.html','atomic-policy-1945.html','unga-specpol.html','unsc.html','ipl-auction.html'].some(file=>href.endsWith(file)))link.remove();
});
