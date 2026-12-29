"use strict";
const D=window.TELECOM_DATA;
const $=id=>document.getElementById(id);
const C={navy:"#24548a",teal:"#0d8a76",coral:"#d84d5e",amber:"#d48b22",slate:"#77899c"};
const state={year:"all",city:"all",contract:"all",plan:"all",tab:"churn"};
const fmt=n=>Math.round(n).toLocaleString("en-US");
const money=n=>n.toLocaleString("en-US",{maximumFractionDigits:0})+" MAD";
const compact=n=>n>=1e6?(n/1e6).toFixed(2)+"M":n>=1e3?(n/1e3).toFixed(1)+"K":fmt(n);
const rate=(a,b)=>b?a/b:0;
const pct=(a,b)=> (rate(a,b)*100).toFixed(2)+"%";
const esc=s=>String(s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
function addOptions(id,items,all){
  const s=$(id);s.innerHTML='<option value="all">'+all+'</option>'+items.map(x=>'<option value="'+esc(x)+'">'+esc(x)+'</option>').join("");
  s.addEventListener("change",()=>{state[id]=s.value;render()});
}
addOptions("year",["2024","2025"],"All years");
addOptions("city",D.cities,"All cities");
addOptions("contract",D.contracts,"All contracts");
addOptions("plan",D.plans,"All plans");
function bounds(){return state.year==="2024"?[0,11]:state.year==="2025"?[12,23]:[0,23]}
function selected(){
  const [lo,hi]=bounds();
  return D.rows.filter(r=>r[0]>=lo&&r[0]<=hi&&(state.city==="all"||D.cities[r[1]]===state.city)&&(state.contract==="all"||D.contracts[r[2]]===state.contract)&&(state.plan==="all"||D.plans[r[3]]===state.plan));
}
function aggregate(rows,lo,hi){
  const out={opening:0,new:0,churn:0,openingChurn:0,active:0,activeMRR:0,churnedMRR:0,billed:0,collected:0,paid:0,late:0,unpaid:0,cash:0,reasons:Array(D.reasons.length).fill(0)};
  for(const r of rows){
    if(r[0]<lo||r[0]>hi)continue;
    if(r[0]===lo)out.opening+=r[4];
    out.new+=r[5];out.churn+=r[6];out.openingChurn+=r[7];
    if(r[0]===hi){out.active+=r[8];out.activeMRR+=r[9];}
    out.churnedMRR+=r[10];out.billed+=r[11];out.collected+=r[12];out.paid+=r[13];out.late+=r[14];out.unpaid+=r[15];out.cash+=r[16];
    for(let i=0;i<D.reasons.length;i++)out.reasons[i]+=r[17+i];
  }
  out.exposed=out.opening+out.new;out.outstanding=out.billed-out.collected;out.invoices=out.paid+out.late+out.unpaid;return out;
}
function groups(rows,idx,names,lo,hi){
  return names.map((name,i)=>({name,...aggregate(rows.filter(r=>r[idx]===i),lo,hi)})).filter(x=>x.exposed||x.invoices||x.churn);
}
function kpi(label,value,note,color,unit=""){
  return '<article class="kpi" style="--accent:'+color+'"><div class="kpi-label">'+esc(label)+'</div><div class="kpi-value">'+esc(value)+(unit?'<small>'+esc(unit)+'</small>':'')+'</div><div class="kpi-note">'+esc(note)+'</div></article>';
}
function panel(title,sub,content){
  return '<article class="panel"><header class="panel-head"><h2>'+esc(title)+'</h2><p>'+esc(sub)+'</p></header><div class="chart-content">'+content+'</div></article>';
}
function barList(items,color,format,limit=null,details=null){
  if(!items.length)return '<p class="empty">No matching records for this selection.</p>';
  const max=limit??Math.max(1,...items.map(x=>x.value));
  return '<div class="bar-list">'+items.map(x=>'<div class="bar-row"><div class="bar-label">'+esc(x.name)+(details&&x.detail?'<small>'+esc(x.detail)+'</small>':'')+'</div><div class="bar-track" role="img" aria-label="'+esc(x.name+': '+format(x.value))+'"><div class="bar-fill" style="width:'+Math.max(0,Math.min(100,x.value/max*100))+'%;background:'+color+'"></div></div><div class="bar-value">'+esc(format(x.value))+'</div></div>').join("")+'</div>';
}
function columns(items,color,format,limit){
  if(!items.length)return '<p class="empty">No matching records for this selection.</p>';
  const max=limit||Math.max(1,...items.map(x=>x.value))*1.12;
  return '<div class="columns">'+items.map(x=>'<div class="column"><div class="column-track"><div class="column-bar" style="height:'+Math.max(0,Math.min(100,x.value/max*100))+'%;background:'+color+'" role="img" aria-label="'+esc(x.name+': '+format(x.value))+'"><div class="column-value">'+esc(format(x.value))+'</div></div></div><div class="column-label">'+esc(x.name)+(x.detail?'<small>'+esc(x.detail)+'</small>':'')+'</div></div>').join("")+'</div>';
}
function legend(items){return '<div class="legend">'+items.map(x=>'<span class="legend-item"><i class="dot" style="background:'+x.color+'"></i>'+esc(x.name)+'</span>').join("")+'</div>'}
function ceilMax(max){
  if(max<=0)return 1;
  const power=Math.pow(10,Math.floor(Math.log10(max))),n=max/power;
  return ([1,2,2.5,5,10].find(x=>x>=n)||10)*power;
}
function lineGraph(months,series,unit){
  if(!months.length)return '<p class="empty">No matching periods.</p>';
  const mobile=window.innerWidth<=760;
  const w=mobile?370:610,h=205,left=mobile?48:52,right=12,top=12,bottom=32,iw=w-left-right,ih=h-top-bottom;
  const max=ceilMax(Math.max(0,...series.flatMap(s=>s.values)));
  const xp=i=>left+(months.length>1?i/(months.length-1)*iw:iw/2);
  const yp=v=>top+ih-(v/max)*ih;
  const f=v=>unit==="percent"?(v<1?v.toFixed(2):v.toFixed(1)).replace(/0$/,"").replace(/\.$/,"")+"%":compact(v);
  let bits=[];
  for(let i=0;i<=4;i++){const v=max*i/4,y=yp(v);bits.push('<line x1="'+left+'" y1="'+y+'" x2="'+(w-right)+'" y2="'+y+'" class="chart-grid-line"/><text x="'+(left-8)+'" y="'+(y+4)+'" text-anchor="end" class="chart-axis-text">'+esc(f(v))+'</text>')}
  const step=Math.max(1,Math.ceil(months.length/(mobile?5:7)));
  for(let i=0;i<months.length;i+=step){const x=xp(i);bits.push('<text x="'+x+'" y="'+(h-7)+'" text-anchor="'+(i===0?"start":"middle")+'" class="chart-axis-text">'+esc(months[i])+'</text>')}
  const last=months.length-1;
  if(last%step!==0 && last-last%step < last-1){bits.push('<text x="'+xp(last)+'" y="'+(h-7)+'" text-anchor="end" class="chart-axis-text">'+esc(months[last])+'</text>')}
  for(const s of series){
    bits.push('<polyline class="chart-line" stroke="'+s.color+'" points="'+s.values.map((v,i)=>xp(i)+","+yp(v)).join(" ")+'"/>');
    s.values.forEach((v,i)=>{bits.push('<circle class="chart-point" cx="'+xp(i)+'" cy="'+yp(v)+'" r="3" fill="'+s.color+'"><title>'+esc(months[i]+" · "+s.name+": "+(unit==="percent"?v.toFixed(2)+"%":money(v)))+'</title></circle>')});
  }
  return '<svg role="img" aria-label="'+esc(series.map(s=>s.name).join(" and ")+" by month, chronological")+ '" class="chart-svg" viewBox="0 0 '+w+' '+h+'">'+bits.join("")+'</svg>'+legend(series);
}
function pairedBars(items){
  if(!items.length)return '<p class="empty">No matching records for this selection.</p>';
  const max=Math.max(1,...items.map(x=>Math.max(x.billed,x.collected)));
  return '<div class="double-bars">'+items.map(x=>'<div class="double-line"><div class="double-label">'+esc(x.name)+'</div><div class="double-tracks">'+[{v:x.billed,c:C.navy,n:"Billed"},{v:x.collected,c:C.teal,n:"Collected"}].map(y=>'<div class="double-track"><div class="bar-track" role="img" aria-label="'+esc(x.name+" "+y.n+": "+money(y.v))+'"><div class="bar-fill" style="width:'+y.v/max*100+'%;background:'+y.c+'"></div></div><span>'+compact(y.v)+'</span></div>').join("")+'</div></div>').join("")+'</div>'+legend([{name:"Billed (MAD)",color:C.navy},{name:"Collected (MAD)",color:C.teal}]);
}
function donut(a){
  const total=a.invoices;
  if(!total)return '<p class="empty">No invoices for this selection.</p>';
  const p1=a.paid/total*100,p2=(a.paid+a.late)/total*100;
  const items=[{n:"Paid",v:a.paid,c:C.teal},{n:"Late",v:a.late,c:C.amber},{n:"Unpaid",v:a.unpaid,c:C.coral}];
  return '<div class="donut-wrap"><div class="donut" role="img" aria-label="'+esc(items.map(x=>x.n+" "+fmt(x.v)).join(", "))+'" style="background:conic-gradient('+C.teal+' 0% '+p1+'%, '+C.amber+' '+p1+'% '+p2+'%, '+C.coral+' '+p2+'% 100%)"><div class="donut-hole"><strong>'+fmt(total)+'</strong><span>Invoices</span></div></div><div class="donut-legend">'+items.map(x=>'<div class="donut-item"><i class="dot" style="background:'+x.c+'"></i><span>'+x.n+'</span><span><strong>'+fmt(x.v)+'</strong><small>'+pct(x.v,total)+'</small></span></div>').join("")+'</div></div>';
}
function render(){
  const rows=selected(),[lo,hi]=bounds(),a=aggregate(rows,lo,hi);
  const contracts=groups(rows,2,D.contracts,lo,hi),plans=groups(rows,3,D.plans,lo,hi);
  const months=D.months.slice(lo,hi+1),monthly=months.map((_,i)=>aggregate(rows,lo+i,lo+i));
  const scope=[state.year==="all"?"2024–2025":state.year,state.city==="all"?"All cities":state.city,state.contract==="all"?"All contracts":state.contract,state.plan==="all"?"All plans":state.plan];
  $("context").textContent=scope.join(" · ");
  if(state.tab==="churn"){
    $("page-title").textContent="Customer churn overview";
    $("page-description").textContent="Explore customer movement, retention patterns and recorded reasons for cancellation.";
    $("kpis").innerHTML=kpi("Customers exposed",fmt(a.exposed),"Opening active + new subscriptions",C.navy)+kpi("Active customers",fmt(a.active),"At the end of the selected period",C.teal)+kpi("Churned customers",fmt(a.churn),"Cancellation events in period",C.coral)+kpi("Observed churn share",pct(a.churn,a.exposed),"Churned ÷ exposed customers",C.coral);
    const cc=contracts.slice().sort((x,y)=>rate(y.churn,y.exposed)-rate(x.churn,x.exposed)),rr=D.reasons.map((name,i)=>({name,value:a.reasons[i]})).sort((x,y)=>y.value-x.value),pp=plans.slice().sort((x,y)=>rate(y.churn,y.exposed)-rate(x.churn,x.exposed));
    const highest=cc[0],reason=rr[0];
    $("insight").innerHTML='<div><strong>Contract performance:</strong> '+(highest?esc(highest.name)+' has the '+(cc.length>1?"highest observed share":"observed share")+' at <strong>'+pct(highest.churn,highest.exposed)+'</strong> ('+fmt(highest.churn)+' of '+fmt(highest.exposed)+').':'No exposed customers match these filters.')+'</div><div><strong>Most recorded reason:</strong> '+(reason&&reason.value?esc(reason.name)+' · <strong>'+fmt(reason.value)+'</strong> cancellations.':'No cancellation reasons in this selection.')+'</div>';
    const contractItems=cc.map(x=>({name:x.name,value:rate(x.churn,x.exposed)*100,detail:fmt(x.churn)+" / "+fmt(x.exposed)}));
    const planItems=pp.map(x=>({name:x.name,value:rate(x.churn,x.exposed)*100,detail:fmt(x.exposed)+" exposed"}));
    const valfmt=v=>v.toFixed(2)+"%";
    const cmax=Math.max(10,Math.ceil(Math.max(0,...contractItems.map(x=>x.value))/10)*10);
    $("charts").innerHTML=panel("Monthly churn rate","Cancellations from the opening active population, in chronological order.",lineGraph(months,[{name:"Monthly churn rate",color:C.navy,values:monthly.map(x=>rate(x.openingChurn,x.opening)*100)}],"percent"))+panel("Churn by contract type","Observed share of exposed customers in each contract.",barList(contractItems,C.coral,valfmt,cmax,true)+'<div class="axis-note"><span>0%</span><span>'+cmax+'%</span></div>')+panel("Churn reasons","Recorded reasons; Unknown retains missing values.",barList(rr.filter(x=>x.value),C.navy,fmt))+panel("Churn by internet plan","Observed share by plan; sample size shown below each column.",columns(planItems,C.coral,valfmt,Math.max(10,Math.max(0,...planItems.map(x=>x.value))*1.22)));
    $("extra").innerHTML="";
  }else{
    $("page-title").textContent="Revenue & collections";
    $("page-description").textContent="Compare billed amounts, collections and remaining invoice balances.";
    $("kpis").innerHTML=kpi("Total billed",compact(a.billed),"Invoiced in the selected period",C.navy,"MAD")+kpi("Total collected",compact(a.collected),"Collected on selected invoices",C.teal,"MAD")+kpi("Outstanding amount",compact(a.outstanding),"Billed minus collected",C.amber,"MAD")+kpi("Collection rate",pct(a.collected,a.billed),"Collected ÷ billed",C.teal);
    const biggest=plans.slice().sort((x,y)=>y.outstanding-x.outstanding)[0];
    $("insight").innerHTML='<div><strong>Invoice collection:</strong> '+fmt(a.paid+a.late)+' of '+fmt(a.invoices)+' invoices are paid, including late payments.</div><div><strong>Outstanding by plan:</strong> '+(biggest?esc(biggest.name)+' · <strong>'+money(biggest.outstanding)+'</strong> '+(plans.length>1?"largest outstanding balance.":"outstanding balance."):"No matching invoices.")+'</div>';
    $("charts").innerHTML=panel("Monthly billing & collection trend","Billed and collected amounts assigned to invoice month, MAD.",lineGraph(months,[{name:"Billed",color:C.navy,values:monthly.map(x=>x.billed)},{name:"Collected",color:C.teal,values:monthly.map(x=>x.collected)}],"money"))+panel("Billed vs collected by contract","Both measures use the same invoice cohort.",pairedBars(contracts.slice().sort((x,y)=>y.billed-x.billed)))+panel("Outstanding amount by internet plan","Uncollected balance as of the final snapshot, MAD.",columns(plans.slice().sort((x,y)=>y.outstanding-x.outstanding).map(x=>({name:x.name,value:x.outstanding,detail:pct(x.collected,x.billed)+" collected"})),C.amber,compact,Math.max(1,...plans.map(x=>x.outstanding))*1.2))+panel("Invoice payment status","Paid on time, paid late, or unpaid at December 31, 2025.",donut(a));
    $("extra").innerHTML='<div class="statbox"><span class="kpi-label">Active monthly recurring revenue</span><strong style="color:'+C.teal+'">'+money(a.activeMRR)+'</strong><p>Recurring fees for customers active at period end.</p></div><div class="statbox"><span class="kpi-label">Churned monthly recurring revenue</span><strong style="color:'+C.coral+'">'+money(a.churnedMRR)+'</strong><p>Sum of monthly fees attached to cancellations; not cumulative revenue loss.</p></div>';
  }
}
document.querySelectorAll("[data-tab]").forEach(btn=>btn.addEventListener("click",()=>{
  state.tab=btn.dataset.tab;
  document.querySelectorAll("[data-tab]").forEach(b=>{b.classList.toggle("active",b===btn);b.setAttribute("aria-selected",b===btn?"true":"false")});
  render();
}));
$("reset").addEventListener("click",()=>{for(const k of ["year","city","contract","plan"]){state[k]="all";$(k).value="all"}render()});
$("export").addEventListener("click",()=>{
  const rows=selected(),[lo,hi]=bounds();
  const csv=[["month","year_filter","city_filter","contract_filter","plan_filter","opening_active","new_subscriptions","all_churn","churn_from_opening","closing_active","monthly_churn_rate_pct","billed_mad","collected_on_invoices_mad","outstanding_mad","cash_by_payment_month_mad","paid_invoices","late_invoices","unpaid_invoices","active_mrr_mad","churned_mrr_mad"]];
  for(let i=lo;i<=hi;i++){const x=aggregate(rows,i,i);csv.push([D.months[i],state.year,state.city,state.contract,state.plan,x.opening,x.new,x.churn,x.openingChurn,x.active,(rate(x.openingChurn,x.opening)*100).toFixed(2),x.billed,x.collected,x.outstanding,x.cash,x.paid,x.late,x.unpaid,x.activeMRR,x.churnedMRR])}
  const data=csv.map(row=>row.map(v=>'"'+String(v).replaceAll('"','""')+'"').join(",")).join("\r\n");
  const url=URL.createObjectURL(new Blob([data],{type:"text/csv;charset=utf-8"})),a=document.createElement("a");a.href=url;a.download="telecom_filtered_monthly_summary.csv";document.body.appendChild(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
});
let previousMobile=window.innerWidth<=760;window.addEventListener("resize",()=>{const current=window.innerWidth<=760;if(current!==previousMobile){previousMobile=current;render()}});
render();
