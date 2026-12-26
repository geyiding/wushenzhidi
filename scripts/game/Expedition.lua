-- World space is XZ. Only this simulation owns damage, drops and phase transitions.
local E={}
local Forest=require('game.Forest')
local abs,cos,sin,sqrt,max,min,pi=math.abs,math.cos,math.sin,math.sqrt,math.max,math.min,math.pi
local C=require('game.Career')
E.planets=require('game.Atlas')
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
 if g.map.forest then return Forest.move(p,dx,dz,r) end
 local x,z=p.x+dx,p.z+dz
 for _,v in ipairs(g.map.pillars) do
  local a,b,l=unit(x-v[1],z-v[2]); local fence=.78+r
  if l<fence then x=v[1]+a*fence;z=v[2]+b*fence end
 end
 p.x=max(-g.map.X,min(g.map.X,x));p.z=max(-g.map.Z,min(g.map.Z,z))
end
local function clear(g,a,b)
 if g.map.forest then return Forest.clear(a,b) end
 local dx,dz,l=unit(b.x-a.x,b.z-a.z)
 for _,v in ipairs(g.map.pillars) do
  local x,z=v[1]-a.x,v[2]-a.z; local dot=dx*x+dz*z
  if dot>0 and dot<l and abs(x*dz-z*dx)<.75 then return false end
 end
 return true
end
local function spawn(g,x,z,k)
 local hp=math.floor((({titan=1750,gunner=155,drone=86,convoy=1350,hive=510,relay=370})[k])*(1+(g.map.region-1)*.25))
 g.serial=g.serial+1
 local v={id=g.serial,x=x,z=z,kind=k,hp=hp,max=hp,cd=k=='titan' and 1.1 or .7+g.serial%4*.31,face=pi,flash=0,stun=0}
 g.foes[#g.foes+1]=v;return v
end

local function pt(t) return {x=t[1],z=t[2]} end
local function boss(g)
 local c=g.map.center;g.phase='boss';g.boss=spawn(g,c[1],c[2],'titan');g.wave=5;g.shake=.25;sound(g,'objective')
end
local function drop(g,v)
 g.phase='loot';g.loot={x=v.x,z=v.z};g.shake=.24;g.bolts={};sound(g,'objective');notice(g,'秘宝已现身，靠近拾取')
end
function E.new(id,save)
 local m=E.planets[id];local stats=C.stats(save);local p=pt(m.start)
 p.face=0;p.shield=stats.shield;p.maxShield=stats.shield;p.hp=stats.hp;p.immune=0;p.step=0
 local g={id=id,map=m,phase='keys',mode=m.mode,p=p,stats=stats,cache=pt(m.cache),escape=pt(m.exit),
  volley=0,fire=0,ammo=stats.mag,reload=0,stamp=0,pulse=0,dash=0,burst=0,forwardX=0,forwardZ=1,hurt=0,shake=0,elapsed=0,exitTime=0,
  serial=0,kills=0,count=0,keys={},foes={},fx={},bolts={},events={},message=0,wave=4,base=stats.dmg,cold=0,progress=0}
 for i,k in ipairs(m.keys) do g.keys[i]=pt(k) end
 for i,v in ipairs(m.guards) do spawn(g,v[1],v[2],i%3==0 and 'gunner' or 'drone') end
 if m.forest then Forest.begin(g,save);Forest.encounters(g,spawn)
 elseif m.mode=='final' then boss(g)
 elseif m.mode=='rush' then drop(g,g.keys[1]);g.message=0
 elseif m.mode=='convoy' then g.car=spawn(g,g.keys[1].x,0,'convoy');g.dest=2
 elseif m.mode=='escort' then g.car=pt(m.keys[1]);g.dest=2
 elseif m.mode=='hive' then for _,v in ipairs(g.keys) do spawn(g,v.x,v.z,'hive') end end
 return g
end
function E.visible(g,i)
 local k=g.mode
 return g.phase=='keys' and not g.keys[i].got and (k=='keys' or k=='cold' or k=='vent' or k=='trail' or (k=='link' and i==g.count+1))
end
function E.goal(g)
 if g.phase=='keys' then
  if g.car then return g.car end
  local best,dd=nil,1e6;for i,v in ipairs(g.keys) do if E.visible(g,i) and dist(g.p,v)<dd then best=v;dd=dist(g.p,v) end end
  for _,v in ipairs(g.foes) do if (v.kind=='hive' or v.kind=='relay') and dist(g.p,v)<dd then best=v;dd=dist(g.p,v) end end
  return best or g.escape
 elseif g.phase=='boss' then return g.boss elseif g.phase=='loot' then return g.loot else return g.escape end
end
function E.label(g)
 if g.phase=='keys' then
  local m=g.mode
  if m=='convoy' then return '追击押运机' elseif m=='escort' then return '护送勘探车 '..(g.dest-2)..'/4' end
  return ({keys='收集秘钥',cold='热井蓄能',hive='摧毁巢柱',trail='收集孢子',link='上传信号',vent='脉冲泄压',final='拆除屏障'})[m]..' '..g.count..'/'..#g.keys
 end
 return ({boss='击败守卫',loot='拾取秘宝',evac='前往撤离点'})[g.phase] or '远征结束'
end
local function damage(g,amount)
 local p=g.p;if p.immune>0 then return end
 p.hp=max(0,p.hp-max(0,amount-p.shield));p.shield=max(0,p.shield-amount);p.immune=.51;g.hurt=.32;g.shake=.14;g.stamp=g.elapsed;sound(g,'hurt')
end
local function hit(g,v,dmg,crit)
 if v.locked then return end
 v.hp=v.hp-dmg
 if g.mode=='final' and v==g.boss and not v.split and v.hp<=v.max/2 then
  v.hp=v.max/2;v.split=true;v.locked=true;v.warn=nil;v.mark=nil;g.phase='keys';g.bolts={}
  for _,o in ipairs(g.keys) do spawn(g,o.x,o.z,'relay') end
  notice(g,'航标免疫，摧毁两侧屏障机')
 end
 v.flash=.085
 g.events[#g.events+1]={x=v.x,z=v.z,h=v.kind=='titan' and 3.5 or 1.9,n=dmg,crit=crit}
 emit(g,'spark',v.x,v.z,.18,{y=v.kind=='titan' and 1.9 or 1.1})
end
local function telegraph(g,v)
 local p=g.p;local x,z=unit(p.x-v.x,p.z-v.z);v.aimX,v.aimZ=x,z
 v.warn=v.kind=='titan' and 1.25 or .9
 if v.kind=='titan' then
  v.turn=(v.turn or 0)+1
  if g.mode=='cold' then v.radial=true
  elseif v.turn%2==1 then v.mark={{p.x,p.z},{p.x-3.4*z,p.z+3.4*x},{p.x+3.4*z,p.z-3.4*x}}
   if g.mode=='vent' or g.mode=='final' then for _,n in ipairs({-3.6,3.6}) do table.insert(v.mark,{p.x+n*x,p.z+n*z}) end end
  end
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
  local spread=titan and 2 or 0
  for i=-spread,(v.radial and 11 or spread) do
   local a=math.atan(v.aimX,v.aimZ)+(v.radial and 2*pi/14 or .26)*i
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
   if titan or v.kind=='convoy' then drop(g,v)
   elseif v.kind=='hive' or v.kind=='relay' then
    g.count=g.count+1;sound(g,'pickup')
    if g.count==#g.keys then
     if g.mode=='final' then g.boss.locked=false;g.phase='boss';notice(g,'屏障关闭，全力开火') else drop(g,v) end
    end
   end
  else
   v.flash=max(0,v.flash-dt);v.stun=max(0,v.stun-dt)
   local x,z,l=unit(p.x-v.x,p.z-v.z)
   if g.map.forest and l>17 then
    v.warn=nil -- local encounters stay in their own glade
   elseif v.kind=='convoy' or v.locked then -- controlled by the current mission
   elseif v.kind=='relay' or v.kind=='hive' then
    v.cd=v.cd-dt
    if v.cd<=0 and #g.foes<12 then spawn(g,v.x,v.z+1,'drone');v.cd=6 end
   elseif v.stun<=0 and v.warn then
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
   for j=1,(not g.map.forest or l<=17) and (drone or v.kind=='gunner') and i-1 or 0 do
    local u=g.foes[j];local a,b,d=unit(v.x-u.x,v.z-u.z);if d<1.36 and not titan then slide(g,v,a*dt*3,b*dt*3,.35) end
   end
  end
 end
 for i=#g.bolts,1,-1 do
  local b=g.bolts[i];b.t=b.t-dt;b.x=b.x+b.vx*dt;b.z=b.z+b.vz*dt
  if g.map.forest then
   if Forest.depth(b.x,b.z)<=0 then b.t=0 end
  else for _,v in ipairs(g.map.pillars) do if (b.x-v[1])^2+(b.z-v[2])^2<.6 then b.t=0 end end end
  if b.t>0 and dist(b,p)<.62 then damage(g,b.d);b.t=0 end
  if b.t<=0 then table.remove(g.bolts,i) end
 end
end
local function waves(g,dt)
 if g.map.forest then Forest.encounters(g,spawn);return end
 if g.mode=='hive' and g.phase=='keys' then return end
 g.wave=g.wave-dt
 if g.wave>0 or #g.foes>=(g.phase=='boss' and 3 or 7) then return end
 local a=g.serial*2.4;local x,z=sin(a)*g.map.X*.88,cos(a)*g.map.Z*.88
 if (x-g.p.x)^2+(z-g.p.z)^2<25 then x=-x;z=-z end
 if g.mode=='link' and g.phase=='keys' then local k=E.goal(g);x=k.x+cos(a)*5;z=k.z+sin(a)*5 end
 local v=spawn(g,x,z,g.serial%3==0 and 'gunner' or 'drone');slide(g,v,0,0,.36);g.wave=g.mode=='link' and 2.8 or 4
end
local function objectives(g,dt,fired)
 local p,m=g.p,g.mode
 if g.map.forest then Forest.explore(g,fired,notice,sound,emit)
 elseif not g.cache.got and dist(p,g.cache)<1.7 then
  g.cache.got=true;sound(g,'pickup');notice(g,'找到档案，撤离后额外获得 70 信用点')
 end
 for _,v in ipairs(g.map.hazards) do
  if (p.x-v[1])^2+(p.z-v[2])^2<v[3]^2 then damage(g,m=='trail' and 7 or 12) end
 end
 if m=='cold' then
  g.cold=g.cold+dt
  for _,v in ipairs(g.keys) do if dist(p,v)<3.5 then g.cold=0 end end
  if g.cold>10 then damage(g,5) end
 end
 if p.hp<=0 then g.phase='lost';return end
 if g.phase=='keys' and g.car then
  local v=g.car;local b=g.keys[g.dest];local x,z,d=unit(b.x-v.x,b.z-v.z)
  if m=='convoy' or dist(p,v)<4 then
   v.face=math.atan(x,z);local step=min(d,(m=='escort' and 3.25 or 3.8)*dt);v.x=v.x+step*x;v.z=v.z+step*z
   if d<.16 then
    if m=='convoy' then g.dest=3-g.dest
    elseif g.dest==#g.keys then drop(g,v)
    else g.dest=g.dest+1;sound(g,'pickup');spawn(g,max(-g.map.X,min(g.map.X,v.x+5)),v.z+3,'gunner') end
   end
  end
 elseif g.phase=='keys' then
  g.progress=0;g.jammed=false
  for i,v in ipairs(g.keys) do if E.visible(g,i) then
   local d=dist(p,v);local complete=false
   if m=='vent' then complete=fired and d<3
   elseif m=='cold' or m=='link' then
    if d<3 then
     if m=='link' then for _,u in ipairs(g.foes) do if dist(u,v)<3 then g.jammed=true end end end
     v.charge=(v.charge or 0)+(g.jammed and 0 or dt)/(m=='cold' and 2.5 or 4);g.progress=v.charge;complete=v.charge>=1
    end
   else complete=d<1.53 end
   if complete then
    v.got=true;g.progress=0;g.count=g.count+1;sound(g,'pickup');emit(g,'ring',v.x,v.z,.48,{size=2});p.shield=p.maxShield;p.hp=min(g.stats.hp,p.hp+20)
    if g.count==#g.keys then
     if g.map.boss then boss(g);notice(g,g.map.boss..'已苏醒') else drop(g,v) end
    elseif m=='keys' then notice(g,g.count==1 and '秘钥激活，射速提升' or '秘钥共鸣，暴击加快')
    elseif m=='trail' then notice(g,'已收集孢子  '..g.count..' / 5') else notice(g,'已激活，前往下一处') end
    break
   end
  end end
 elseif g.phase=='loot' and dist(p,g.loot)<1.65 then
  g.phase='evac';g.reveal=true;g.message=0;p.immune=1.2;g.wave=.8;sound(g,'crate_open');if m=='rush' then g.timer=16 end
 elseif g.phase=='evac' then
  if g.timer then g.timer=g.timer-dt;if g.timer<=0 then g.phase='lost';g.timeout=true;return end end
  g.exitTime=dist(p,g.escape)<2.25 and g.exitTime+dt or 0
  if g.exitTime>=g.stats.wait then g.phase='win';sound(g,'objective') end
 end
end
function E.step(g,dt,cmd)
 if g.reveal or g.phase=='win' or g.phase=='lost' then return end
 local p=g.p;g.elapsed=g.elapsed+dt
 for _,k in ipairs({'dash','pulse','burst','shake','hurt','message','fire'}) do g[k]=max(0,g[k]-dt) end
 p.immune=max(0,p.immune-dt)
 if g.elapsed-g.stamp>4 then p.shield=min(p.maxShield,p.shield+dt*g.stats.regen) end
 for i=#g.fx,1,-1 do local f=g.fx[i];f.t=f.t-dt;if f.t<=0 then table.remove(g.fx,i) end end
 local x,z,l=unit(cmd.x or 0,cmd.z or 0)
 if l>.12 then g.forwardX,g.forwardZ=x,z end
 if cmd.dash and g.dash<=0 then
  g.dash=g.stats.dash;g.burst=.21;p.immune=.33;g.dx,g.dz=g.forwardX,g.forwardZ;sound(g,'dash')
 end
 if g.burst>0 then
  slide(g,p,g.dx*dt*18,g.dz*dt*18,.39);emit(g,'trail',p.x,p.z,.25)
 elseif l>.12 then slide(g,p,x*dt*g.stats.speed,z*dt*g.stats.speed,.39);p.step=p.step+dt*15 end
 if g.phase=='boss' then
  local a,b,d=unit(p.x-g.boss.x,p.z-g.boss.z)
  if d<2.68 then
   if d==0 then a,b=1,0 end
   slide(g,p,a*(2.68-d),b*(2.68-d),.39)
  end
 end
 local fired=cmd.pulse and g.pulse<=0
 if fired then
  p.shield=min(p.maxShield,p.shield+g.stats.heal)
  g.pulse=5.5;g.shake=.12;emit(g,'ring',p.x,p.z,.55,{size=6.6});sound(g,'shockwave');g.bolts={}
  for _,v in ipairs(g.foes) do
   if dist(v,p)<6.6 and (not g.map.forest or clear(g,p,v)) then
    hit(g,v,g.stats.pulse,true)
    if v.kind=='gunner' or v.kind=='drone' then v.stun=1.3;v.warn=nil;local a,b=unit(v.x-p.x,v.z-p.z);slide(g,v,a*1.6,b*1.6,.35) end
   end
  end
 end
 if g.reload>0 then g.reload=max(0,g.reload-dt);if g.reload==0 then g.ammo=g.stats.mag end end
 local target,dd=nil,g.stats.range
 for _,v in ipairs(g.foes) do local d=dist(v,p);if not v.locked and v.hp>0 and d<dd and clear(g,p,v) then target,dd=v,d end end
 g.target=target
 if target then
  local dx,dz=unit(target.x-p.x,target.z-p.z);p.face=math.atan(dx,dz)
  if g.fire<=0 and g.ammo>0 then
   g.volley=g.volley+1
   local keys=g.mode=='keys' and g.count or 0
   local crit=g.volley%(g.stats.crit-(keys>=2 and 2 or 0))==0
   g.ammo=g.ammo-1;g.fire=g.stats.delay*(keys>=1 and .8 or 1)
   if g.ammo==0 then g.reload=1.25 end
   local dmg=g.base*(crit and 2 or 1);hit(g,target,dmg,crit);sound(g,'rifle_pulse')
   if g.stats.gun==2 then
    local n=0
    for _,v in ipairs(g.foes) do if v~=target and not v.locked and dist(v,p)<g.stats.range and clear(g,p,v) then
     hit(g,v,dmg,crit);emit(g,'shot',p.x,p.z,.12,{tx=v.x,tz=v.z,ty=1});n=n+1;if n==2 then break end
    end end
   end
   emit(g,'shot',p.x+dx*.92+dz*.29,p.z+dz*.92-dx*.29,.118,{tx=target.x,tz=target.z,ty=target.kind=='titan' and 2 or 1.1})
  end
 elseif l>.12 then p.face=math.atan(x,z) end
 enemies(g,dt);if p.hp<=0 then g.phase='lost';return end
 waves(g,dt);objectives(g,dt,fired)
end
return E
