-- Optional objectives use existing connected patrol rooms. No static route,
-- key, mission boss or extraction depends on completing one of these.
local R=require('game.RunRules')
local AI=require('game.EnemyAI')
local Packs=require('game.Encounters')
local T=require('game.Treasure')
local S=require('game.Supplies')
local D={}
local function d2(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end
local function message(g,text)
 g.notice=text;g.message=2.4
end
local function shuffle(t)
 for i=#t,2,-1 do local j=math.random(i);t[i],t[j]=t[j],t[i] end
 return t
end
function D.begin(g,s,opt)
 opt=opt or {}
 local rank=math.tointeger(opt.rank or 1) or 1
 g.rank=math.max(1,math.min(rank,R.unlocked(s,g.id)));g.difficulty=R.levels[g.rank]
 g.contract=R.contracts[opt.contract] and opt.contract or 0
 g.condition=g.rank>1 and R.conditions[math.random(#R.conditions)] or {}
 g.heat=1+(g.condition.heat or 0);g.pressure=0;g.depth=1
 g.eliteKills=0;g.resolved=0;g.incidents={};g.waves={}
end
function D.populate(g,refresh)
 local rooms={}
 for i,p in ipairs(g.packs) do
  if not p.box and d2(p,g.p)>40^2 then rooms[#rooms+1]=p end
  if not refresh and i>1 and not p.box and math.random(g.difficulty.elite)==1 then p.enhance=math.random(#R.elites) end
 end
 -- Mix up secondary patrols without relocating couriers, guards or tutorial fights.
 shuffle(rooms)
 for i=1,refresh and 0 or #rooms-1,2 do
  local p,q=rooms[i],rooms[i+1]
  if not p.courier and not q.courier and p~=g.packs[1] and q~=g.packs[1] and math.random(2)==1 then p.roles,q.roles=q.roles,p.roles end
 end
 local options={};for i,v in ipairs(R.events) do options[i]=v end
 shuffle(options)
 local function clear(p)
  for _,list in ipairs({g.chests,g.crates,g.stations,g.keys,g.stashes,g.machines,g.incidents}) do
   for _,o in ipairs(list) do if d2(p,o)<(list==g.incidents and 32 or 5)^2 then return false end end
  end
  for _,v in ipairs(g.map.hazards) do if (p.x-v[1])^2+(p.z-v[2])^2<(v[3]+3)^2 then return false end end
  return true
 end
 for _,p in ipairs(rooms) do
  for j=1,16 do
   local x,z=p.x+math.cos(j*2.4)*4,p.z+math.sin(j*2.4)*4
   local o={x=x,z=z}
   if g.terrain.depth(x,z)>2 and g.terrain.clear(p,o,.55) and clear(o) then
    local i=#g.incidents+1
    o.def=options[i];o.progress=0;o.order=i;g.incidents[i]=o
    if o.def.trade then o.offers={math.random(1,6),math.random(7,9)} end
    break
   end
  end
  if #g.incidents==math.min(3,#options) then break end
 end
end
function D.deeper(g)
 if g.rank~=#R.levels or g.timer or g.departure or #g.incidents==0 then return false end
 for _,o in ipairs(g.incidents) do if not o.done then return false end end
 return true
end
function D.descend(g)
 if not D.deeper(g) then return false end
 local old=g.incidents;g.incidents={};D.populate(g,true)
 if #g.incidents<math.min(3,#R.events) then g.incidents=old;return false end
 for _,o in ipairs(old) do if o.node then o.node:Remove();o.node=nil end end
 g.pin=nil;g.path=nil;g.depth=g.depth+1
 g.condition=R.conditions[math.random(#R.conditions)]
 g.waves[#g.waves+1]=R.maxHeat
 message(g,'深潜 '..g.depth..' 层  ·  '..g.condition.name)
 return true
end
function D.raise(g,n)
 if g.heat>=R.maxHeat then return end
 g.pressure=g.pressure+n
 while g.pressure>=R.heatStep and g.heat<R.maxHeat do
  g.heat=g.heat+1;g.pressure=g.pressure-R.heatStep
  g.waves[#g.waves+1]=g.heat
 end
end
local function elite(g,v,id,wild)
 v.elite=R.elites[id];v.wild=wild and R.wildNames[g.map.region] or nil
 v.hp=math.ceil(v.max*(wild and 2.15 or 1.55));v.max=v.hp
end
function D.promote(g,v,id) elite(g,v,id,false) end
local function reinforcement(g,center,kind,angle)
 for j=0,19 do
  local a=angle+j*2.4;local r=8-j*.29
  local x,z=center.x+r*math.cos(a),center.z+r*math.sin(a)
  if g.terrain.depth(x,z)>1.1 and g.terrain.clear(center,{x=x,z=z},.45) and (x-g.p.x)^2+(z-g.p.z)^2>3.7^2 then
   local v=AI.spawn(g,x,z,kind);v.cd=1.05;return v
  end
 end
end
local function wave(g,o)
 local d=o.def
 o.stage=(o.stage or 0)+1;o.remaining=0
 if d.brood then
  local offset=reinforcement(g,o,'mite',o.stage) or AI.spawn(g,o.x,o.z,'mite')
  if offset then
   offset.event=o;o.remaining=1
   Packs.brood(g,offset,d.brood-1,function(run,x,z,k)
    local v=AI.spawn(run,x,z,k);v.event=o;o.remaining=o.remaining+1;return v
   end)
  end
 else
  for j,k in ipairs(d.wave) do
   local v=reinforcement(g,o,k,j*2.2) or AI.spawn(g,o.x,o.z,k)
   v.event=o;o.remaining=o.remaining+1
   if j==1 and not d.hold then elite(g,v,math.random(#R.elites),d.wild) end
  end
 end
end
function D.start(g)
 local o=g.nearIncident
 if not o or o.done or o.stage or d2(g.p,o)>4^2 or g.timer or g.departure or g.puzzle or not g.terrain.clear(g.p,o) then return false end
 if o.def.trade then return false end
 wave(g,o);D.raise(g,1);message(g,o.def.detail);g.nearIncident=nil
 if g.pin==o then g.pin=nil;g.path=nil end
 return true
end
-- A low-grade salvage barter. The same eligibility check is used for
-- the offer preview and final payment. Insured items are never consumed.
function D.offer(g)
 local o=g.nearIncident
 if not o or not o.def.trade or o.done or d2(g.p,o)>16 or g.departure or g.timer then return end
 local fee={}
 for i=1,7 do
  local id=(g.id-1)*15+i
  for n=1,math.min(2-#fee,(g.bag[id] or 0)-(g.secured==id and 1 or 0)) do fee[#fee+1]=id end
 end
 return {o=o,fee=fee,tier=math.min(6,3+g.difficulty.bonus)}
end
function D.exchange(g,quote,index)
 local now=D.offer(g)
 if not now or not quote or now.o~=quote.o or #now.fee~=2 or not now.o.offers[index] then return false end
 for i,id in ipairs(now.fee) do if quote.fee[i]~=id then return false end end
 for _,id in ipairs(now.fee) do T.remove(g,id,1) end
 S.grant(g,'arms',now.o.offers[index],now.tier)
 now.o.done=true;g.nearIncident=nil;g.resolved=g.resolved+1
 if g.pin==now.o then g.pin=nil;g.path=nil end
 D.raise(g,1)
 return true
end
local function prize(g,o)
 o.done=true;g.resolved=g.resolved+1
 local d=o.def
 if d.loot~='weapon' then
  local item=T.roll(g.id,'guard')
  if g.heat>=3 or g.rank>1 then
   local other=T.roll(g.id,'guard')
   if other.price>item.price then item=other end
  end
  T.award(g,item,1)
 end
 if d.loot~='relic' then
  local tier=math.min(6,3+g.difficulty.bonus+(g.heat>=3 and 1 or 0)+(d.wild and 1 or 0))
  S.grant(g,'arms',math.random(1,9),tier)
 end
 g.alloy=g.alloy+g.rank+g.heat+math.min(15,g.depth-1)
 D.raise(g,2)
 g.events[#g.events+1]={sound='unlock'}
 message(g,d.name..'完成，奖励已发放')
end
function D.killed(g,v)
 if v.event then v.event.remaining=math.max(0,v.event.remaining-1) end
 if v.elite then
  g.eliteKills=g.eliteKills+1
  if v.elite.frost then
   g.fields[#g.fields+1]={x=v.x,z=v.z,r=3.2,kind='frost',left=3.6}
  end
  if not v.event then
   g.crates[#g.crates+1]={x=v.x,z=v.z,kind='elite'}
   if not v.interceptor then D.raise(g,1) end
  end
 end
 if v.kind=='titan' then
  S.grant(g,'arms',((g.id-1)*2)%9+1,math.min(6,4+g.difficulty.bonus))
  T.take(g,'guard')
 end
end
local function alert(g,dt)
 if #g.waves==0 or g.timer or g.elapsed<(g.waveReady or 0) then return end
 if not g.warning then
  g.warning=2;message(g,'警戒 '..g.waves[1]..'  ·  追兵正在接近')
  g.events[#g.events+1]={sound='warning'};return
 end
 g.warning=g.warning-dt
 if g.warning>0 then return end
 local n=table.remove(g.waves,1)
 g.warning=nil;g.waveReady=g.elapsed+12
 for j=1,(n>=3 and 2 or 1) do
  local kind=j==1 and (n==R.maxHeat and 'brute' or n>=3 and 'ram' or 'gunner') or 'drone'
  local v=reinforcement(g,g.p,kind,j*3.14+g.elapsed)
  if v then
   v.interceptor=true
   if j==1 and n>=3 then elite(g,v,math.random(#R.elites),n==R.maxHeat) end
  end
 end
end
function D.tick(g,dt)
 g.nearIncident=nil;g.liveIncident=nil
 for _,o in ipairs(g.incidents) do
  if not o.done then
   local ds=d2(g.p,o)
   if not o.stage then
    if ds<=16 and not g.timer and not g.departure and not g.puzzle and g.terrain.clear(g.p,o) then g.nearIncident=o end
   else
    if ds<20^2 then g.liveIncident=o end
    if o.def.hold and ds<=25 and g.terrain.clear(g.p,o) then o.progress=o.progress+dt end
    if o.remaining==0 and o.def.brood and o.stage==1 then wave(g,o) end
    local finished=o.def.hold and o.progress>=o.def.hold or not o.def.hold and o.remaining==0
    if finished and ds<25 and g.terrain.clear(g.p,o) then prize(g,o);g.liveIncident=nil end
   end
  end
 end
 alert(g,dt)
end
return D
