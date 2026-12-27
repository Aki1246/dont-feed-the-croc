// Garde le jeu sur le téléphone. Changer V à chaque nouvelle version.
const V='croc-16.4',FILES=['./','index.html','fonts.css','manifest.webmanifest','icon-180.png','icon-192.png','icon-512.png'];
self.addEventListener('install',e=>e.waitUntil(caches.open(V).then(c=>c.addAll(FILES.map(f=>new Request(f,{cache:'reload'})))).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil((async()=>{const old=(await caches.keys()).filter(n=>n.startsWith('croc-')&&n!==V);await Promise.all(old.map(n=>caches.delete(n)));await self.clients.claim();
  // avant la version 11, la page ne sait pas se recharger seule
  if(old.some(n=>+n.slice(5)<11))for(const c of await self.clients.matchAll({type:'window'}))c.navigate(c.url).catch(()=>{})})()));
self.addEventListener('fetch',e=>{if(e.request.method==='GET')e.respondWith(caches.open(V).then(c=>c.match(e.request,{ignoreSearch:true})).then(r=>r||fetch(e.request)))});
