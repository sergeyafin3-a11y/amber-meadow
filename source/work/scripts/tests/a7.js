const S='/userfs/godot/app_userdata/Янтарный луг/save.json', fs=require('fs');
module.exports=async({b,open,idb,W,use,show,pic,tap,till})=>{ let p=await open();
 await W(12000); console.log(Object.keys(await idb(p)));
 if(1){ const txt=fs.readFileSync('/tmp/s/old_save.json','utf8'); await p.close(); p=await b.newPage(); await p.goto('http://localhost:8130/amber-meadow/logo.png');
  await p.evaluate(([k,t])=>new Promise((ok,no)=>{const r=indexedDB.open('/userfs'); r.onsuccess=()=>{const x=r.result.transaction('FILE_DATA','readwrite'),s=x.objectStore('FILE_DATA'); s.get(k).onsuccess=e=>{const v=e.target.result||{mode:33206}; v.contents=new TextEncoder().encode(t); v.timestamp=new Date(); s.put(v,k)}; const q=k.split('/'); for(let i=3;i<q.length;i++){s.put({timestamp:new Date(),mode:16895},q.slice(0,i).join('/'))} x.oncomplete=()=>{r.result.close();ok()}}; r.onerror=no}),[S,txt]); }
 await p.close(); await W(2000); p=await open(); await W(5000); await show(p,'НОВАЯ, заставка');
 await tap(p,163,163); await W(20000); await show(p,'НОВАЯ, продолжили'); if(!1) for(let i=0;i<14;i++){await p.keyboard.press('KeyE'); await W(1200)}
 const K=async(k,w=3500)=>{await p.keyboard.down(k); await W(700); await p.keyboard.up(k); await W(w)};
 await tap(p,455,243); await W(5000); await pic(p,'h1'); await p.keyboard.down('KeyS'); await W(9000); await p.keyboard.up('KeyS'); await W(500);
 await K('Escape'); await pic(p,'h2'); await K('Escape'); await K('Space',0); await pic(p,'h3');
 await K('Tab',4500); await tap(p,210,27); await W(4000); await pic(p,'h1'); await tap(p,532,257); await W(9000); await pic(p,'h2');
 await tap(p,470,329); await W(4000); await pic(p,'h3'); await tap(p,496,96); await W(6000); await pic(p,'h4'); await tap(p,572,329); await W(6000); await pic(p,'h5'); await W(4000); const o=await show(p,'после'); const j=JSON.parse(o[S]); const s=j.s||j; console.log(JSON.stringify(s.horses.map(h=>[h.name,h.look.shape,h.look.eye]))); console.log('готово');
};
