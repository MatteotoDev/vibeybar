(function(){
// Vibey as rendered film frames. Same controls as before: go(), poke(), mood, aim, eye.
const SHEETS=["s0.webp", "s1.webp", "s2.webp", "s3.webp", "s4.webp", "s5.webp", "s6.webp"], SETS=[["look", 35], ["blink", 1], ["glad", 1], ["raise", 3], ["wave", 16], ["type", 12], ["alert", 12], ["dance", 24], ["sleep", 10], ["walk", 16], ["fly", 4], ["spin", 20], ["point", 5]], FW=420, FH=440, COLS=6, PER=24, FEET=417, TALL=342;
const start={}; let n=0; SETS.forEach(([k,c])=>{ start[k]=[n,c]; n+=c; });
// Every frame is cut out and kept ready up front, so he never blinks out while a picture is still being unpacked.
const cut=new Array(n), imgs=SHEETS.map((u,si)=>{ const i=new Image(); i.onload=async()=>{ try { const whole=await createImageBitmap(i); for(let k=0;k<PER&&si*PER+k<n;k++) cut[si*PER+k]=await createImageBitmap(whole,(k%COLS)*FW,Math.floor(k/COLS)*FH,FW,FH); whole.close(); } catch(e){} }; i.src=u; return i; });
const FPS={wave:18,type:20,alert:18,dance:24,sleep:4.4,walk:20,fly:16,spin:20}, FADE={sleep:.2,glad:.12,blink:.04,point:.12};
class Vibey3D{
  constructor(canvas,w,h,dpr){ this.w=w; this.h=h; this.d=dpr||1; canvas.width=w*this.d; canvas.height=h*this.d; this.c=canvas.getContext('2d'); this.o=document.createElement('canvas'); this.o.width=FW; this.o.height=FH; this.oc=this.o.getContext('2d'); this.r={dispose(){}};
    this.t=0; this.x=-80; this.y=h; this.size=150; this.to={x:0,y:h,size:150}; this.mood='idle'; this.aim=null; this.eye={x:w/2,y:h/2}; this.pop=0; this.blink=2.5; this.cur=-1; this.prev=-1; this.a=1; this.flip=false; this.lx=0; this.ly=0; this.t0=0; this.key=''; this.last=null; this.gx=3; this.gy=2; this.gt=0; this.arm=0; this.armT=0; }
  go(x,y,size,snap){ this.to={x,y,size:size||this.to.size}; if(snap){ this.x=x; this.y=y; this.size=this.to.size; } }
  poke(){ this.pop=1.1; this.key=''; }
  put(c,f,al,mode){ if(cut[f]){ c.globalAlpha=al; c.globalCompositeOperation=mode; c.drawImage(cut[f],0,0); return true; } const s=imgs[Math.floor(f/PER)], k=f%PER; if(!s||!s.complete||!s.naturalWidth) return false; c.globalAlpha=al; c.globalCompositeOperation=mode; c.drawImage(s,(k%COLS)*FW,Math.floor(k/COLS)*FH,FW,FH,0,0,FW,FH); return true; }
  tick(dt){
    const t=(this.t+=dt), S=Math.sin, k=1-Math.pow(.002,dt), dx=this.to.x-this.x, dy=this.to.y-this.y, dist=Math.hypot(dx,dy), fly=Math.abs(dy)>45||(Math.abs(dy)>3&&Math.abs(dy)>Math.abs(dx));
    if(dist>1){ const st=Math.min(dist,(fly?640:190)*dt*Math.min(1,.25+dist/110)); this.x+=dx/dist*st; this.y+=dy/dist*st; }
    this.size+=(this.to.size-this.size)*k; this.pop=Math.max(0,this.pop-dt);
    const moving=dist>4, m=moving?(fly?'fly':'walk'):this.pop>0?'spin':this.mood;
    let set='look', bob=0, sway=0, fade=.16, idx=null, flip=false, mark=null;
    const tx=Math.max(-1,Math.min(1,(this.eye.x-this.x)/340)), ty=Math.max(-1,Math.min(1,(this.eye.y-(this.y-this.size*.6))/300)); this.lx+=(tx-this.lx)*k; this.ly+=(ty-this.ly)*k;
    // head turns one small step at a time, and only once the target has clearly moved
    const look=()=>{ if(t-this.gt>.05){ const wx=3+this.lx*3, wy=2+this.ly*2; let mv=false; if(Math.abs(wx-this.gx)>.68){ this.gx+=Math.sign(wx-this.gx); mv=true; } if(Math.abs(wy-this.gy)>.68){ this.gy+=Math.sign(wy-this.gy); mv=true; } if(mv) this.gt=t; } idx=this.gy*7+this.gx; };
    if(m==='walk'){ set='walk'; flip=dx<0; fade=.03; } else if(m==='fly'){ set='fly'; flip=dx<0; fade=.03; }
    else if(m==='spin'){ set='spin'; fade=.02; mark='heart'; } else if(m==='wave'){ set='wave'; fade=.045; }
    else if(m==='work'){ set='type'; fade=.04; } else if(m==='alert'){ set='alert'; fade=.035; mark='!'; } else if(m==='dance'){ set='dance'; fade=.02; mark='star'; }
    else if(m==='sleep'||m==='doze'){ set='sleep'; fade=.45; mark=m==='sleep'?'z':null; }
    else if(m==='point'&&this.aim){ set='point'; flip=this.aim.x<this.x; const ax=Math.abs(this.aim.x-this.x), ay=this.aim.y-(this.y-this.size*.32), an=Math.atan2(ax,ay), A=[.35,.95,1.57,2.1,2.5]; idx=A.reduce((b,v,i)=>Math.abs(v-an)<Math.abs(A[b]-an)?i:b,0); sway=S(t*5)*.02; fade=.2; }
    else { const c=t%15; if(c>7&&c<8.8){ set='wave'; fade=.045; } else if(c>12&&c<13){ set='glad'; idx=0; } else { look(); this.blink-=dt; if(this.blink<0&&idx===17){ set='blink'; idx=0; fade=.05; if(this.blink<-.13) this.blink=2+Math.random()*3; } else if(this.blink<-.13) this.blink=2; } bob=S(t*2.2)*.5; if(m==='talk') bob=Math.abs(S(t*6))*2.2; }
    // the arm goes up and comes down through its own frames
    if(set==='wave'&&this.arm<4||set!=='wave'&&this.arm>0&&(set==='look'||set==='glad'||set==='blink')){ if(t-this.armT>.055){ this.armT=t; this.arm+=set==='wave'?1:-1; } if(this.arm>0&&this.arm<4){ set='raise'; idx=this.arm-1; } } else if(set!=='wave') this.arm=0;
    fade=FADE[set]||.03; if(set==='look'&&this.key!=='look'&&this.key!=='blink'&&this.key!=='raise') fade=.1;
    if(this.key!==set){ this.key=set; this.t0=t; }
    const [b,cn]=start[set]; let f=idx!==null?b+idx:b+Math.floor((t-this.t0)*(FPS[set]||8)*(m==='doze'?.6:1))%cn;
    if(f!==this.cur||flip!==this.flip){ this.prev=this.cur; this.pf=this.flip; this.cur=f; this.flip=flip; this.a=0; this.fd=fade; }
    this.a=Math.min(1,this.a+dt/(this.fd||.1));
    const o=this.oc; o.setTransform(1,0,0,1,0,0); o.globalCompositeOperation='source-over'; o.globalAlpha=1; o.clearRect(0,0,FW,FH);
    const side=fl=>o.setTransform(fl?-1:1,0,0,1,fl?FW:0,0);
    if(this.a<1&&this.prev>=0){ side(this.pf); this.put(o,this.prev,1-this.a,'source-over'); side(this.flip); this.put(o,this.cur,this.a,'lighter'); } else { side(this.flip); this.put(o,this.cur,1,'source-over'); }
    const c=this.c, s=this.size/TALL, D=this.d; c.setTransform(D,0,0,D,0,0);
    if(this.last){ const l=this.last; c.clearRect(l[0],l[1],l[2],l[3]); }
    c.save(); c.translate(this.x,this.y-bob*s*2); c.rotate(sway); c.scale(s,s*(1+S(t*2.2)*.004)); c.imageSmoothingQuality='high'; c.drawImage(this.o,-FW/2,-FEET); c.restore();
    const z=this.size, box=[this.x-z*.85,this.y-z*1.45,z*1.7,z*1.6]; this.last=box;
    if(mark){ c.textAlign='center'; c.textBaseline='middle'; for(let i=0;i<(mark==='!'?1:3);i++){ const q=(t*.45+i/3)%1; let X=this.x+z*(.26+q*.12)+S(q*7+i)*z*.03, Y=this.y-z*(.86+q*.34); c.globalAlpha=1-q;
        if(mark==='!'){ c.globalAlpha=1; X=this.x+z*.46; Y=this.y-z*(1.0+Math.abs(S(t*6))*.06); c.fillStyle='#FF453A'; c.font='800 '+z*.2+'px Inter,sans-serif'; c.fillText('!',X,Y); }
        else if(mark==='star'){ const g=i*2.1+t, r=z*(.44+.05*S(t*5+i)); X=this.x+Math.cos(g)*r; Y=this.y-z*.72+S(g)*r*.55; c.globalAlpha=.5+.5*S(t*8+i*2); c.fillStyle='#FFD60A'; const e=z*.045; c.beginPath(); for(let j=0;j<8;j++){ const aa=j*Math.PI/4, rr=j%2?e*.36:e; c.lineTo(X+Math.cos(aa)*rr,Y+S(aa)*rr); } c.fill(); }
        else { c.fillStyle=mark==='z'?'#E8E6EE':'#FF8FB8'; c.font='700 '+z*(.07+q*.08)+'px Inter,sans-serif'; c.fillText(mark==='z'?'z':'\u2665',X,Y); } } c.globalAlpha=1; }
  }
}
window.Vibey3D=Vibey3D; window.vibeyReady=()=>cut.filter(Boolean).length+'/'+n;
})();
