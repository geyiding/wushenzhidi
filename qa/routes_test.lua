-- Lua 5.4. Run in the project root. No position or stat writes during traversal.
package.path='scripts/?.lua;'..package.path
local C=require('game.Career')
local E=require('game.Expedition')
local Explore=require('game.Exploration')
local s=C.fresh()
local function move(g,target,done,tag)
 local t=g.elapsed;local f=g.terrain;local path=assert(f.route(g.p,target),tag)
 while not done() do
  local p=g.p
  if target==g.car or target==g.boss then
   if (target.x-path[1].x)^2+(target.z-path[1].z)^2>2 then path=assert(f.route(p,target)) end
  end
  local v=f.waypoint(p,path)
  local dx,dz=v.x-p.x,v.z-p.z
  local d=(target.x-p.x)^2+(target.z-p.z)^2
  if d<.32 or g.phase=='boss' and target==g.boss and d<28 and g.target==target then dx,dz=0,0 end
  local cmd={x=dx,z=dz,pulse=g.target~=nil or target.kind=='seal' and d<10}
  if g.mode=='vent' and g.phase=='keys' and not target.kind then cmd.pulse=d<6 end
  if g.phase=='boss' and g.boss.mark and g.boss.warn<.55 and g.boss.warn>.34 and g.dash==0 then
   cmd.x=0;cmd.z=p.z>target.z and 1 or -1;cmd.dash=true
  end
  for _=1,4 do E.step(g,.0165,cmd) end
  if g.reveal then g.reveal=false end
  g.events={}
  assert(g.phase~='lost' and g.elapsed-t<190 and f.depth(p.x,p.z)>.38,
   ('site %d %s %s t=%.1f (%d,%d) goal %.1f,%.1f next %.1f,%.1f %s'):format(g.id,tag,g.phase,g.elapsed,math.floor(p.x),math.floor(p.z),target.x,target.z,v.x,v.z,g.prompt or ''))
 end
end
local function solve(g,b)
 local q=b.lock
 if not q then return end
 local function plate(i)
  move(g,q.plates[i],function() return q.contact==i or q.solved end,'plate '..i)
 end
 -- Discover the cage, check it really stays shut on contact.
 move(g,b,function() return (g.p.x-b.x)^2+(g.p.z-b.z)^2<1 end,'locked chest')
 assert(not b.got and b.found and not q.solved)
 if b.kind=='lights' then
  for _=1,4 do
   if q.solved then break end
   local n
   for j,k in ipairs({3,7,6}) do if q.lit~k==7 then n=j end end
   if not n then
    for j,k in ipairs({3,7,6}) do for _,a in ipairs({3,7,6}) do if q.lit~k~a==7 then n=j end end end
   end
   n=n or 1
   if q.contact==n then move(g,b,function() return q.contact==nil end,'release') end
   plate(n)
  end
 else
  if b.kind=='order' then
   plate(q.order[2]);assert(q.step==0 and not q.solved)
  else
   plate(1)
   for _=1,370 do E.step(g,1/60,{}) end
   assert(q.step==0 and not q.solved and not b.got)
   move(g,b,function() return q.contact==nil end,'release')
  end
  for _,i in ipairs(q.order) do plate(i) end
 end
 assert(q.solved and not b.got)
end
local function areaFromLanding(g)
 local f=g.terrain;local start=g.p
 local q={{start.x,start.z}};local seen={[start.x*1000+start.z]=true}
 local dirs={{1,0},{-1,0},{0,1},{0,-1}}
 local i=1
 while q[i] do
  local p=q[i];i=i+1
  for _,d in ipairs(dirs) do
   local x,z=p[1]+d[1],p[2]+d[2];local key=x*1000+z
   if not seen[key] and f.depth(x,z)>.39 and f.depth(x-d[1]*.5,z-d[2]*.5)>.39 then
    seen[key]=true;q[#q+1]={x,z}
   end
  end
 end
 for _,list in ipairs({g.stations,g.chests,g.keys,{g.escape}}) do for _,v in ipairs(list) do
  assert(seen[v.x*1000+v.z] and f.route(start,v))
 end end
 return #q
end
local function run(id)
 local g=E.new(id,s);local m=g.map;local f=g.terrain
 local area=areaFromLanding(g)
 assert(area>=34000 and #g.stations==5 and #g.chests==8)
 for _,v in ipairs(g.map.rooms) do assert(f.route(g.p,{x=v[1],z=v[2]})) end
 if id==2 or id==4 then
  for i=2,#g.keys do assert(f.clear(g.keys[i-1],g.keys[i],1.2)) end
 end
 assert(not Explore.travel(g,2))
 for _,i in ipairs({2,3,1,4,5,6,7,8}) do
  local b=g.chests[i];local n=g.opened
  solve(g,b)
  move(g,b,function() return b.got end,'chest '..i)
  assert(g.opened==n+1 and not C.reward(s,g))
 end
 assert(g.mask==255 and s[m.maskKey]==0)
 for _=1,20 do
  if g.phase=='win' then break end
  local goal=E.goal(g);local phase,count=g.phase,g.count
  if g.timer then assert(not Explore.travel(g,1)) end
  move(g,goal,function() return g.phase~=phase or g.count~=count or g.phase=='win' end,'main '..phase)
 end
 assert(g.phase=='win' and g.opened==8)
 local r=assert(C.reward(s,g));assert(not C.reward(s,g))
 assert(s[m.maskKey]==255 and s['box'..id]==1 and C.best(s,id)>0)
 assert(r.coins==210+g.kills*6+g.earned and r.metal==3+g.alloy)
 assert(C.validate(s))
 print('ROUTES',id,m.name,area,math.ceil(g.elapsed),g.kills,g.p.hp,r.coins,r.metal,'PASS')
 assert(C.trade(s,'claim',id));if id<=5 then assert(C.trade(s,'upgrade',1)) end
 local revisit=E.new(id,s)
 for _,b in ipairs(revisit.chests) do assert(b.known and not b.got and not b.found) end
 assert(not Explore.travel(revisit,1))
 -- The landing must not accidentally grant a nearby chest.
 assert(revisit.opened==0 and revisit.mask==0 and revisit.earned==0)
end
print('map, location, connected samples (1m), seconds, kills, final hp, credits, alloy, status')
for id=1,10 do run(id) end
local old=C.fresh();old.box3=1;old.box5=1;old.forestMask=35;old.forestBest=211
for i,m in ipairs(E.planets) do if i~=5 then old[m.maskKey]=nil;old[m.timeKey]=nil end end
assert(C.validate(old) and old.survey3==1 and old.forestMask==35 and C.best(old,5)==211)
old.survey4=256;assert(not C.validate(old))
print('ROUTES 80 caches, 30 puzzles, 10 extractions, re-entry and old saves passed')
