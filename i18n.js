// Đa ngôn ngữ: tiếng Việt là ngôn ngữ gốc trong mã. Các ngôn ngữ khác được dịch tự động
// trên giao diện dựa vào bảng LANG_DICT (file lang.js), khóa là câu tiếng Việt,
// trong đó {0}, {1}... là chỗ số/giờ, {s} là chỗ tên hoặc email.
(function(){
const LANGS={vi:'Tiếng Việt',en:'English',ja:'日本語',zh:'中文'};
const NUM=/\d{1,2}:\d{2}|\d+(?:[.,]\d+)*/g;
let lang='vi';
try{lang=localStorage.getItem('lang')||''}catch(e){}
if(!LANGS[lang]){const n=(navigator.language||'vi').slice(0,2).toLowerCase();lang=LANGS[n]?n:'vi'}
const cache={};
function dict(){return (window.LANG_DICT||{})[lang]||{}}
function rx(){
  if(cache[lang])return cache[lang];
  const d=dict(),list=[];
  for(const k of Object.keys(d)){if(k.indexOf('{s}')<0)continue;
    const parts=k.split(/(\{s\}|\{\d+\})/),names=[];
    const src=parts.map(p=>{if(p==='{s}'){names.push('s');return '(.+?)'}if(/^\{\d+\}$/.test(p)){names.push(p);return '(\\d{1,2}:\\d{2}|\\d+(?:[.,]\\d+)*)'}return p.replace(/[.*+?^${}()|[\]\\]/g,'\\$&')}).join('');
    list.push([new RegExp('^'+src+'$'),names,d[k],k.length]);
  }
  list.sort((a,b)=>b[3]-a[3]);
  return cache[lang]=list;
}
const missing=new Set();
function tr(text){
  if(lang==='vi'||text==null)return text;
  const t=String(text),core=t.trim();if(!core)return t;
  const lead=t.slice(0,t.indexOf(core)),trail=t.slice(t.indexOf(core)+core.length);
  const d=dict();
  if(d[core]!=null)return lead+d[core]+trail;
  const nums=[];const key=core.replace(NUM,m=>{nums.push(m);return '{'+(nums.length-1)+'}'});
  if(nums.length&&d[key]!=null)return lead+d[key].replace(/\{(\d+)\}/g,(m,i)=>nums[i]??m)+trail;
  for(const [re,names,out] of rx()){const m=core.match(re);if(!m)continue;
    let s='',numsR={};names.forEach((n,i)=>{if(n==='s')s=m[i+1];else numsR[n]=m[i+1]});
    return lead+out.replace(/\{s\}/g,s).replace(/\{\d+\}/g,x=>numsR[x]??x)+trail}
  if(/[À-ỹđĐ]/.test(core))missing.add(nums.length?key:core);
  return t;
}
const ATTRS=['placeholder','aria-label','title'];
const orig=new WeakMap();
let busy=false;
function doNode(n){
  if(n.nodeType===3){
    const p=n.parentNode;if(!p||p.nodeName==='SCRIPT'||p.nodeName==='STYLE'||(p.closest&&p.closest('[translate=no]')))return;
    let o=orig.get(n);
    if(o==null||(n.nodeValue!==o.out)){o={src:n.nodeValue};orig.set(n,o)}
    const v=tr(o.src);o.out=v;if(n.nodeValue!==v)n.nodeValue=v;
  }else if(n.nodeType===1){
    if(n.nodeName==='SCRIPT'||n.nodeName==='STYLE')return;
    for(const a of ATTRS)if(n.hasAttribute(a)){
      const k='data-o-'+a;if(!n.hasAttribute(k)||n.getAttribute(a)!==n.getAttribute('data-t-'+a))n.setAttribute(k,n.getAttribute(a));
      const v=tr(n.getAttribute(k));n.setAttribute('data-t-'+a,v);if(n.getAttribute(a)!==v)n.setAttribute(a,v);
    }
    for(const c of n.childNodes)doNode(c);
  }
}
function run(root){busy=true;try{doNode(root||document.body)}finally{busy=false}}
const mo=new MutationObserver(ms=>{if(busy)return;busy=true;try{for(const m of ms){
  if(m.type==='characterData')doNode(m.target);
  else if(m.type==='attributes')doNode(m.target);
  else m.addedNodes.forEach(doNode)}}finally{busy=false}});
function start(){
  document.documentElement.lang=lang;
  run();
  mo.observe(document.body,{subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:ATTRS});
  document.querySelectorAll('select.langsel').forEach(s=>{
    s.innerHTML=Object.entries(LANGS).map(([k,v])=>`<option value="${k}"${k===lang?' selected':''}>${v}</option>`).join('');
    s.onchange=()=>set(s.value);
  });
}
function set(l){
  if(!LANGS[l]||l===lang)return;
  try{localStorage.setItem('lang',l)}catch(e){}
  location.reload();
}
window.I18N={tr,start,set,get lang(){return lang},missing,LANGS,
  locale(){return {vi:'vi-VN',en:'en-US',ja:'ja-JP',zh:'zh-CN'}[lang]}};
})();
