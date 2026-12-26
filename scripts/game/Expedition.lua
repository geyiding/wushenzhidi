local Director=require('game.Director')
local Arcade=require('game.Arcade')
local Kit=require('game.FieldKit')
local Supply=require('game.Supplies')
local Packs=require('game.Encounters')
local AI=require('game.EnemyAI')
-- World space is XZ. Only this simulation owns damage, drops and phase transitions.
local E={}
local Treasure=require('game.Treasure')
local Explore=require('game.Exploration')
local cos,sin,sqrt,max,min,pi=math.cos,math.sin,math.sqrt,math.max,math.min,math.pi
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
local function sound(g,k,source,delay)
 local level=1
 if source then
  local d=dist(g.p,source)
  if d>21 then return end
  level=math.min(1,(21-d)/13)
 end
 local guard=(k=='fuse' or k=='lockon') and source or nil
 g.events[#g.events+1]={sound=k,level=level,delay=delay,guard=guard}
end
local fireSounds={'pulse','scatter','rail','arc','frost','cannon','knife','spear','axe'}
local steps={'sand','snow','grove','steel','deck'}
local rounds={'pierce','burn','blast','ice'}
local function notice(g,s) g.notice=s;g.message=2.1 end
local function slide(g,p,dx,dz,r) g.terrain.move(p,dx,dz,r) end
local function clear(g,a,b) return g.terrain.clear(a,b) end
local spawn=AI.spawn
function E.focus(g,id)
 if g.focus and g.focus.id==id then g.focus=nil;return true end
 local closest,best
 for _,v in ipairs(g.foes) do
  local d=dist(g.p,v)
  if not v.locked and v.hp>0 and d<18 and (not id or v.id==id) then
   if not closest or d<best then closest,best=v,d end
  end
 end
 if closest then g.focus=closest;return true end
end
function E.cycle(g)
 local nextId
 local current=g.focus and g.focus.id or 0
 for _,v in ipairs(g.foes) do
  if v.id>current and not v.locked and v.hp>0 and dist(g.p,v)<16 and (not nextId or v.id<nextId) then nextId=v.id end
 end
 if nextId then E.focus(g,nextId) else g.focus=nil end
end
local function pt(t) return {x=t[1],z=t[2]} end
local function boss(g)
 local c=g.map.center;g.phase='boss';g.boss=spawn(g,c[1],c[2],'titan');g.shake=.25;sound(g,'boss')
end
local function drop(g,v)
 g.phase='loot';g.loot={x=v.x,z=v.z};g.shake=.24;g.bolts={};g.fields={};sound(g,'signal');notice(g,'秘宝已现身，靠近拾取')
end
function E.new(id,save,options)
 local m=E.planets[id];local stats=C.stats(save);local p=pt(m.start)
 p.face=0;p.shield=stats.shield;p.maxShield=stats.shield;p.hp=stats.hp;p.immune=0;p.step=0
 local g={id=id,map=m,phase='keys',mode=m.mode,p=p,stats=stats,cache=pt(m.cache),escape=pt(m.exit),
  volley=0,fire=0,ammo=stats.mag,reload=0,stamp=0,pulse=0,dash=0,burst=0,forwardX=0,forwardZ=1,hurt=0,shake=0,elapsed=0,exitTime=0,
  serial=0,kills=0,count=0,keys={},foes={},fx={},fields={},bombs={},hints={},slow=0,bolts={},events={},message=0,base=stats.dmg,cold=0,progress=0}
 for i,k in ipairs(m.keys) do g.keys[i]=pt(k) end
 Director.begin(g,save,options)
 Kit.begin(g,save);Explore.begin(g,save);Supply.place(g);Arcade.place(g)
 Director.populate(g);Explore.encounters(g,spawn)
 if m.mode=='final' then boss(g)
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
 amount=math.ceil(amount*g.difficulty.damage*(1+.08*math.min(15,g.depth-1)))
 local oldShield,oldHp=p.shield,p.hp
 local rig=g.kit.rig;local dur=g.kit.dur[rig] or 0
 p.hp=max(0,p.hp-Kit.absorb(g,max(0,amount-p.shield)));p.shield=max(0,p.shield-amount);p.immune=.51;g.hurt=.32;g.shake=.14;g.stamp=g.elapsed
 if oldShield>0 then sound(g,p.shield<=0 and 'breakshield' or 'shield') end
 if dur>0 and g.kit.dur[rig]<dur then sound(g,g.kit.dur[rig]==0 and 'breakplate' or 'plate') end
 if p.hp<oldHp then sound(g,'hurt') end
end
local function hit(g,v,dmg,crit,ignoreArmor,round)
 if v.locked or v.hp<=0 then return end
 local weapon=not ignoreArmor
 if ignoreArmor=='dot' then ignoreArmor=nil end
 if weapon then
  if g.stats.hunter and (v.elite or v.kind=='titan') then dmg=math.ceil(dmg*1.4) end
  if g.stats.execute and v.hp<=v.max*.35 then dmg=math.ceil(dmg*1.55) end
  if g.stats.dashBoost and g.elapsed<(g.boostUntil or 0) then dmg=math.ceil(dmg*1.45) end
  if v.elite and v.elite.resist then dmg=math.ceil(dmg*(1-v.elite.resist)) end
 end
 if not ignoreArmor and AI.shielded(v) then
  dmg=max(1,math.floor(dmg*.4));v.block=.18
 end
 if (v.plating or 0)>0 then
  local gun=g.stats.gun
  local pierce=(round==1 or g.stats.pierce) and 3 or gun==3 and 2.5 or gun==8 and 1.9 or 0
  local wear=ignoreArmor and v.plating or pierce>0 and math.floor(dmg*pierce) or max(4,dmg-18)
  local before=v.plating
  v.plating=max(0,before-wear)
  if v.plating==0 then
   v.exposed=1.35;AI.interrupt(v,.65)
   emit(g,'shatter',v.x,v.z,.4,{size=2.1});sound(g,'breakplate',v)
   if ignoreArmor=='pulse' then dmg=math.floor(dmg*.5)
   elseif not ignoreArmor then dmg=math.floor(dmg*(1-before/wear)+.5) end
  else
   v.block=.15;v.flash=.055;sound(g,'plate',v)
   g.events[#g.events+1]={x=v.x,z=v.z,h=2.1,n=wear,crit=false}
   return
  end
 elseif not ignoreArmor and round~=1 and AI.armored(v,g.p) then
  dmg=max(1,math.floor(dmg*.36));v.block=.18
 elseif v.exposed and (v.kind=='ram' or v.kind=='titan' or v.kind=='brute') then
  dmg=math.floor(dmg*1.45+.5);crit=true
 end
 if dmg<=0 then return end
 if v.kind=='volatile' and (ignoreArmor=='pulse' or v.chill and v.stun>0) then v.defused=true end
 if v.kind=='splitter' and (ignoreArmor=='pulse' or v.chill and v.stun>0) and dmg>=v.hp then v.sealed=true end
 if v==g.target and not ignoreArmor then sound(g,v.block and v.block>0 and 'plate' or 'hit',v) end
 v.hp=v.hp-dmg
 if g.mode=='final' and v==g.boss and not v.split and v.hp<=v.max/2 then
  v.hp=v.max/2;v.split=true;v.locked=true;AI.cancel(v);g.phase='keys';g.bolts={}
  for _,o in ipairs(g.keys) do spawn(g,o.x,o.z,'relay') end
  notice(g,'航标免疫，摧毁两侧屏障机')
 end
 if v.hp<=0 and weapon then
  if g.stats.leech then g.p.hp=min(g.stats.hp,g.p.hp+3) end
  if g.stats.onShield then g.p.shield=min(g.p.maxShield,g.p.shield+6) end
  if g.stats.onPulse then g.pulse=max(0,g.pulse-.3) end
 end
 v.flash=.085
 if v.kind=='mite' and v~=g.target and (not crit or #g.events>=3) then return end
 g.events[#g.events+1]={x=v.x,z=v.z,h=v.kind=='titan' and 3.5 or v.kind=='mite' and .85 or 1.9,n=dmg,crit=crit}
 if v.kind=='mite' then return end
 emit(g,'spark',v.x,v.z,.18,{y=v.kind=='titan' and 1.9 or 1.1})
end
local function payload(g,v,dmg,round)
 sound(g,rounds[round],v)
 if round==2 and v.hp>0 then
  v.burn=4;v.burnTime=v.burnTime or .5;v.burnDmg=math.ceil(dmg*.16)
 elseif round==3 then
  emit(g,'flare',v.x,v.z,.32,{size=3})
  for _,u in ipairs(g.foes) do
   if u~=v and u.hp>0 and not u.locked and dist(v,u)<=3 and clear(g,v,u) then hit(g,u,math.ceil(dmg*.65),false) end
  end
 elseif round==4 and v.hp>0 and (AI.mobile(v) or v.kind=='titan') then
  v.chill=1.8;v.iceHits=(v.iceHits or 0)+1
  if v.iceHits>=2 then
   v.iceHits=0;if v.kind~='titan' then AI.interrupt(v,.82) end
   emit(g,'ice',v.x,v.z,.32,{size=1.45})
  end
 end
end
local function specialShot(g,target,dmg,crit,round)
 local gun=g.stats.gun
 if gun==4 then
  local from=target;local struck={[target]=true}
  for hop=1,2 do
   local nearest,range=nil,5.2
   for _,v in ipairs(g.foes) do
    if not struck[v] and v.hp>0 and not v.locked then
     local d=dist(v,from)
     if d<range and clear(g,from,v) then nearest,range=v,d end
    end
   end
   if not nearest then break end
   hit(g,nearest,math.floor(dmg*.73^hop+.5),crit,nil,round)
   emit(g,'arc',from.x,from.z,.18,{tx=nearest.x,tz=nearest.z,ty=1.25})
   struck[nearest]=true;from=nearest
  end
 elseif gun==5 and target.hp>0 and not target.locked then
  if AI.mobile(target) or target.kind=='titan' then
   target.chill=1.45;target.frost=(target.frost or 0)+1
   if target.frost>=3 then
    target.frost=0
    if target.kind~='titan' then AI.interrupt(target,.57) end
    emit(g,'ice',target.x,target.z,.32,{size=1.45})
   end
  end
 elseif gun==6 then
  emit(g,'flare',target.x,target.z,.36,{size=3.8})
  for _,v in ipairs(g.foes) do
   if v~=target and not v.locked and v.hp>0 and dist(v,target)<=3.8 and clear(g,target,v) then
    hit(g,v,math.floor(dmg*.68+.5),crit,nil,round)
   end
  end
 end
end
-- Secondary explosions are delayed, so a chain reaction can be read and
-- escaped. They cannot resolve mission objects, bosses or treasure couriers.
local function explode(g,o)
 emit(g,'flare',o.x,o.z,.4,{size=AI.blastRadius})
 sound(g,'explode',o);g.shake=.10
 if dist(o,g.p)<=AI.blastRadius and clear(g,o,g.p) then damage(g,21) end
 for _,v in ipairs(g.foes) do
  if v.hp>0 and v~=o and v.kind~='courier' and (AI.mobile(v) or v.kind=='ward') and dist(o,v)<=AI.blastRadius and clear(g,o,v) then
   hit(g,v,115,false,'blast')
  end
 end
end
local actions={sound=sound,damage=damage,emit=emit,notice=notice,explode=explode}
local function enemies(g,dt)
 local p=g.p
 for i=#g.bombs,1,-1 do
  local mine=g.bombs[i];mine.left=mine.left-dt
  if mine.left<=0 then table.remove(g.bombs,i);explode(g,mine) end
 end
 for i=#g.foes,1,-1 do
  local v=g.foes[i];local titan=v.kind=='titan'
  if v.burn and v.hp>0 then
   v.burnTime=v.burnTime-dt
   if v.burnTime<=0 then
    hit(g,v,v.burnDmg,false,'dot');v.burn=v.burn-1;v.burnTime=.5
    if v.burn==0 then v.burn=nil;v.burnTime=nil end
   end
  end
  if v.hp<=0 then
   table.remove(g.foes,i)
   if not v.detonated then
    g.kills=g.kills+1;Director.killed(g,v);if not v.elite then Supply.drop(g,v) end
    if v.kind~='volatile' and (v.kind~='splitter' or v.sealed) then
     sound(g,titan and 'bossdown' or v.kind=='mite' and 'bugdown' or
      (v.kind=='brute' or v.kind=='ram' or v.kind=='shell') and 'heavy_down' or 'botdown',v)
    end
   end
   if v.kind=='mite' then emit(g,'impact',v.x,v.z,.18,{size=.52})
   else emit(g,'boom',v.x,v.z,.52,{size=titan and 2.5 or 1}) end
   if v.kind=='volatile' and not v.defused and not v.detonated then
    local bomb={x=v.x,z=v.z,left=AI.fuse};g.bombs[#g.bombs+1]=bomb;sound(g,'fuse',bomb)
   elseif v.kind=='splitter' and not v.sealed then
    sound(g,'split',v);Packs.brood(g,v,6,spawn)
   elseif v.kind=='courier' then
    Treasure.take(g,'guard');sound(g,'chest')
    notice(g,'截获拾荒机的藏品，已装入背包')
   elseif titan or v.kind=='convoy' then drop(g,v)
   elseif v.kind=='hive' or v.kind=='relay' then
    g.count=g.count+1;sound(g,'pack')
    if g.count==#g.keys then
     if g.mode=='final' then g.boss.locked=false;g.phase='boss';notice(g,'屏障关闭，全力开火') else drop(g,v) end
    end
   end
  else
   AI.update(g,v,dt,actions)
   if v.wild and dist(v,p)<2.8 then
    local ux,uz,ds=unit(p.x-v.x,p.z-v.z)
    if ds<.01 then ux,uz=1,0 end
    slide(g,p,ux*(2.8-ds),uz*(2.8-ds),.39)
   end
   if v.block then v.block=max(0,v.block-dt) end
   if v.escaped then
    table.remove(g.foes,i);v.hp=0
    if dist(v,p)<18 then emit(g,'ring',v.x,v.z,.38,{size=1.7});notice(g,'拾荒机已逃走') end
   elseif AI.mobile(v) and not v.rushing and not v.warn and dist(v,p)<17 then
    for j=1,i-1 do
     local u=g.foes[j];local dx,dz=v.x-u.x,v.z-u.z
     local gap=(v.kind=='mite' and .35 or .8)+(u.kind=='mite' and .35 or .8)
     if dx*dx+dz*dz<gap*gap then
      local a,b,d=unit(dx,dz)
      if d<.01 then a,b=cos(v.id),sin(v.id) end
      slide(g,v,a*dt*3,b*dt*3,v.kind=='mite' and .24 or .39)
     end
    end
   end
  end
 end
 if g.focus and (g.focus.hp<=0 or g.focus.locked) then g.focus=nil end
 AI.fields(g,dt,damage)
 for i=#g.bolts,1,-1 do
  local b=g.bolts[i];b.t=b.t-dt;b.x=b.x+b.vx*dt;b.z=b.z+b.vz*dt
  if g.terrain.depth(b.x,b.z)<=0 then b.t=0 end
  if b.t>0 and dist(b,p)<.62 then damage(g,b.d);b.t=0 end
  if b.t<=0 then table.remove(g.bolts,i) end
 end
end
local function objectives(g,dt,fired)
 local p,m=g.p,g.mode
 Explore.explore(g,fired,notice,sound,emit)
 Treasure.search(g,dt,sound,emit);Supply.search(g,dt,sound,emit)
 local freezing=false
 for _,v in ipairs(g.map.hazards) do
  if (p.x-v[1])^2+(p.z-v[2])^2<v[3]^2 then
   if m=='cold' then freezing=true else damage(g,g.map.region==3 and 7 or 12) end
  end
 end
 if m=='cold' then
  g.cold=freezing and g.cold+dt or max(0,g.cold-3*dt)
  for _,v in ipairs(g.keys) do if dist(p,v)<3.5 then g.cold=0 end end
  if g.cold>5 then damage(g,5) end
 end
 if p.hp<=0 then g.phase='lost';return end
 if g.phase=='keys' and g.car then
  local v=g.car;local b=g.keys[g.dest];local x,z,d=unit(b.x-v.x,b.z-v.z)
  if m=='convoy' or dist(p,v)<4 then
   v.face=math.atan(x,z);local step=min(d,(m=='escort' and 4.15 or 3.8)*dt);v.x=v.x+step*x;v.z=v.z+step*z
   if d<.16 then
    if m=='convoy' then g.dest=3-g.dest
    elseif g.dest==#g.keys then drop(g,v)
    else g.dest=g.dest+1;sound(g,'pack');spawn(g,v.x+4,v.z+2,'gunner') end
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
    v.got=true;g.progress=0;g.count=g.count+1;sound(g,'pack');emit(g,'ring',v.x,v.z,.48,{size=2});p.shield=p.maxShield;p.hp=min(g.stats.hp,p.hp+20)
    if g.count==#g.keys then
     if g.map.boss then boss(g);notice(g,g.map.boss..'已苏醒') else drop(g,v) end
    elseif m=='keys' then notice(g,g.count==1 and '秘钥激活，射速提升' or '秘钥共鸣，暴击加快')
    elseif m=='trail' then notice(g,'已收集孢子  '..g.count..' / 5') else notice(g,'已激活，前往下一处') end
    break
   end
  end end
 elseif g.phase=='loot' and dist(p,g.loot)<1.65 then
  g.phase='evac';g.reveal=true;g.message=0;p.immune=1.2;sound(g,'chest');if m=='rush' then g.timer=g.map.seconds;g.pin=nil;g.path=nil end
 elseif g.phase=='evac' then
  if g.timer then local before=math.ceil(g.timer);g.timer=g.timer-dt;if before<=6 and math.ceil(g.timer)<before then sound(g,'warning') end;if g.timer<=0 then g.phase='lost';g.timeout=true;return end end
  g.exitTime=dist(p,g.escape)<2.25 and g.exitTime+dt or 0
  if g.exitTime>=g.stats.wait then g.phase='win';sound(g,'signal') end
 end
end
function E.step(g,dt,cmd)
 if g.reveal or g.phase=='win' or g.phase=='lost' then return end
 local p=g.p;g.elapsed=g.elapsed+dt
 for _,k in ipairs({'dash','pulse','burst','shake','hurt','message','fire'}) do g[k]=max(0,g[k]-dt) end
 p.immune=max(0,p.immune-dt)
 if g.elapsed-g.stamp>4 then p.shield=min(p.maxShield,p.shield+dt*g.stats.regen*(g.condition.regen or 1)) end
 for i=#g.fx,1,-1 do local f=g.fx[i];f.t=f.t-dt;if f.t<=0 then table.remove(g.fx,i) end end
 local x,z,l=unit(cmd.x or 0,cmd.z or 0)
 if l>.12 then g.forwardX,g.forwardZ=x,z end
 if cmd.dash and g.dash<=0 then
  g.boostUntil=g.elapsed+1;g.dash=g.stats.dash;g.burst=.21;p.immune=.33;g.dx,g.dz=g.forwardX,g.forwardZ;sound(g,'dash')
 end
 if g.burst>0 then
  slide(g,p,g.dx*dt*18,g.dz*dt*18,.39);emit(g,'trail',p.x,p.z,.25)
 elseif l>.12 then
  local ox,oz=p.x,p.z
  slide(g,p,x*dt*g.stats.speed*(1-g.slow),z*dt*g.stats.speed*(1-g.slow),.39);p.step=p.step+dt*15
  g.stride=(g.stride or 0)+sqrt((p.x-ox)^2+(p.z-oz)^2)
  if g.stride>=1.82 then g.stride=g.stride-1.82;sound(g,steps[g.map.region]) end
 end
 if g.phase=='boss' and not g.boss.rushing then
  local a,b,d=unit(p.x-g.boss.x,p.z-g.boss.z)
  if d<2.68 then
   if d==0 then a,b=1,0 end
   slide(g,p,a*(2.68-d),b*(2.68-d),.39)
  end
 end
 AI.links(g)
 local fired=cmd.pulse and g.pulse<=0
 if fired then
  if g.kit.rig==6 then
   local broken=g.kit.dur[6]==0
   g.kit.dur[6]=min(Kit.armor[6][2],g.kit.dur[6]+12)
   if broken then Kit.refresh(g) end
  end
  p.shield=min(p.maxShield,p.shield+g.stats.heal)
  g.pulse=g.stats.pulseCD;g.shake=.12;emit(g,'ring',p.x,p.z,.55,{size=6.6});sound(g,'wave');g.bolts={}
  for i=#g.bombs,1,-1 do
   if dist(g.bombs[i],p)<6.6 and clear(g,p,g.bombs[i]) then g.bombs[i].left=0;table.remove(g.bombs,i) end
  end
  for _,v in ipairs(g.foes) do
   if dist(v,p)<6.6 and clear(g,p,v) then
    hit(g,v,g.stats.pulse,true,'pulse')
    if v.kind=='ward' then AI.interrupt(v,3.5)
    elseif AI.mobile(v) then
     AI.interrupt(v,v.kind=='brute' and .56 or 1.3)
     if v.kind=='ram' then v.exposed=2.3 end
     if v.kind~='brute' then local a,b=unit(v.x-p.x,v.z-p.z);slide(g,v,a*1.6,b*1.6,.39) end
    end
   end
  end
 end
 if g.reload>0 then g.reload=max(0,g.reload-dt);if g.reload==0 then g.ammo=g.stats.mag end end
 local target,dd=nil,g.stats.range
 for _,v in ipairs(g.foes) do local d=dist(v,p);if not v.locked and v.hp>0 and d<dd and clear(g,p,v) then target,dd=v,d end end
 if g.focus then
  local v=g.focus;local d=dist(v,p)
  if d>18 or v.hp<=0 or v.locked then g.focus=nil
  elseif d<g.stats.range and clear(g,p,v) then target=v end
 end
 g.target=target
 if target then
  local dx,dz=unit(target.x-p.x,target.z-p.z);p.face=math.atan(dx,dz)
  if g.fire<=0 and (g.stats.melee or g.ammo>0) then
   g.volley=g.volley+1
   local keys=g.mode=='keys' and g.count or 0
   local crit=g.volley%(g.stats.crit-(keys>=2 and 2 or 0))==0
   if not g.stats.melee then g.ammo=g.ammo-1 end
   g.fire=g.stats.delay*(keys>=1 and .8 or 1)
   local gun=g.stats.gun
   sound(g,fireSounds[gun])
   if gun==1 or gun==2 or gun==3 or gun==6 then sound(g,'casing',nil,.115) end
   if not g.stats.melee and g.ammo==0 then
    g.reload=g.stats.reload
    sound(g,(gun==2 or gun==6) and 'pump' or gun>=3 and 'cell' or 'reload',nil,.095)
   end
   if gun==7 and g.volley%3==0 then crit=true end
   local dmg=g.base*(crit and 2 or 1)
   if g.stats.melee then
    g.swing=g.elapsed
    emit(g,'swing',p.x,p.z,math.min(.26,g.stats.delay),{dx=dx,dz=dz,gun=gun,size=g.stats.range})
    for _,v in ipairs(g.foes) do
     local x,z=v.x-p.x,v.z-p.z
     local inLine=x*dx+z*dz>0 and math.abs(x*dz-z*dx)<.96
     if v.hp>0 and not v.locked and (v==target or gun==9 or gun==8 and inLine) and dist(v,p)<=g.stats.range and clear(g,p,v) then
      hit(g,v,dmg,crit)
      if gun==9 and AI.mobile(v) and v.kind~='brute' and (v.plating or 0)<=0 and not AI.armored(v,p) then
       local u,w=unit(x,z);slide(g,v,u*1.36,w*1.36,.36);AI.interrupt(v,.26)
      end
     end
    end
   else
   local round=Kit.fire(g)
   hit(g,target,dmg,crit,nil,round)
   if round~=0 then payload(g,target,dmg,round) end
   if g.stats.gun==2 then
    local n=0
    for _,v in ipairs(g.foes) do if v~=target and not v.locked and dist(v,p)<g.stats.range and clear(g,p,v) then
     hit(g,v,dmg,crit,nil,round);emit(g,'shot',p.x,p.z,.12,{tx=v.x,tz=v.z,ty=1});n=n+1;if n==2 then break end
    end end
   elseif g.stats.gun>=4 then specialShot(g,target,dmg,crit,round) end
   emit(g,'shot',p.x+dx*.92+dz*.29,p.z+dz*.92-dx*.29,.118,{color=round>0 and Kit.stock[round][4] or nil,tx=target.x,tz=target.z,ty=target.kind=='titan' and 2 or target.kind=='mite' and .38 or 1.1})
   end
   if g.stats.fire and g.volley%3==0 and target.hp>0 then payload(g,target,dmg,2) end
   if g.stats.ice and g.volley%4==0 and target.hp>0 then payload(g,target,dmg,4) end
   if g.stats.blast and g.volley%5==0 then payload(g,target,dmg,3) end
   if g.stats.arc and g.volley%3==0 then
    local best,r=nil,5.5
    for _,u in ipairs(g.foes) do
     local d=dist(target,u)
     if u~=target and u.hp>0 and not u.locked and d<r and clear(g,target,u) then best,r=u,d end
    end
    if best then
     hit(g,best,math.ceil(dmg*.74),false)
     emit(g,'arc',target.x,target.z,.18,{tx=best.x,tz=best.z,ty=1.1});sound(g,'arc',best)
    end
   end
  end
 elseif l>.12 then p.face=math.atan(x,z) end
 enemies(g,dt);if p.hp<=0 then g.phase='lost';return end
 Explore.encounters(g,spawn);objectives(g,dt,fired)
 if g.phase~='win' and g.phase~='lost' then Director.tick(g,dt) end
 if g.departure then
  if g.phase=='lost' or g.phase=='evac' or dist(g.p,g.departure)>4 then
   g.departure=nil;g.boarding=nil;notice(g,'带货撤离已取消')
  else
   if g.boarding==0 then sound(g,'signal') end
   g.boarding=g.boarding+dt
   if g.boarding>=3 then g.cargoOnly=true;g.phase='win';sound(g,'signal') end
  end
 end
end
return E
