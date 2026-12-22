import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: App()));

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final WebViewController c;

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('PdfShare', onMessageReceived: (m) async {
        final i = m.message.indexOf('|');
        await Printing.sharePdf(bytes: base64Decode(m.message.substring(i + 1)), filename: m.message.substring(0, i));
      })
      ..loadHtmlString(html, baseUrl: 'https://bakeryhisaab.app/');
    (c.platform as AndroidWebViewController).setOnShowFileSelector((p) async {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800);
      return f == null ? <String>[] : [Uri.file(f.path).toString()];
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: WebViewWidget(controller: c)));
}

const html = r'''
<!doctype html>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Bakery Hisaab</title>
<meta name="claude:search" content="A phone-friendly sales and profit tracker for up to ten products. Enter daily quantities sold and see total sales, profit and the amount payable to the wholesaler, by day and by month.">
<style>
@import url('https://fonts.googleapis.com/css2?family=Poppins:wght@500;600;700&display=swap');
:root{color-scheme:light;--bg:#eef5f2;--card:#ffffff;--fg:#10241e;--mut:#4d665d;--line:#cfe0d9;--acc:#0b6e55;box-sizing:border-box;padding:env(safe-area-inset-top,0) 0 env(safe-area-inset-bottom,0)}
@media(prefers-color-scheme:dark){:root:not([data-theme=light]){color-scheme:dark;--bg:#0c1714;--card:#152521;--fg:#eaf6f1;--mut:#a3bdb4;--line:#2b453d;--acc:#35c99b}}
:root[data-theme=dark]{color-scheme:dark;--bg:#0c1714;--card:#152521;--fg:#eaf6f1;--mut:#a3bdb4;--line:#2b453d;--acc:#35c99b}
body{margin:0;background:var(--bg);color:var(--fg);font:500 17px/1.5 Poppins,system-ui,sans-serif}
main{max-width:520px;margin:auto;padding:12px}
nav{display:flex;gap:6px;margin-bottom:10px}
button,input{font:inherit;color:var(--fg);background:var(--card);border:1px solid var(--line);border-radius:8px;padding:9px;min-width:0}
nav button{flex:1}
nav .on{background:var(--acc);color:var(--card)}
.c{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:14px;margin-bottom:10px;box-shadow:0 2px 8px #0000000f}
.r{display:flex;justify-content:space-between;align-items:center;gap:8px;margin:4px 0}
.m{color:var(--mut);font-size:13px}
.r input[type=number]{width:100px}
.g{display:grid;grid-template-columns:1fr 1fr;gap:6px;margin-top:6px}
.g input,.w{width:100%;box-sizing:border-box}
b.p{color:var(--acc)}
h1{font-size:23px;font-weight:700;color:var(--acc);margin:0 0 10px}
strong,b{font-weight:700}
button{font-weight:600;min-height:46px}
input{font-weight:600}
nav button{font-size:15px}
.m{font-size:14px!important}
table{font-size:14px!important}
.x{overflow-x:auto;margin-bottom:14px}
table{width:100%;border-collapse:collapse;background:var(--card);font-size:13px;white-space:nowrap}
th,td{border:1px solid var(--line);padding:7px;text-align:right}
th{background:var(--acc);color:var(--card)}
tr.t{font-weight:700}
h3{margin:8px 0 6px;font-size:15px}
.pr{display:flex;gap:10px;align-items:flex-start;flex-direction:row-reverse}
input:disabled{opacity:.6}
[dir=rtl] .pr{flex-direction:row}
dialog{background:var(--card);color:var(--fg);border:1px solid var(--line);border-radius:12px;padding:18px;max-width:300px}
dialog::backdrop{background:#0008}
img.av{width:52px;height:52px;border-radius:50%;object-fit:cover}
td{direction:ltr}
.st{display:flex;gap:4px;direction:ltr;flex:none}
.st input{width:70px!important;text-align:center}
.st button{width:46px;font-size:22px;background:var(--acc);color:var(--card);touch-action:manipulation}
[dir=rtl]{line-height:1.8}
</style>
<main>
<div class="r"><h1>🍞 Bakery Hisaab</h1><button id="lg"></button></div>
<div id="who" class="r" style="justify-content:flex-start"></div>
<nav><button data-t="day">Aaj ki sale</button><button data-t="month">Mahina</button><button data-t="set">Products</button></nav>
<div id="v"></div>
<dialog id="dlg"><form method="dialog"><p id="q"></p><div class="r"><button id="no" value="no"></button><button id="yes" value="yes" style="background:#c0392b;color:#fff"></button></div></form></dialog>
</main>
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js"></script>
<script>
const KEY='hisaab1';
let D={p:Array.from({length:10},()=>({n:'',b:'',s:''})),days:{}};
try{const x=JSON.parse(localStorage.getItem(KEY));if(x)D=x}catch(e){}
const now=new Date(Date.now()-new Date().getTimezoneOffset()*6e4).toISOString();
let tab='day',view='total',date=now.slice(0,10),month=now.slice(0,7),err='';
const v=document.getElementById('v');
const save=()=>{try{localStorage.setItem(KEY,JSON.stringify(D))}catch(e){err='Data save nahi ho raha.'}};
const esc=s=>String(s).replace(/[&<>"]/g,c=>'&#'+c.charCodeAt(0)+';');
const rs=n=>'Rs '+(Math.round(n*100)/100).toLocaleString('en-PK');
const name=i=>D.p[i].n||'Product '+(+i+1);
function totals(list){const t={q:0,sale:0,cost:0};for(const e of list){t.q+=e.q;t.sale+=e.q*e.s;t.cost+=e.q*e.b}return t}
const box=(title,t)=>`<div class="c"><strong>${title}</strong>
<div class="r"><span>Total units</span><b>${t.q}</b></div>
<div class="r"><span>Total sale</span><b>${rs(t.sale)}</b></div>
<div class="r"><span>Wholesaler ko dena</span><b>${rs(t.cost)}</b></div>
<div class="r"><span>Profit</span><b class="p">${rs(t.sale-t.cost)}</b></div></div>`;
const daySum=()=>box('Is din ka total',totals(Object.values(D.days[date]||{})));
function sheet(rows){
 const tr=(a,t,c)=>`<tr class="${c||''}"><td>${a}</td><td>${t.q}</td><td>${rs(t.sale)}</td><td>${rs(t.cost)}</td><td>${rs(t.sale-t.cost)}</td></tr>`;
 return `<div class="x"><table><tr><th>Date</th><th>Qty</th><th>Sale</th><th>Wholesaler</th><th>Profit</th></tr>${rows.map(r=>tr(r[0].slice(8)+'-'+r[0].slice(5,7),totals(r[1]))).join('')}${tr('Total',totals(rows.flatMap(r=>r[1])),'t')}</table></div>`;
}
function render(){
 document.querySelectorAll('nav button[data-t]').forEach(b=>b.className=b.dataset.t==tab?'on':'');
 let h=err?`<p>${err}</p>`:'';
 if(tab=='day'){
  h+=`<input class="w" type="date" id="date" value="${date}"><p class="m">Har product ki bechi hui quantity likhein.</p>`;
  let any=false;
  D.p.forEach((p,i)=>{const e=(D.days[date]||{})[i];if(!e&&(p.b===''||p.s===''))return;any=true;
   const b=e?e.b:+p.b,s=e?e.s:+p.s;
   h+=`<div class="c r"><div>${esc(e?e.n:name(i))}<div class="m">Li ${rs(b)} · Di ${rs(s)}</div></div><div class="st"><button data-step="-1" aria-label="Minus">−</button><input type="number" inputmode="numeric" min="0" data-q="${i}" value="${e?e.q:''}" placeholder="Qty"><button data-step="1" aria-label="Plus">+</button></div></div>`});
  h+=any?`<div id="sum">${daySum()}</div>`:'<div class="c">Pehle “Products” mein naam aur price set karein.</div>';
 }else if(tab=='month'){
  const all=[],by={};
  for(const d of Object.keys(D.days).sort()){const l=Object.values(D.days[d]);if(!d.startsWith(month)||!l.length)continue;all.push([d,l]);
   for(const e of l)(by[e.n]=by[e.n]||[]).push([d,[e]])}
  h+=`<select class="w" id="month" style="font:inherit;padding:9px;border-radius:8px;background:var(--card);color:var(--fg);border:1px solid var(--line)">${[...new Set([...Array.from({length:12},(_,i)=>now.slice(0,4)+'-'+String(i+1).padStart(2,'0')),...Object.keys(D.days).map(d=>d.slice(0,7))])].sort().map(m=>`<option value="${m}" ${m==month?'selected':''}>${new Date(+m.slice(0,4),m.slice(5)-1,15).toLocaleDateString(L?'ur-PK':'en-GB',{month:'long',year:'numeric'})}</option>`).join('')}</select><nav style="margin-top:8px"><button data-s="total" class="${view=='total'?'on':''}">Total sell sheet</button><button data-s="prod" class="${view=='prod'?'on':''}">Product sheets</button></nav>`;
  if(!all.length)h+='<div class="c">Is mahine ki koi entry nahi.</div>';
  else if(view=='total')h+='<button class="w" id="wa" style="margin-bottom:8px">PDF WhatsApp</button>'+sheet(all);
  else for(const n in by)h+=`<h3>${esc(n)}</h3>`+sheet(by[n]);
 }else{
  h+='<p class="m">Nayi price agli entries par lagti hai, purana hisaab nahi badalta.</p>';
  D.p.forEach((p,i)=>h+=!(p.on||p.n||p.b!==''||p.s!=='')?'':`<div class="c pr"><div style="display:flex;flex-direction:column;gap:6px"><button data-rm="${i}" aria-label="Remove" style="color:#c0392b">✕</button><button data-ed="${i}" style="font-size:13px">${W.Edit[L]}</button></div><div style="flex:1;min-width:0"><input class="w" data-i="${i}" data-k="n" ${lock(p,i)} value="${esc(p.n)}" placeholder="Product ${i+1} ka naam"><div class="g"><span class="m">${W['Khareed Rs'][L]}</span><span class="m">${W['Farokht Rs'][L]}</span>
<input type="number" inputmode="decimal" min="0" data-i="${i}" data-k="b" ${lock(p,i)} value="${p.b}" placeholder="Khareed Rs">
<input type="number" inputmode="decimal" min="0" data-i="${i}" data-k="s" ${lock(p,i)} value="${p.s}" placeholder="Farokht Rs"></div></div></div>`);
 }
 if(tab=='set')h+='<button class="w" id="add" style="margin-bottom:8px">+ Add product</button><button class="w" id="sv" style="background:var(--acc);color:var(--card);font-weight:700">Save</button>';
 if(tab=='pro'){const m=D.me||{};h=(err?`<p>${err}</p>`:'')+`<div class="c">${m.pic?`<img class="av" src="${esc(m.pic)}" alt="">`:''}<p>Profile photo</p><input class="w" type="file" accept="image/*" id="pic"><p></p><input class="w" data-me="n" value="${esc(m.n||'')}" placeholder="Seller ka naam"><p></p><input class="w" data-me="a" value="${esc(m.a||'')}" placeholder="Area"></div><button class="w" id="sv">Save</button>`}
 v.innerHTML=h;who();
}
document.querySelector('nav').onclick=e=>{if(e.target.dataset.t){tab=e.target.dataset.t;render()}};
v.addEventListener('click',e=>{if(e.target.dataset.s){view=e.target.dataset.s;render()}});
v.addEventListener('input',ev=>{const el=ev.target,d=el.dataset;
 if(d.k){D.p[d.i][d.k]=el.value;save()}
 else if(d.q!==undefined){const day=D.days[date]||(D.days[date]={}),i=d.q,p=D.p[i],q=Math.max(0,+el.value||0);
  if(!q)delete day[i];else day[i]={n:day[i]?day[i].n:name(i),b:day[i]?day[i].b:+p.b,s:day[i]?day[i].s:+p.s,q};
  save();document.getElementById('sum').innerHTML=daySum();who();apply()}
});
v.addEventListener('change',e=>{if(e.target.id=='date'&&e.target.value){date=e.target.value;render()}if(e.target.id=='month'&&e.target.value){month=e.target.value;render()}});
const W={'Remove':['Remove','ہٹائیں'],'Pakka? Dobara dabayein':['Sure? Tap again','پکا؟ دوبارہ دبائیں'],'Month sale':['Total sales this month','اس مہینے کی کل سیل'],'+ Add product':['+ Add product','+ پروڈکٹ شامل کریں'],'Edit':['Edit','تبدیل کریں'],'Set profile':['Set profile','پروفائل بنائیں'],'Seller':['Seller','سیلر'],'Profile':['Profile','پروفائل'],'Profile photo':['Profile photo','پروفائل تصویر'],'Seller ka naam':['Seller name','سیلر کا نام'],'Area':['Area','علاقہ'],'PDF WhatsApp':['Send PDF to WhatsApp','PDF واٹس ایپ پر بھیجیں'],'PDF save ho gayi':['PDF saved. Attach it in WhatsApp.','PDF محفوظ ہو گئی، واٹس ایپ میں اٹیچ کریں۔'],'PDF nahi bani':['PDF was not saved. Try again.','PDF محفوظ نہیں ہوئی، دوبارہ کوشش کریں۔'],'Save':['Save','محفوظ کریں'],'Saved ✓':['Saved ✓','محفوظ ہو گیا ✓'],'Bakery Hisaab':['Bakery Accounts','بیکری حساب'],'Aaj ki sale':['Daily sales','آج کی سیل'],'Mahina':['Month','مہینہ'],'Products':['Products','پروڈکٹس'],
'Har product ki bechi hui quantity likhein.':['Enter the quantity sold for each product.','ہر پروڈکٹ کی بیچی ہوئی تعداد لکھیں۔'],
'Is din ka total':['Total for this day','اس دن کا ٹوٹل'],'Total units':['Total units','کل تعداد'],'Total sale':['Total sales','کل سیل'],'Wholesaler ko dena':['Payable to wholesaler','ہول سیلر کو دینا'],'Profit':['Profit','منافع'],
'Pehle “Products” mein naam aur price set karein.':['First set names and prices under “Products”.','پہلے “پروڈکٹس” میں نام اور قیمت لکھیں۔'],
'Total sell sheet':['Total sales sheet','کل سیل شیٹ'],'Product sheets':['Product sheets','پروڈکٹ شیٹس'],'Is mahine ki koi entry nahi.':['No entries for this month.','اس مہینے کی کوئی انٹری نہیں۔'],
'Date':['Date','تاریخ'],'Qty':['Qty','تعداد'],'Sale':['Sales','سیل'],'Wholesaler':['Wholesaler','ہول سیلر'],'Total':['Total','ٹوٹل'],
'Nayi price agli entries par lagti hai, purana hisaab nahi badalta.':['A new price applies from today. Older days stay the same.','نئی قیمت آج سے لگے گی، پچھلے دنوں کا حساب نہیں بدلے گا۔'],
'Khareed Rs':['Buy price Rs','خرید قیمت'],'Farokht Rs':['Sell price Rs','فروخت قیمت'],'Data save nahi ho raha.':['Data is not being saved.','ڈیٹا محفوظ نہیں ہو رہا۔']};
let L=0;try{L=+localStorage.getItem('hisaabLang')||0}catch(e){}
const word=s=>{const k=s.trim();let m;
 if(W[k])return W[k][L];
 if(k.startsWith('🍞'))return '🍞 '+W['Bakery Hisaab'][L];
 if(m=k.match(/^Li (.+) · Di (.+)$/))return L?`خرید ${m[1]} · فروخت ${m[2]}`:`Buy ${m[1]} · Sell ${m[2]}`;
 if(m=k.match(/^Product (\d+) ka naam$/))return L?`پروڈکٹ ${m[1]} کا نام`:`Product ${m[1]} name`;
 return s};
function apply(){
 const main=document.querySelector('main');main.dir=L?'rtl':'ltr';
 const w=document.createTreeWalker(main,NodeFilter.SHOW_TEXT);let n;
 while(n=w.nextNode()){if(n.parentNode.id=='lg')continue;n._o=n._o||n.nodeValue;n.nodeValue=word(n._o)}
 main.querySelectorAll('[placeholder]').forEach(el=>{el.dataset.o=el.dataset.o||el.placeholder;el.placeholder=word(el.dataset.o)});
 document.getElementById('lg').textContent=L?'English':'اردو';
}
v.addEventListener('click',e=>{const b=e.target;if(b.id!='sv')return;err='';const day=D.days[now.slice(0,10)]||{};for(const i in day){const p=D.p[i];if(!p.n&&p.b===''&&p.s==='')delete day[i];else Object.assign(day[i],{n:name(i),b:p.b===''?day[i].b:+p.b,s:p.s===''?day[i].s:+p.s})}save();if(err){b.textContent='Data save nahi ho raha.';return}tab='day';render();scrollTo(0,0)});
let DL=null;window.claude?.use?.('downloads').then(x=>DL=x);
function pdf(){
 const c=document.createElement('canvas');c.width=1240;c.height=1754;const g=c.getContext('2d');
 g.fillStyle='#fff';g.fillRect(0,0,1240,1754);g.fillStyle='#3d2412';g.textAlign='center';g.textBaseline='middle';
 const text=(s,x,y,f)=>{g.font=f||'26px sans-serif';g.direction=/[\u0600-\u06ff]/.test(s)?'rtl':'ltr';g.fillText(s,x,y)};
 text(W['Bakery Hisaab'][L],620,70,'bold 44px sans-serif');text(month,620,115);const who2=[D.me?.n,D.me?.a].filter(Boolean).join(' · ');if(who2)text(W.Seller[L]+': '+who2,620,150);
 const row=(cells,y,bold)=>cells.forEach((s,i)=>{const x=45+(L?4-i:i)*230;g.strokeStyle='#a9561a';g.strokeRect(x,y,230,42);text(String(s),x+115,y+22,bold?'bold 26px sans-serif':'')});
 const line=(a,t)=>[a,t.q,rs(t.sale),rs(t.cost),rs(t.sale-t.cost)];
 row(['Date','Qty','Sale','Wholesaler','Profit'].map(k=>W[k][L]),170,true);
 let y=212,all=[];
 for(const d of Object.keys(D.days).sort()){const l=Object.values(D.days[d]);if(!d.startsWith(month)||!l.length)continue;all=all.concat(l);row(line(d.slice(8)+'-'+d.slice(5,7),totals(l)),y);y+=42}
 row(line(W.Total[L],totals(all)),y,true);
 const doc=new jspdf.jsPDF({unit:'mm',format:'a4'});doc.addImage(c.toDataURL('image/jpeg',.92),'JPEG',0,0,210,297);return doc.output('blob');
}
v.addEventListener('click',async e=>{const b=e.target;if(b.id!='wa')return;
 try{const blob=pdf(),filename='hisaab-'+month+'.pdf',file=new File([blob],filename,{type:'application/pdf'});
  if(window.PdfShare){const r=new FileReader();r.onload=()=>PdfShare.postMessage(filename+'|'+r.result.split(',')[1]);r.readAsDataURL(blob);return}
  if(navigator.canShare?.({files:[file]})){try{await navigator.share({files:[file]});return}catch(x){if(x.name=='AbortError')return}}
  await DL.save({filename,data:blob});b.textContent='PDF save ho gayi'}
 catch(x){b.textContent='PDF nahi bani'}});
function who(){const m=D.me||{},has=m.pic||m.n||m.a,el=document.getElementById('who');el.className='c r';el.innerHTML=(m.pic?`<img class="av" src="${esc(m.pic)}" alt="">`:'')+`<div style="flex:1"><div class="m">${W.Seller[L]}</div><b>${esc(m.n||'')}</b><div class="m">${esc(m.a||'')}</div>`+(tab=='pro'?'':`<button id="ed" style="padding:3px 10px;font-size:13px">${W[has?'Edit':'Set profile'][L]}</button>`)+`</div><div style="text-align:center"><div class="m">${W['Month sale'][L]}</div><b class="p" style="font-size:20px">${rs(totals(Object.keys(D.days).filter(d=>d.startsWith(now.slice(0,7))).flatMap(d=>Object.values(D.days[d]))).sale)}</b></div>`}
document.getElementById('who').onclick=e=>{if(e.target.id=='ed'){tab='pro';render()}};
const setMe=(k,x)=>{(D.me=D.me||{})[k]=x;save()};
v.addEventListener('input',e=>{const k=e.target.dataset.me;if(k){setMe(k,e.target.value);who()}});
v.addEventListener('change',e=>{const f=e.target.id=='pic'&&e.target.files[0];if(!f)return;const im=new Image();
 im.onload=()=>{const c=document.createElement('canvas');c.width=c.height=200;const s=Math.min(im.width,im.height);c.getContext('2d').drawImage(im,(im.width-s)/2,(im.height-s)/2,s,s,0,0,200,200);URL.revokeObjectURL(im.src);setMe('pic',c.toDataURL('image/jpeg',.8));render()};
 im.src=URL.createObjectURL(f)});
v.addEventListener('click',e=>{if(e.target.id!='add')return;let i=D.p.findIndex(p=>!p.x&&!p.on&&!p.n&&p.b===''&&p.s==='');if(i<0)i=D.p.length;D.p[i]={n:'',b:'',s:'',on:1};save();render()});
v.addEventListener('keydown',e=>{if(e.target.id=='date'&&e.key!='Tab')e.preventDefault()});
v.addEventListener('click',e=>{const i=e.target.dataset.rm;if(i===undefined)return;const g=id=>document.getElementById(id),dlg=g('dlg');
 g('q').textContent=name(i)+(L?' کو ہٹائیں؟':': remove this product?');g('yes').textContent=L?'ہاں':'Yes';g('no').textContent=L?'نہیں':'No';
 dlg.returnValue='';dlg.onclose=()=>{if(dlg.returnValue!='yes')return;D.p[i]={n:'',b:'',s:'',x:1};const day=D.days[now.slice(0,10)];if(day)delete day[i];save();render()};dlg.showModal()});
let ED={};
const lock=(p,i)=>ED[i]||(!p.n&&p.b===''&&p.s==='')?'':'disabled';
v.addEventListener('click',e=>{const i=e.target.dataset.ed;if(i===undefined)return;ED[i]=1;render();v.querySelector(`[data-i="${i}"][data-k="n"]`).focus()});
document.querySelector('nav').addEventListener('click',()=>{ED={};render()});
v.addEventListener('click',e=>{if(e.target.id=='sv')ED={}},true);
v.addEventListener('click',e=>{const d=+e.target.dataset.step;if(!d)return;const x=e.target.parentNode.querySelector('input');x.value=Math.max(0,(+x.value||0)+d);x.dispatchEvent(new Event('input',{bubbles:true}))});
new MutationObserver(apply).observe(v,{childList:true,subtree:true});
document.getElementById('lg').onclick=()=>{L=1-L;try{localStorage.setItem('hisaabLang',L)}catch(e){}render()};
render();
apply();
</script>

''';
