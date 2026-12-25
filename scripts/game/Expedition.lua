-- World space is XZ. Only this simulation owns damage, drops and phase transitions.
local E={}
local abs,cos,sin,sqrt,max,min,pi=math.abs,math.cos,math.sin,math.sqrt,math.max,math.min,math.pi
E.planets={
 {name='金沙遗迹',world='科沃斯',boss='铸日巨像',loot='太阳神像',icon='sun',floor='amber',
  keys={{-7,-3},{6,2},{-3,9}}, pillars={{-4,-5},{4,-5},{-5,4},{5,6},{9,-1},{-9,7},{-1,6}}},
 {name='霜裂冰原',world='伊瑟尔',boss='极夜守望者',loot='虚空棱镜',icon='void',floor='frost',
  keys={{7,-4},{-8,3},{4,9}}, pillars={{-5,-5},{4,-2},{-4,1},{-6,7},{1,6},{8,5},{9,-8}}}
}
local function unit(x,z)
 local d=sqrt(x*x+z*z); if d<.0001 then return 0,0,0 end
 return x/d,z/d,d
end
local function dist(a,b) return sqrt((b.x-a.x)^2+(b.z-a.z)^2) end
local function emit(g,k,x,z,t,other)
 local v=other or {};v.x=x;v.z=z;v.kind=k;v.t=t;v.life=t;g.fx[#g.fx+1]=v
end
local function sound(g,k) g.events[#g.events+1]={sound=k} end
local function notice(g,s) g.notice=s;g.message=2.1 end
local function slide(g,p,dx,dz,r)
 local x,z=p.x+dx,p.z+dz
 for _,v in ipairs(g.map.pillars) do
  local a,b,l=unit(x-v[1],z-v[2]); local fence=.78+r
  if l<fence then x=v[1]+a*fence;z=v[2]+b*fence end
 end
 p.x=max(-11.5,min(11.5,x));p.z=max(-10.5,min(11.5,z))
end
local function clear(g,a,b)
 local dx,dz,l=unit(b.x-a.x,b.z-a.z)
 for _,v in ipairs(g.map.pillars) do
  local x,z=v[1]-a.x,v[2]-a.z; local dot=dx*x+dz*z
  if dot>0 and dot<l and abs(x*dz-z*dx)<.75 then return false end
 end
 return true
end
local function spawn(g,x,z,k)
 local hp=(k=='titan' and 2050 or k=='gunner' and 155 or 86)*(g.id==2 and 1.35 or 1)
 g.serial=g.serial+1
 local v={id=g.serial,x=x,z=z,kind=k,hp=hp,max=hp,cd=k=='titan' and 1.1 or .7+g.serial%4*.31,face=pi,flash=0,stun=0}
 g.foes[#g.foes+1]=v;return v
end
function E.new(id,save)
 local g={id=id,map=E.planets[id],phase='keys',p={x=0,z=-7,face=0,shield=60,hp=100,immune=0,maxShield=60,step=0},
  volley=0,fire=0,ammo=24,reload=0,stamp=0,pulse=0,dash=0,burst=0,forwardX=0,forwardZ=1,hurt=0,shake=0,elapsed=0,exitTime=0,
  serial=0,kills=0,count=0,keys={},foes={},fx={},bolts={},events={},message=0,wave=4,base=save.sun>0 and 30 or 26,escape={x=0,z=-7}}
 if save.void>0 then g.p.maxShield=80;g.p.shield=80 end
 for i,k in ipairs(g.map.keys) do g.keys[i]={x=k[1],z=k[2],id=i} end
 for i,v in ipairs({{-3,-2},{3,.1},{-6,2},{7,-1},{2,8},{-7,9},{9,7}}) do spawn(g,v[1],v[2],i%3==0 and 'gunner' or 'drone') end
 return g
end
function E.goal(g)
 if g.phase=='keys' then
  local best,dd=nil,1e6;for _,v in ipairs(g.keys) do if not v.got and dist(g.p,v)<dd then best=v;dd=dist(g.p,v) end end;return best
 elseif g.phase=='boss' then return g.boss elseif g.phase=='loot' then return g.loot else return g.escape end
end
local function damage(g,amount)
 local p=g.p;if p.immune>0 then return end
 p.hp=max(0,p.hp-max(0,amount-p.shield));p.shield=max(0,p.shield-amount);p.immune=.51;g.hurt=.32;g.shake=.14;g.stamp=g.elapsed;sound(g,'hurt')
end
local function hit(g,v,dmg,crit)
 v.hp=v.hp-dmg;v.flash=.085
 g.events[#g.events+1]={x=v.x,z=v.z,h=v.kind=='titan' and 3.5 or 1.9,n=dmg,crit=crit}
 emit(g,'spark',v.x,v.z,.18,{y=v.kind=='titan' and 1.9 or 1.1})
end
local function telegraph(g,v)
 local p=g.p;local x,z=unit(p.x-v.x,p.z-v.z);v.aimX,v.aimZ=x,z
 v.warn=v.kind=='titan' and 1.25 or .9
 if v.kind=='titan' then
  v.turn=(v.turn or 0)+1
  if v.turn%2==1 then v.mark={{p.x,p.z},{p.x-3.4*z,p.z+3.4*x},{p.x+3.4*z,p.z-3.4*x}} end
 end
end
local function discharge(g,v)
 local p=g.p;local titan=v.kind=='titan';sound(g,'beam_lance');v.warn=nil
 if v.mark then
  for _,m in ipairs(v.mark) do
   emit(g,'blast',m[1],m[2],.37,{sx=v.x,sz=v.z});if (p.x-m[1])^2+(p.z-m[2])^2<2.02^2 then damage(g,38) end
  end
  g.shake=.15;v.mark=nil
 else
  for i=-(titan and 2 or 0),(titan and 2 or 0) do
   local a=math.atan(v.aimX,v.aimZ)+.26*i
   g.bolts[#g.bolts+1]={x=v.x,z=v.z,vx=sin(a)*8,vz=cos(a)*8,t=2.2,d=titan and 26 or 15}
  end
 end
 v.cd=titan and (v.hp<v.max*.5 and .45 or .87) or 2.1
end
local function enemies(g,dt)
 local p=g.p
 for i=#g.foes,1,-1 do
  local v=g.foes[i];local titan=v.kind=='titan';local drone=v.kind=='drone'
  if v.hp<=0 then
   table.remove(g.foes,i);g.kills=g.kills+1;emit(g,'boom',v.x,v.z,.52,{size=titan and 2.5 or 1})
   if titan then
    g.phase='loot';g.loot={x=v.x,z=v.z};g.shake=.32;g.bolts={};sound(g,'objective');notice(g,'守卫已倒下，拾取秘宝')
   end
  else
   v.flash=max(0,v.flash-dt);v.stun=max(0,v.stun-dt)
   local x,z,l=unit(p.x-v.x,p.z-v.z)
   if v.stun<=0 and v.warn then
    v.warn=v.warn-dt;if v.warn<=0 then discharge(g,v) end
   elseif v.stun<=0 then
    v.face=math.atan(x,z);v.cd=v.cd-dt
    local speed=drone and 2.15 or titan and 1.65 or 1.35
    if l>(drone and .83 or titan and 3.3 or 5.5) or not clear(g,v,p) then
     local side=not clear(g,v,p) and .97 or 0
     slide(g,v,(x-z*side)*speed*dt,(z+x*side)*speed*dt,titan and .91 or .37)
    end
    if drone and l<1.18 and v.cd<=0 then damage(g,14);v.cd=1.1;slide(g,v,-x*.85,-z*.85,.35)
    elseif not drone and l<10.8 and v.cd<=0 and clear(g,v,p) then telegraph(g,v) end
   end
   for j=1,i-1 do
    local u=g.foes[j];local a,b,d=unit(v.x-u.x,v.z-u.z);if d<1.36 and not titan then slide(g,v,a*dt*3,b*dt*3,.35) end
   end
  end
 end
 for i=#g.bolts,1,-1 do
  local b=g.bolts[i];b.t=b.t-dt;b.x=b.x+b.vx*dt;b.z=b.z+b.vz*dt
  for _,v in ipairs(g.map.pillars) do if (b.x-v[1])^2+(b.z-v[2])^2<.6 then b.t=0 end end
  if b.t>0 and dist(b,p)<.62 then damage(g,b.d);b.t=0 end
  if b.t<=0 then table.remove(g.bolts,i) end
 end
end
local function waves(g,dt)
 g.wave=g.wave-dt
 if g.wave<=0 and #g.foes<(g.phase=='boss' and 3 or 7) then
  local a=(g.serial*2.4);local x,z=sin(a)*10,cos(a)*10
  if (x-g.p.x)^2+(z-g.p.z)^2<25 then x=-x;z=-z end
  spawn(g,x,z,g.serial%3==0 and 'gunner' or 'drone');g.wave=g.phase=='keys' and 3.8 or 4.5
 end
end
local function objectives(g,dt)
 local p=g.p
 if g.phase=='keys' then
  for _,v in ipairs(g.keys) do
   if not v.got and dist(p,v)<1.42 then
    v.got=true;g.count=g.count+1;sound(g,'pickup');emit(g,'ring',v.x,v.z,.48,{size=2});p.shield=p.maxShield;p.hp=min(100,p.hp+20)
    notice(g,({'秘钥 1/3   射速提升','秘钥 2/3   每五发必暴击','巨像苏醒   躲开红圈'})[g.count])
    if g.count==3 then
     g.phase='boss';g.boss=spawn(g,0,2,'titan');g.wave=5;g.shake=.25;sound(g,'objective')
    end
   end
  end
 elseif g.phase=='loot' and dist(p,g.loot)<1.65 then
  g.phase='evac';g.reveal=true;g.message=0;p.immune=1.2;g.wave=.8;sound(g,'crate_open')
 elseif g.phase=='evac' then
  g.exitTime=dist(p,g.escape)<2.25 and g.exitTime+dt or 0
  if g.exitTime>=2 then g.phase='win';sound(g,'objective') end
 end
end
function E.step(g,dt,cmd)
 if g.reveal or g.phase=='win' or g.phase=='lost' then return end
 local p=g.p;g.elapsed=g.elapsed+dt
 for _,k in ipairs({'dash','pulse','burst','shake','hurt','message','fire'}) do g[k]=max(0,g[k]-dt) end
 p.immune=max(0,p.immune-dt)
 if g.elapsed-g.stamp>4 then p.shield=min(p.maxShield,p.shield+dt*7) end
 for i=#g.fx,1,-1 do local f=g.fx[i];f.t=f.t-dt;if f.t<=0 then table.remove(g.fx,i) end end
 local x,z,l=unit(cmd.x or 0,cmd.z or 0)
 if l>.12 then g.forwardX,g.forwardZ=x,z end
 if cmd.dash and g.dash<=0 then
  g.dash=2.6;g.burst=.21;p.immune=.33;g.dx,g.dz=g.forwardX,g.forwardZ;sound(g,'dash')
 end
 if g.burst>0 then
  slide(g,p,g.dx*dt*18,g.dz*dt*18,.39);emit(g,'trail',p.x,p.z,.25)
 elseif l>.12 then slide(g,p,x*dt*5.6,z*dt*5.6,.39);p.step=p.step+dt*15 end
 if g.phase=='boss' then
  local a,b,d=unit(p.x-g.boss.x,p.z-g.boss.z)
  if d<2.68 then
   if d==0 then a,b=1,0 end
   slide(g,p,a*(2.68-d),b*(2.68-d),.39)
  end
 end
 if cmd.pulse and g.pulse<=0 then
  g.pulse=5.5;g.shake=.12;emit(g,'ring',p.x,p.z,.55,{size=6.6});sound(g,'shockwave');g.bolts={}
  for _,v in ipairs(g.foes) do
   if dist(v,p)<6.6 then
    hit(g,v,138,true)
    if v.kind~='titan' then v.stun=1.3;v.warn=nil;local a,b=unit(v.x-p.x,v.z-p.z);slide(g,v,a*1.6,b*1.6,.35) end
   end
  end
 end
 if g.reload>0 then g.reload=max(0,g.reload-dt);if g.reload==0 then g.ammo=24 end end
 local target,dd=nil,9.5
 for _,v in ipairs(g.foes) do local d=dist(v,p);if v.hp>0 and d<dd and clear(g,p,v) then target,dd=v,d end end
 g.target=target
 if target then
  local dx,dz=unit(target.x-p.x,target.z-p.z);p.face=math.atan(dx,dz)
  if g.fire<=0 and g.ammo>0 then
   if g.count>=2 then g.volley=g.volley+1 end
   local crit=(g.count>=2 and g.volley%5==0) or (g.count<2 and g.ammo==13);g.ammo=g.ammo-1;g.fire=g.count>=1 and .14 or .175
   if g.ammo==0 then g.reload=1.25 end
   hit(g,target,g.base*(crit and 2 or 1),crit);sound(g,'rifle_pulse')
   emit(g,'shot',p.x+dx*.92+dz*.29,p.z+dz*.92-dx*.29,.118,{tx=target.x,tz=target.z,ty=target.kind=='titan' and 2 or 1.1})
  end
 elseif l>.12 then p.face=math.atan(x,z) end
 enemies(g,dt);if p.hp<=0 then g.phase='lost';return end
 waves(g,dt);objectives(g,dt)
end
return E
