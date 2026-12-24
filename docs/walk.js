'use strict';
(async()=>{
  const $=id=>document.getElementById(id);
  const canvas=$('canvas'),loading=$('loading'),progress=$('bar');
  const config=window.StillwaterConfig;
  let stopped=false, nTimer,timer,toolsTimer,failTimer;
  window.lakeReady=window.lakeFocus=false;
  window.lakeHop=null;
  const seat=$('seat');
  window.lakeBench=state=>{
    seat.hidden=!state;
    seat.classList.toggle('resting',state===2);
    $('seatLabel').textContent=state===2?'立ち上がる':'ベンチに座る';
  };
  seat.onclick=()=>{
    if(seat.hidden||!$('help').hidden)return;
    canvas.focus({preventScroll:true});
    // Use Godot's own input path so the very first tap also unlocks Web Audio.
    for(const type of ['keydown','keyup']){
      canvas.dispatchEvent(new KeyboardEvent(type,{key:'e',code:'KeyE',cancelable:true}));
    }
  };
  window.lakeNotice=msg=>{
    clearTimeout(nTimer);
    $('notice').textContent=msg;
    $('notice').style.opacity=1;
    nTimer=setTimeout(()=>$('notice').style.opacity=0,1800);
  };
  function quiet(){
    $('tools').classList.remove('quiet');
    clearTimeout(toolsTimer);
    toolsTimer=setTimeout(()=>{if($('help').hidden)$('tools').classList.add('quiet')},3800);
  }
  function dismiss(){
    $('hint').style.opacity=0;
    quiet();
  }
  window.toggleLakeHelp=()=>{
    dismiss();
    const el=$('help');
    el.hidden=!el.hidden;
    $('how').setAttribute('aria-expanded',String(!el.hidden));
    if(!el.hidden && document.pointerLockElement)document.exitPointerLock();
    if(el.hidden)canvas.focus();
  };
  $('how').onclick=$('close').onclick=window.toggleLakeHelp;
  document.querySelectorAll('[data-hop]').forEach(b=>b.onclick=()=>{
    window.lakeHop=Number(b.dataset.hop);
    window.toggleLakeHelp();
  });
  if(!document.fullscreenEnabled)$('full').hidden=true;
  $('full').onclick=async()=>{
    try{
      if(document.fullscreenElement)await document.exitFullscreen();
      else await document.documentElement.requestFullscreen();
      canvas.focus();
    }catch{window.lakeNotice('全画面表示が許可されていません')}
  };
  const bootFetch=window.fetch;
  async function tour(reason){
    if(stopped)return;
    stopped=true;
    clearTimeout(failTimer);
    window.fetch=bootFetch;
    $('overlay').hidden=true;
    canvas.hidden=true;
    try{
      const {album}=await import('./album.js');
      await album(reason);
      loading.hidden=true;
    }catch(e){
      $('loadlabel').textContent='ブラウザでページを再読み込みしてください。';
      console.warn(e);
    }
  }
  try{
    if(typeof Engine==='undefined')return tour('3Dの読み込みに失敗したため、景色を360度で表示しています。');
    const missing=Engine.getMissingFeatures({threads:false});
    if(missing.length)return tour();
    if(!('DecompressionStream' in window))return tour('このブラウザでは3D散策の代わりに、景色を360度で表示しています。');
    const source=new URL('index.wasm',document.baseURI);
    const pack=new URL(config.mainPack,document.baseURI);
    window.fetch=async function(input,init){
      const url=new URL(input instanceof Request?input.url:input,document.baseURI);
      if(url.href===pack.href){
        url.searchParams.set('v',config.fileSizes[config.mainPack]);
        return bootFetch.call(window,url,init);
      }
      if(url.href!==source.href)return bootFetch.call(window,input,init);
      const data=await bootFetch.call(window,new URL('engine.bin',document.baseURI),init);
      if(!data.ok||!data.body)throw Error('Engine loading failed');
      const stream=data.body.pipeThrough(new DecompressionStream('gzip'));
      return new Response(stream,{headers:{'Content-Type':'application/wasm','Content-Length':String(config.fileSizes['index.wasm'])}});
    };
    const engine=new Engine(config);
    const failed=()=>tour('3Dの起動に失敗したため、景色を360度で表示しています。');
    failTimer=setTimeout(failed,70000);
    window.addEventListener('unhandledrejection',failed,{once:true});
    await engine.startGame({onProgress(load,total){
      if(total>0)progress.style.transform='scaleX('+Math.min(.935,.06+.87*load/total)+')';
    }});
    window.fetch=bootFetch;
    const poll=()=>{
      if(stopped)return;
      if(!window.lakeReady){requestAnimationFrame(poll);return}
      clearTimeout(failTimer);
      window.removeEventListener('unhandledrejection',failed);
      document.title='湖畔の朝 · Stillwater';
      progress.style.transform='scaleX(1)';
      loading.style.opacity=0;
      loading.style.pointerEvents='none';
      setTimeout(()=>loading.hidden=true,430);
      $('overlay').hidden=false;
      canvas.focus();
      canvas.addEventListener('pointerdown',dismiss);
      canvas.addEventListener('keydown',dismiss);
      canvas.addEventListener('pointermove',e=>{if(!document.pointerLockElement&&e.clientY<95)quiet()});
      document.addEventListener('pointerlockchange',()=>{
        if(document.pointerLockElement){$('tools').classList.add('quiet');window.lakeNotice('Esc でマウスを解除')}
        else quiet();
      });
      if(matchMedia('(pointer:coarse)').matches)canvas.addEventListener('touchend',quiet);
    };
    poll();
  }catch(e){console.warn(e);await tour('3Dの起動に失敗したため、景色を360度で表示しています。')}
})();
