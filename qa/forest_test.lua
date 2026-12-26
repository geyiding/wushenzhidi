-- Run with Lua 5.4 from the project root. Uses movement and skill input only.
package.path='scripts/?.lua;'..package.path
local Explore=require('game.Exploration')
local E=require('game.Expedition')
local C=require('game.Career')
local s=C.fresh();s.sun=1;s.void=1
local g=E.new(5,s)
local F=g.terrain
local function validate()
 local n,x0,x1,z0,z1=0,200,-200,200,-200
 for j=-170,170 do for i=-190,190 do if F.depth(i,j)>.39 then
  n=n+1;x0=math.min(i,x0);x1=math.max(i,x1);z0=math.min(j,z0);z1=math.max(j,z1)
 end end end
 local q={{g.p.x,g.p.z}};local seen={[g.p.x*1000+g.p.z]=true}
 local i=1
 while q[i] do
  local p=q[i];i=i+1
  for _,d in ipairs({{0,1},{1,0},{-1,0},{0,-1}}) do
   local x,z=p[1]+d[1],p[2]+d[2];local k=x*1000+z
   if not seen[k] and F.depth(x,z)>.39 and F.depth((x+p[1])/2,(z+p[2])/2)>.39 then
    q[#q+1]={x,z};seen[k]=true
   end
  end
 end
 print('FOREST reachable 1m samples',#q,'of',n,'bounds',x0,x1,z0,z1)
 assert(#q>40000 and #q>n*.999)
 for _,v in ipairs(g.map.rooms) do assert(F.route(g.p,{x=v[1],z=v[2]})) end
 for _,list in ipairs({g.stations,g.chests,g.keys,{g.escape}}) do for _,v in ipairs(list) do
  assert(F.depth(v.x,v.z)>1.8 and F.route(g.p,v))
 end end
 assert(not Explore.travel(g,2));assert(not Explore.travel(g,1))
 local old=C.fresh();old.forestMask=nil;old.forestBest=nil;old.box5=1;old.best5=23
 assert(C.validate(old).forestMask==1 and C.best(old,5)==0 and old.best5==23)
 local broken=C.fresh();broken.forestMask=256;assert(not C.validate(broken))
 local abandoned=E.new(5,s);abandoned.phase='lost';abandoned.mask=255
 assert(not C.reward(s,abandoned) and s.forestMask==0)
end
validate()
local function drive(to,stop,label)
 local path=assert(F.route(g.p,to));local t=g.elapsed
 while not stop() do
  local v=assert(F.waypoint(g.p,path));local dx,dz=v.x-g.p.x,v.z-g.p.z
  if dx^2+dz^2<.28 then dx,dz=0,0 end
  local cmd={x=dx,z=dz,pulse=g.prompt~=nil or g.target~=nil}
  for _=1,4 do E.step(g,1/60,cmd) end
  if g.reveal then g.reveal=false end
  g.events={}
  assert(g.phase~='lost' and g.elapsed-t<100 and F.depth(g.p.x,g.p.z)>=.38,
   label..' failed '..g.phase..' at '..g.p.x..','..g.p.z..' heading '..v.x..','..v.z)
 end
 print('FOREST',label,math.ceil(g.elapsed),g.kills,g.p.hp,g.opened,g.count)
end
local function box(i)
 local v=g.chests[i]
 if v.lock then
  drive(v,function() return (v.x-g.p.x)^2+(v.z-g.p.z)^2<1 end,'reach lock')
  for attempt=1,8 do
   if v.lock.solved then break end
   local q=v.lock
   local n=q.order[q.step+1]
   if v.kind=='lights' then
    local answer={[0]=2,3,1,2,1,1,2}
    n=answer[q.lit]
   end
   if q.contact==n then drive(v,function() return not q.contact end,'release') end
   drive(q.plates[n],function() return q.solved or q.contact==n end,'plate '..n)
  end
  assert(v.lock.solved)
 end
 drive(v,function() return v.got end,'cache '..i)
end
local function key(i)
 local v=g.keys[i];drive(v,function() return v.got end,'spore '..i)
end
local function station(i)
 local v=g.stations[i];drive(v,function() return v.active end,'waystone '..i)
end
box(2);key(1);box(8);station(2);box(1);key(4);box(5);station(4);box(6)
key(5);box(7);station(3);box(4);key(2);box(3);station(5);key(3)
drive(g.loot,function() return g.phase=='evac' end,'seed')
drive(g.escape,function() return g.phase=='win' end,'evac')
assert(g.mask==255 and g.count==5 and g.cache.got and s.forestMask==0)
local r=assert(C.reward(s,g));assert(not C.reward(s,g))
assert(s.forestMask==255 and s.box5==1 and s.seed==1 and C.discovered(s.forestMask)==8)
assert(C.best(s,5)==math.ceil(g.elapsed))
assert(r.coins==210+g.kills*6+595 and r.metal==21)
local revisit=E.new(5,s)
for _,b in ipairs(revisit.chests) do assert(b.known and not b.got and not b.found) end
assert(C.validate(s) and C.open(s,7))
print('FOREST PASS: 5 spores, 8 chests, 5 waystones, seed, extraction and revisit',r.coins,r.metal)
