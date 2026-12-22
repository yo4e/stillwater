// Six square, 90° rectilinear Godot captures per station. This viewer uses only Canvas2D.
const faces = ['front','right','back','left','up','down'];
const names = ['水辺','林の中','対岸'];
const degrees = Math.PI/180;
const focal = (w,h) => Math.max(w*.31, Math.min(h*.81, Math.max(h*.52, w*.78)));
const clamp = (x,a,b) => Math.max(a,Math.min(b,x));
const limitPitch = p => clamp(p,-Math.PI/2,Math.PI/2);

async function loadCube(id) {
  const images = await Promise.all(faces.map(face => new Promise((resolve,reject) => {
    const image = new Image();
    image.onload = () => resolve(image);
    image.onerror = () => reject(new Error('Missing panorama face: '+face));
    image.decoding = 'async';
    image.src = new URL('view'+id+'_'+face+'.jpg',import.meta.url).href;
  })));
  const n = Math.min(images[0].naturalWidth, matchMedia('(pointer: coarse)').matches ? 1024 : 1536);
  const tmp = document.createElement('canvas');
  tmp.width = tmp.height = n;
  const ctx = tmp.getContext('2d',{alpha:false,willReadFrequently:true});
  ctx.imageSmoothingQuality = 'high';
  const pixels = images.map(image => {
    ctx.drawImage(image,0,0,n,n);
    return new Uint32Array(ctx.getImageData(0,0,n,n).data.buffer);
  });
  tmp.width=tmp.height=1;
  return {n,pixels};
}

// Mix two channels at a time. The upper and lower channel pairs use the same weights.
const mask=0x00ff00ff;
function mix(a,b,t){
  const i=256-t;
  const rb=(((a&mask)*i+(b&mask)*t)>>>8)&mask;
  const ga=(((a>>>8)&mask)*i+((b>>>8)&mask)*t)&0xff00ff00;
  return rb|ga;
}

function raster(cube,frame,start,end,yaw,pitch,sharp) {
  const {n,pixels}=cube, {w,h,out}=frame;
  const sy=Math.sin(yaw), cy=Math.cos(yaw), sp=Math.sin(pitch), cp=Math.cos(pitch);
  const f=focal(w,h), reach=n/2;
  const dx=cy, dz=sy, left=(1-w)/2;
  let k=w*start;
  for(let j=start;j<end;j++){
    const v=(h-1)/2-j, y=sp*f+cp*v, ay=Math.abs(y), forward=cp*f-sp*v;
    let x=sy*forward+cy*left, z=-cy*forward+sy*left;
    for(let i=0;i<w;i++,x+=dx,z+=dz){
      const ax=Math.abs(x),az=Math.abs(z);
      let face,u,b,r;
      if(az>=ax && az>=ay){
        r=reach/az;face=z<0?0:2;u=z<0?x:-x;b=-y;
      }else if(ax>=ay){
        r=reach/ax;face=x>0?1:3;u=x>0?z:-z;b=-y;
      }else{
        r=reach/ay;face=y>0?4:5;u=x;b=y>0?-z:z;
      }
      const data=pixels[face];
      if(!sharp){
        const ix=Math.min(n-1,(reach+u*r)|0),iy=Math.min(n-1,(reach+b*r)|0);
        out[k++]=data[iy*n+ix];
      }else{
        const sx=clamp(reach+u*r-.5,0,n-1),syy=clamp(reach+b*r-.5,0,n-1);
        const ix=Math.min(n-2,sx|0),iy=Math.min(n-2,syy|0);
        const tx=((sx-ix)*256)|0,ty=((syy-iy)*256)|0,idx=iy*n+ix;
        out[k++]=mix(mix(data[idx],data[idx+1],tx),mix(data[idx+n],data[idx+n+1],tx),ty);
      }
    }
  }
}

export async function album(reason){
  if(document.getElementById('tour'))return;
  const root=document.createElement('section');
  root.id='tour';
  root.lang='ja';
  root.setAttribute('aria-label','湖と林の360°ビュー');
  root.innerHTML=`
    <style>
      #tour{position:fixed;inset:0;z-index:2147483646;display:block;isolation:isolate;overflow:hidden;user-select:none;-webkit-user-select:none;color:#fff;background:#132a2e;font:400 15px/1.55 "Hiragino Sans","Yu Gothic",sans-serif;letter-spacing:.035em;text-align:left;color-scheme:dark;--pad:clamp(14px,2vw,28px)}
      #tour *{box-sizing:border-box}
      #tour [hidden]{display:none!important}
      #tour canvas{position:absolute;inset:0;display:block;width:100%;height:100%;max-width:none;outline:none;cursor:grab;touch-action:none;border:none;background:none}
      #tour canvas:active{cursor:grabbing}
      #tour button{all:unset;font:inherit;letter-spacing:inherit;box-sizing:border-box;display:grid;place-items:center;cursor:pointer;touch-action:manipulation;border-radius:99px;white-space:nowrap;-webkit-tap-highlight-color:transparent}
      #tour button:focus-visible{outline:2px solid white;outline-offset:3px}
      #tour .glass{background:#071617bf;border:1px solid #defffc38;box-shadow:0 4px 22px #001d2628;backdrop-filter:blur(14px);-webkit-backdrop-filter:blur(14px)}
      #tour header{position:absolute;top:calc(var(--pad) + env(safe-area-inset-top));left:calc(var(--pad) + env(safe-area-inset-left));display:flex;align-items:center;gap:12px;max-width:calc(100% - 2 * var(--pad) - env(safe-area-inset-left) - env(safe-area-inset-right));border-radius:18px;padding:6px 10px 6px 16px}
      #tour header strong{font-size:14px;font-weight:500;white-space:nowrap;line-height:28px}
      #tour header span{font-size:14px;color:#eff9f8;padding-left:14px;border-left:1px solid #d3efec47;overflow-wrap:anywhere}
      #tour header button{flex:none;width:34px;height:34px}
      #tour header button:hover,#tour nav button:hover{background:#ffffff24}
      #tour header.brief{padding:4px 14px;pointer-events:none}
      #tour footer{position:absolute;inset:auto 0 calc(18px + env(safe-area-inset-bottom)) 0;text-align:center;display:grid;justify-items:center;gap:10px;pointer-events:none}
      #tour nav{pointer-events:auto;border-radius:40px;padding:5px;display:flex;gap:3px}
      #tour nav button{font-size:15px;font-weight:500;width:clamp(78px,23vw,108px);height:44px;}
      #tour nav button[aria-pressed=true]{background:#fbfaf1;color:#153334}
      #tour footer span{color:white;font-size:14px;letter-spacing:.06em;text-shadow:0 1px 4px #001619,0 0 9px #001619}
      #tour .touch{display:none}
      #tour .notice{position:absolute;top:50%;left:50%;transform:translate(-50%,-50%);padding:12px 22px;text-align:center;border-radius:22px;white-space:nowrap}
      #tour .notice button{margin:8px auto 0;padding:8px 20px;background:#fff;color:#153334}
      @media(pointer:coarse){#tour .touch{display:inline}#tour .mouse{display:none}}
      @media(max-width:650px){#tour header:not(.brief){display:grid;grid-template-columns:auto 34px;gap:0 6px;padding:6px 8px 12px 15px}#tour header span{grid-column:1/-1;grid-row:2;padding:0 10px 0 0;border:0}}
      @media(max-height:425px){#tour footer{bottom:calc(8px + env(safe-area-inset-bottom));gap:3px}#tour nav button{height:38px}#tour footer span{display:none!important}}
    </style>
    <canvas tabindex="0" aria-label="水辺のパノラマ。ドラッグまたは矢印キーで見回す"></canvas>
    <header class="glass"><strong>360°ビュー</strong><span>WebGL 2 が使えないため、散策地点を切り替えて見渡せます。</span>
      <button type="button" aria-label="説明を閉じる"><svg width="18" height="18" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" aria-hidden="true"><path d="M5 5L15 15M15 5L5 15"/></svg></button>
    </header>
    <div class="notice glass" role="status"></div>
    <footer>
      <nav class="glass" aria-label="散策地点">${names.map(name=>'<button type="button" aria-pressed="false">'+name+'</button>').join('')}</nav>
      <span class="mouse">ドラッグ・矢印キーで見回す</span><span class="touch">スワイプで見回す</span>
    </footer>`;
  document.body.appendChild(root);
  const $=q=>root.querySelector(q);
  const canvas=$('canvas'),ctx=canvas.getContext('2d',{alpha:false}),note=$('.notice');
  if(reason)root.querySelector("header span").textContent=reason;
  const controls=[...root.querySelectorAll('nav button')];
  const angles=names.map(()=>({yaw:0,pitch:-5*degrees}));
  const keys=new Set();
  let cube,angle,station=-1,request=0,drag=null,raf=0,last=0,finish=0,version=0;
  let preview,detail;
  function buffer(old,sharp){
    const width=Math.max(1,root.clientWidth),height=Math.max(1,root.clientHeight);
    const ratio=Math.min(sharp?Math.min(devicePixelRatio||1,2):1,Math.sqrt((sharp?2500000:245000)/(width*height)));
    const w=Math.max(1,Math.round(width*ratio)),h=Math.max(1,Math.round(height*ratio));
    if(old && old.w===w && old.h===h)return old;
    const image=ctx.createImageData(w,h);
    return {image,w,h,out:new Uint32Array(image.data.buffer)};
  }
  function show(frame){
    if(canvas.width!==frame.w||canvas.height!==frame.h){
      canvas.width=frame.w;canvas.height=frame.h;
    }
    ctx.putImageData(frame.image,0,0);
  }
  function refine(ticket){
    if(!root.isConnected||ticket!==version)return;
    detail=buffer(detail,true);
    let start=0;
    function block(){
      if(!root.isConnected||ticket!==version)return;
      const stop=performance.now()+8;
      do{
        const end=Math.min(detail.h,start+24);
        raster(cube,detail,start,end,angle.yaw,angle.pitch,true);
        start=end;
      }while(start<detail.h && performance.now()<stop);
      if(start<detail.h)requestAnimationFrame(block);
      else show(detail);
    }
    block();
  }
  function draw(now){
    raf=0;
    if(!root.isConnected||!cube)return;
    const dt=clamp((now-last)/1000,1/120,.06);
    last=now;
    if(keys.size){
      angle.yaw+=(keys.has('ArrowRight')-keys.has('ArrowLeft'))*dt*1.12;
      angle.pitch=limitPitch(angle.pitch+(keys.has('ArrowUp')-keys.has('ArrowDown'))*dt*.86);
    }
    preview=buffer(preview,false);
    raster(cube,preview,0,preview.h,angle.yaw,angle.pitch,false);
    show(preview);
    if(keys.size)raf=requestAnimationFrame(draw);
    else{const ticket=version;finish=setTimeout(()=>refine(ticket),110)}
  }
  function update(){
    ++version;
    clearTimeout(finish);
    if(!raf)raf=requestAnimationFrame(draw);
  }
  async function visit(id){
    const ticket=++request;
    note.hidden=true;
    if(id===station)return;
    note.textContent='景色を読み込み中…';
    note.hidden=false;
    try{
      const scene=await loadCube(id);
      if(ticket!==request)return;
      station=id;cube=scene;angle=angles[id];drag=null;keys.clear();
      controls.forEach((control,i)=>control.setAttribute('aria-pressed',String(i===id)));
      canvas.setAttribute('aria-label',names[id]+'のパノラマ。ドラッグまたは矢印キーで見回す');
      note.hidden=true;
      update();
    }catch(err){
      if(ticket!==request)return;
      console.warn(err);
      note.textContent='景色を読み込めませんでした';
      const retry=document.createElement('button');
      retry.textContent='再読み込み';retry.onclick=()=>visit(id);
      note.appendChild(retry);
    }
  }
  $('header button').onclick=()=>{
    $('header span').hidden=true;$('header button').hidden=true;
    $('header').classList.add('brief');canvas.focus({preventScroll:true});
  };
  controls.forEach((control,i)=>control.onclick=()=>visit(i));
  canvas.onpointerdown=e=>{
    if(!angle||drag||e.button!==0)return;
    drag={id:e.pointerId,x:e.clientX,y:e.clientY};
    canvas.setPointerCapture(e.pointerId);
  };
  canvas.onpointermove=e=>{
    if(!drag||drag.id!==e.pointerId)return;
    const speed=1/focal(root.clientWidth,root.clientHeight);
    angle.yaw+=(drag.x-e.clientX)*speed;
    angle.pitch=limitPitch(angle.pitch+(e.clientY-drag.y)*speed);
    drag.x=e.clientX;drag.y=e.clientY;
    update();
  };
  canvas.onlostpointercapture=canvas.onpointercancel=canvas.onpointerup=e=>{
    if(drag?.id===e.pointerId)drag=null;
  };
  function arrow(e){
    if(!root.isConnected||!angle||e.metaKey||e.ctrlKey||e.altKey||!/^Arrow(Left|Right|Up|Down)$/.test(e.key))return;
    e.preventDefault();e.stopPropagation();
    if(e.type==='keydown'){
      if(keys.has(e.key))return;
      if(!keys.size)last=performance.now();
      // Register even the shortest taps, including keyup before the next rendered frame.
      angle.yaw+=((e.key==='ArrowRight')-(e.key==='ArrowLeft'))*1.5*degrees;
      angle.pitch=limitPitch(angle.pitch+((e.key==='ArrowUp')-(e.key==='ArrowDown'))*1.5*degrees);
      keys.add(e.key);
    }else keys.delete(e.key);
    update();
  }
  window.addEventListener('keydown',arrow,true);
  window.addEventListener('keyup',arrow,true);
  window.addEventListener('blur',()=>{keys.clear();drag=null;update()});
  window.addEventListener('resize',update);
  canvas.focus({preventScroll:true});
  await visit(0);
}
