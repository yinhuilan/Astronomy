<!doctype html><html lang="zh-CN"><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>@@TITLE@@</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#070c13;color:#ecf1f8;font:14px/1.55 -apple-system,BlinkMacSystemFont,'PingFang SC','Microsoft YaHei',sans-serif}main{height:100vh;height:100dvh;display:grid;grid-template-columns:1fr 318px;overflow:hidden}
#sky{overflow:hidden;position:relative;touch-action:none;cursor:grab;background:radial-gradient(ellipse at center,#152031,#070c13 78%);user-select:none}
#sky:active{cursor:grabbing}#frame{position:absolute;transform-origin:0 0}#frame img,#frame svg{position:absolute;width:100%;height:100%;display:block;pointer-events:none}#frame .item{pointer-events:visiblePainted;cursor:pointer}#frame .item:hover text{fill:#fff}#frame .item circle{pointer-events:all}#frame .item text{pointer-events:bounding-box}
#frame .extra{display:none}#frame.faint .extra{display:inline}#frame.hideA .a,#frame.hideG .g,#frame.hideC .c,#frame.hideS .s,#frame.hideN .n,#frame.plain svg{display:none}
aside{padding:34px 24px 25px;display:flex;flex-direction:column;gap:22px;background:#0e1621;border-left:1px solid #23303f;overflow:auto}h1{font-size:23px;font-weight:550;letter-spacing:1px;margin:5px 0 0}small{display:block;letter-spacing:2px;color:#b6c7d9;font-size:10px}p{margin:0}button,select{color:inherit;font:inherit;background:#162232;border:1px solid #2e4054;border-radius:8px;cursor:pointer;padding:8px 11px}button:hover,select:hover{border-color:#8b9eb3}select{width:100%;margin-top:9px;min-width:0}option,optgroup{background:#132131}button:focus-visible,select:focus-visible{outline:2px solid #ffe3ab}button.active{background:#efd6a6;color:#0a1420}
.controls{display:flex;gap:6px}.controls button{flex:auto}#scale{font-size:13px;font-variant-numeric:tabular-nums;width:76px}
#layers{display:grid;grid-template-columns:repeat(3,1fr);gap:7px;margin-top:10px}#layers button{color:var(--ink);font-size:13px;padding:8px 0;background:color-mix(in srgb,var(--ink) 8%,#0e1621);border-color:color-mix(in srgb,var(--ink) 34%,#0e1621)}#layers button[aria-pressed=false]{background:none;color:#8796a7;border:1px dashed #344658}
#desc{border-top:1px solid #2c3a4e;padding-top:18px}#desc h2{font-size:18px;font-weight:500;margin:0 0 5px}#note{color:#c3d1df;font-size:14px;line-height:1.8}footer{margin-top:auto;font-size:12px;color:#9eafc1;line-height:1.8}summary{cursor:pointer;color:#dce6f3}a{color:#b1d5fa}details{margin-top:10px}details p{margin-top:7px}pre{white-space:pre-wrap;font-size:10px}
@media(max-width:780px){main{grid-template-columns:100%;grid-template-rows:1fr auto}aside{gap:9px;padding:11px 14px 14px;max-height:42dvh;display:grid;grid-template-columns:1fr 1fr;align-items:center;border:0;border-top:1px solid #23303f}header,aside small{display:none}select{margin:0;padding:6px;font-size:13px}label{min-width:0}.controls{gap:4px}.controls button{font-size:12px;padding:7px 4px}#scale{width:auto}.box,#desc,footer{grid-column:1/-1}#layers{margin:0;grid-template-columns:repeat(6,1fr);gap:4px}#layers button{font-size:11px;padding:6px 0}#desc{padding-top:7px}#desc h2{font-size:14px;margin:0}#note{font-size:12px;line-height:1.6}footer>p{display:none}details{margin:0}}
</style>
<main><div id="sky"><div id="frame"><img draggable="false" alt="@@TITLE@@" src="data:image/jpeg;base64,@@PHOTO@@">@@SVG@@</div></div>
<aside><header><small>@@SUB@@</small><h1>@@TITLE@@</h1></header>
<label><small>定位天体</small><select id="list" aria-label="定位天体"><option value="">全景星图</option></select></label>
<div class="controls"><button id="minus" aria-label="缩小">−</button><button id="scale" title="恢复全景">全景</button><button id="plus" aria-label="放大">＋</button><button id="toggle" aria-pressed="false">看原图</button></div>
<div class="box"><small>标注图层</small><div id="layers"></div></div>
<section id="desc" aria-live="polite"><h2 id="head"></h2><p id="note"></p></section>
<footer><p>滚轮或双指缩放，拖动画面平移。点击名称可定位，双击空白处可放大或复位。按住空格临时隐藏标注。</p>
<details><summary>读图说明与星表来源</summary>
<p>圆圈只用于定位，不代表天体的范围。虚线圈标示暗弱目标的星表位置，不能据此确认照片记录了其细节。星座连线用于认星，不是星座边界。仅列出选定的天体和星区。</p>
<p>@@STATS@@</p>
<p>恒星与星座连线取自 <a href="https://github.com/ofrohn/d3-celestial" target="_blank" rel="noopener">D3-Celestial</a>。深空天体位置取自 Mattia Verga 等维护的 <a href="https://github.com/mattiaverga/OpenNGC" target="_blank" rel="noopener">OpenNGC</a>，已转换为照片坐标。该部分坐标数据按 <a href="https://creativecommons.org/licenses/by-sa/4.0/" target="_blank" rel="noopener">CC BY-SA 4.0</a> 共享。</p><pre>@@LICENSE@@</pre></details></footer>
</aside></main>
<script>
const $=s=>document.getElementById(s),items=@@TARGETS@@,sky=$('sky'),f=$('frame'),list=$('list'),cats={g:['星系','#ffdb94'],n:['星云','#ffada0'],a:['星座','#c7e3ff'],c:['星团','#91efe1'],s:['亮星','#faf3de'],x:['暗弱目标','#cfbcf8']};
let z=1,dx=0,dy=0,w=0,h=0,plain=false,hold=false;
const textPairs=items.map(v=>{
 let item=$(v.key),[name,code]=item.querySelectorAll('text'),x=+name.getAttribute('x'),y=+name.getAttribute('y')
 let pair=document.createElementNS('http://www.w3.org/2000/svg','g')
 pair.append(name,code);item.append(pair)
 return {pair,x,y}
})
let oldScale=0
function paint(){
 let W=sky.clientWidth,H=sky.clientHeight;
 w=Math.min(W,H*@@W@@/@@H@@);h=w*@@H@@/@@W@@;let xx=Math.max((w*z-W)/2,0),yy=Math.max((h*z-H)/2,0)
 dx=Math.max(-xx,Math.min(xx,dx));dy=Math.max(-yy,Math.min(yy,dy))
 let sf=Math.min(1,1.08*Math.max(1080,1080*@@W@@/@@H@@)/(w*z))
 if(oldScale!==sf){
   oldScale=sf
   for(let {pair,x,y} of textPairs)pair.setAttribute('transform','translate('+x+' '+y+') scale('+sf+') translate('+(-x)+' '+(-y)+')')
   f.querySelectorAll('g[stroke-width]').forEach(el=>el.style.strokeWidth=sf*el.getAttribute('stroke-width'))
   f.querySelectorAll('.item path+circle').forEach(el=>el.setAttribute('r',1.42*Math.min(@@W@@,@@H@@)/1080*sf))
 }
 f.style.width=w+'px';f.style.height=h+'px';f.style.transform='translate('+(W/2-w*z/2+dx)+'px,'+(H/2-h*z/2+dy)+'px) scale('+z+')';$('scale').textContent=z===1?'全景':z.toFixed(1)+'×'
}
function zoom(level,x=sky.clientWidth/2,y=sky.clientHeight/2){let nz=Math.min(24,Math.max(1,level)),r=nz/z;dx=r*dx+(1-r)*(x-sky.clientWidth/2);dy=r*dy+(1-r)*(y-sky.clientHeight/2);z=nz;paint()}
function showPlain(on){plain=on;f.classList.toggle('plain',on||hold);$('toggle').textContent=on?'看标注':'看原图';$('toggle').setAttribute('aria-pressed',on);$('toggle').classList.toggle('active',on)}
function enable(k,on){$('btn-'+k).setAttribute('aria-pressed',on);if(k==='x')f.classList.toggle('faint',on);else f.classList.toggle('hide'+k.toUpperCase(),!on)}
for(let [k,[name,color]] of Object.entries(cats)){
 if(!items.some(v=>k==='x'?v.extra:v.cat===k))continue; let b=document.createElement('button');b.id='btn-'+k;b.style.setProperty('--ink',color);b.textContent=name;$('layers').append(b);enable(k,k!=='x');b.onclick=()=>{showPlain(false);enable(k,b.getAttribute('aria-pressed')!=='true')};
 let g=document.createElement('optgroup');g.label=name;for(let v of items.filter(v=>k==='x'?v.extra:!v.extra&&v.cat===k)){let opt=document.createElement('option');opt.value=v.key;opt.textContent=v.title+'  '+v.code;g.append(opt)}list.append(g)
}
function locate(key){
 let v=items.find(t=>t.key===key);list.value=key;showPlain(false);
 if(!v){z=1;dx=dy=0;$('head').textContent='探索这片星空';$('head').style.color=cats.g[1];$('note').textContent='可分别开关各类标注。点击图中名称或从菜单选择天体。';paint();return}
 enable(v.cat,true);if(v.extra)enable('x',true);
 $('head').textContent=v.title+' · '+v.code;$('head').style.color=cats[v.cat][1];$('note').textContent=v.note+(v.extra?'':'')
 z=v.cat==='a'?1.8:v.extra||v.small?Math.max(5,3600/w):3.25;dx=(.5-v.x/@@W@@)*w*z;dy=(.5-v.y/@@H@@)*h*z;paint()}
list.onchange=()=>locate(list.value);$('scale').onclick=()=>locate('');$('toggle').onclick=()=>showPlain(!plain);$('minus').onclick=()=>zoom(z/1.55);$('plus').onclick=()=>zoom(z*1.55)
let pts=new Map(),moved=false,origin;
function metrics(){let [a,b]=[...pts.values()];if(!b)return [...a,0];return [(a[0]+b[0])/2,(a[1]+b[1])/2,Math.hypot(a[0]-b[0],a[1]-b[1])]}
sky.onpointerdown=e=>{if(!pts.size){moved=false;origin=[e.clientX,e.clientY,e.target.closest('.item')]}else moved=true;pts.set(e.pointerId,[e.clientX,e.clientY]);sky.setPointerCapture(e.pointerId)}
sky.onpointermove=e=>{if(!pts.has(e.pointerId))return;let [a,b,c]=metrics();pts.set(e.pointerId,[e.clientX,e.clientY]);let [x,y,l]=metrics();if(Math.hypot(e.clientX-origin[0],e.clientY-origin[1])>4)moved=true;if(c>0&&l>0)zoom(z*l/c,a,b);dx+=x-a;dy+=y-b;paint()}
sky.onpointerup=e=>{if(!pts.delete(e.pointerId))return;if(!pts.size&&!moved&&origin[2])locate(origin[2].id)}
sky.onpointercancel=e=>{moved=true;pts.delete(e.pointerId)}
sky.ondblclick=e=>{if(origin?.[2])return;if(z>1.01)locate('');else zoom(3,e.clientX,e.clientY)}
sky.onwheel=e=>{e.preventDefault();zoom(z*Math.exp(-e.deltaY*(e.ctrlKey?.012:.002)),e.clientX,e.clientY)}
window.onkeydown=e=>{if(e.code==='Space'&&e.target===document.body){e.preventDefault();hold=true;showPlain(plain)}if(e.key==='Escape')locate('')};
window.onkeyup=window.onblur=e=>{if(hold){hold=false;showPlain(plain)}};window.onresize=paint;paint();locate('')
</script></html>
