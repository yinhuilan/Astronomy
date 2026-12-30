/* Render a vetted selection only. No network, no changes to the source photograph. */
const fs=require('node:fs'), path=require('node:path'),crypto=require('node:crypto');
const [image,solution,layout,prefix]=process.argv.slice(2);
if(!prefix)throw Error('node render.cjs photo.jpg solve.json labels.json output-prefix');
const asset=name=>fs.readFileSync(path.join(__dirname,'../assets',name),'utf8');
const photo=fs.readFileSync(image), field=JSON.parse(fs.readFileSync(solution)), plan=JSON.parse(fs.readFileSync(layout));
if(photo[0]!==255||photo[1]!==216||crypto.createHash('sha256').update(photo).digest('hex')!==field.digest)
  throw Error('Use the same JPEG as for calibration.');
const [W,H]=field.size, u=Math.min(W,H)/1080, palette={g:'#ffdb94',n:'#ffada0',c:'#91efe1',s:'#faf3de',a:'#c7e3ff'};
const esc=value=>String(value??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
function point(p){
 if(!Array.isArray(p)||p.length!==2||!p.every(Number.isFinite)||p[0]<0||p[1]<0||p[0]>W||p[1]>H)throw Error('Check coordinates '+p)
 return p
}
function txt(x,y,text,size,col,anchor='middle',weight=500){
 return '<text x="'+x+'" y="'+y+'" font-size="'+size*u+'" text-anchor="'+anchor+'" font-weight="'+weight+'" letter-spacing="'+(.05*size*u)+'" fill="'+col+'">'+esc(text)+'</text>'
}
const sky='0,0 '+W+',0 '+field.horizon.slice().reverse().join(' ');
let linework='',labels='',items=[];
for(let entry of plan.items){
 const {id,title,code,note='',extra=false}=entry, group=field.groups[id], keys=id.split('+'), objects=keys.map(k=>field.objects[k])
 if(!group&&objects.some(obj=>!obj))throw Error('Outside solved catalogue or sky mask: '+id)
 const cat=group?'a':(entry.cat||objects[0].cat),col=palette[cat],key='t'+items.length
 if(!col||(!group&&(!title||!code||cat==='a')))throw Error('Invalid label '+id)
 const [tx,ty]=point(entry.at)
 const [x,y]=group?[tx,ty]:[0,1].map(axis=>objects.reduce((s,o)=>s+o.xy[axis],0)/objects.length)
 let body='',r=entry.r??9*u
 if(group){
   if(extra)throw Error('Set extra for individual objects only')
   if(entry.lines!==false){
     for(let pair of group.lines)linework+='<polyline points="'+pair.join(' ')+'"/>'
     for(let [a,b] of group.nodes)linework+='<circle cx="'+a+'" cy="'+b+'" r="'+3.5*u+'"/>'
   }
   body=txt(tx,ty,title||group.title,22,col)+txt(tx,ty+17*u,(code||group.code).toUpperCase(),10,'#c5dfff')
 }else{
   const sign=tx<x?-1:1,end=tx-sign*7*u,el=end-sign*14*u,ey=ty+2*u
   const d=Math.hypot(el-x,ey-y),anchor=sign<0?'end':'start'
   if(!Number.isFinite(r)||r<=0||d<=r)throw Error('Move label away from circle '+id)
   const a=x+(el-x)*r/d,b=y+(ey-y)*r/d
   body='<g fill="none" stroke="'+col+'" stroke-width="'+u+'"><circle cx="'+x+'" cy="'+y+'" r="'+r+'" '+(extra?'stroke-dasharray="'+2.6*u+' '+2.2*u+'"':'')+'/><path d="M'+a+' '+b+' L'+el+' '+ey+' H'+end+'"/><circle cx="'+end+'" cy="'+ey+'" r="'+1.42*u+'" fill="'+col+'" stroke="none"/></g>'
   body+=txt(tx,ty,title,extra?14:16,col,anchor,600)+txt(tx,ty+16*u,code,11.7,'#f4f4f0',anchor)
 }
 const row={key,cat,x,y,extra,small:r<6*u,title:title||group.title,code:code||group.code,note:note+(extra?' 虚线仅标示星表位置。':'')}
 items.push(row)
 labels+='<g class="item '+cat+(extra?' extra':'')+'" id="'+key+'" role="button" aria-label="'+esc(row.title)+'">'+body+'</g>'
}
if(!items.some(v=>!v.extra))throw Error('No verified labels.')
const root='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '+W+' '+H+'"><style>svg{font-family:"Helvetica Neue","PingFang SC","Microsoft YaHei",sans-serif}text{paint-order:stroke;stroke:#0c1121;stroke-opacity:.50;stroke-width:'+2.3*u+'px;stroke-linejoin:round;text-shadow:0 1px 4px #090f1e,0 0 8px #0d1320}.extra{display:none}</style>'+
 '<defs><clipPath id="skymask"><polygon points="'+sky+'"/></clipPath></defs><g class="a" clip-path="url(#skymask)" stroke="#c3e2ff" stroke-width="'+(.92*u)+'" opacity=".58" fill="none">'+linework+'</g>'+labels;
const title=plan.title||'星空图鉴',sub=plan.subtitle||'NIGHT SKY',st=field.stats;
const stats='校准匹配 '+st.matched+' 颗恒星。留出的 '+st.possible+' 颗核验星中有 '+st.check+' 颗匹配，位置偏差中位数为底图的 '+st.median+' 像素。该数值仅描述匹配的核验星。'
const photo64=photo.toString('base64');
const vars={TITLE:esc(title),SUB:esc(sub),STATS:esc(stats),PHOTO:photo64,SVG:root+'</svg>',LICENSE:esc(asset('D3-LICENSE.txt')),W,H,TARGETS:JSON.stringify(items).replaceAll('<','\\u003c')}
const html=asset('viewer.tpl').replace(/@@([A-Z]+)@@/g,(_,k)=>{if(!(k in vars))throw Error(k);return vars[k]})
const suffixes=plan.outputs||['html','jpg'];
if(!suffixes.length||suffixes.some(k=>!['html','jpg'].includes(k)))throw Error('Expected outputs html and/or jpg')
for(let ext of suffixes)if(fs.existsSync(prefix+'.'+ext))throw Error('Select a new output prefix.')
async function render(){
 let footer=''
 if(plan.legend!==false){
    const x=W-48*u
    footer=txt(x,H-130*u,title,26,'#fff8ea','end')+txt(x,H-104*u,sub,12,'#e4dcc9','end')
    const all=[['g','星系'],['n','星云'],['c','星团'],['s','亮星'],['a','星座']].filter(([k])=>items.some(t=>t.cat===k&&!t.extra))
    all.forEach(([k,t],i)=>{footer+=txt(x-(all.length-i-1)*78*u,H-60*u,'● '+t,15,palette[k],'end')})
    footer+=txt(x,H-29*u,'圆圈仅用于定位，连线为认星示意。',12,'#eeedf1','end')
 }
 const {chromium}=require('playwright')
 const chrome=process.env.CHROME_PATH||'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
 const br=await chromium.launch({executablePath:fs.existsSync(chrome)?chrome:undefined,headless:true,args:['--disable-gpu']})
 try{
   const p=await br.newPage()
   await p.route(/^https?:/,route=>route.abort())
   await p.setContent('<!doctype html><meta charset="utf-8"><img src="data:image/jpeg;base64,'+photo64+'">'+root+footer+'</svg>')
   const max=plan.longEdge??5760
   if(!Number.isInteger(max)||max<1||max>12000)throw Error('Invalid longEdge')
   const result=await p.evaluate(async max=>{
     await document.fonts.ready
     const img=document.images[0];await img.decode()
     const c=document.createElement('canvas'),ratio=Math.min(1,max/Math.max(img.naturalWidth,img.naturalHeight))
     c.width=Math.round(img.naturalWidth*ratio);c.height=Math.round(img.naturalHeight*ratio)
     const ctx=c.getContext('2d',{alpha:false})
     ctx.imageSmoothingQuality='high';ctx.drawImage(img,0,0,c.width,c.height)
     const svg=document.querySelector('svg');svg.setAttribute('width',c.width);svg.setAttribute('height',c.height)
     const overlay=new Image();overlay.src=URL.createObjectURL(new Blob([new XMLSerializer().serializeToString(svg)],{type:'image/svg+xml'}))
     await overlay.decode();ctx.drawImage(overlay,0,0)
     return c.toDataURL('image/jpeg',.98).split(',')[1]
   },max)
   fs.writeFileSync(prefix+'.jpg',Buffer.from(result,'base64'),{flag:'wx'})
 }finally{await br.close()}
}
async function main(){
 if(suffixes.includes('jpg'))await render()
 if(suffixes.includes('html'))fs.writeFileSync(prefix+'.html',html,{flag:'wx'})
 console.log('Exported',prefix,suffixes,items.length,'labels')
}
main().catch(e=>{console.error(e);process.exitCode=1})
