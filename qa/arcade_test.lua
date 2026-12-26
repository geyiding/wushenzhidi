package.path='scripts/?.lua;'..package.path
local Arcade=require('game.Arcade')
local C=require('game.Career')
local E=require('game.Expedition')
local T=require('game.Treasure')
local AI=require('game.EnemyAI')
local function step(g,m,duration)
 for i=1,math.ceil(duration*60) do Arcade.tick(g,m,1/60) end
end
local s=C.fresh()
for id=1,10 do
 local g=E.new(id,s);assert(#g.machines==4)
 local labels={}
 for i,m in ipairs(g.machines) do
  assert(m.order==i and m.kind==({1,2,3,1})[i] and g.terrain.route(g.p,m))
  assert(g.terrain.depth(m.x,m.z)>2.3)
  labels[i]=('%.0f,%.0f'):format(m.x,m.z)
  Arcade.prepare(g,m)
  if m.kind==1 then
   for _,v in ipairs(m.symbols) do assert(v.site==id) end
  end
 end
 print('ARCADE routes',id,g.map.name,table.concat(labels,' / '))
end
local function setup(i)
 local g=E.new(1,s);g.foes={};local m=g.machines[i]
 g.p.x,g.p.z=m.x,m.z
 assert(Arcade.scan(g)==m)
 Arcade.prepare(g,m)
 return g,m
end
for i=1,5 do for j=1,5 do for k=1,5 do
 local g={id=1,bag={},lootCount=0,value=0,events={}}
 local m={kind=1,state='choice',reels={i,j,k}}
 Arcade.prepare(g,m);m.reels={i,j,k}
 local chosen=m.symbols[i==k and i or j]
 local qty=i==j and j==k and 3 or (i==j or i==k or j==k) and 2 or 1
 Arcade.input(g,m,'collect');Arcade.input(g,m,'collect');step(g,m,1.4)
 assert(m.item==chosen and g.bag[chosen.id]==qty and g.value==qty*chosen.price and g.lootCount==qty)
 Arcade.input(g,m,'primary');step(g,m,3)
 assert(g.lootCount==qty)
end end end
print('ARCADE all 125 payouts, pairs, triples, middle fallback and repeat protection PASS')
local skipRun,skip=setup(1)
skip.reels={1,1,3};skip.state='choice'
Arcade.input(skipRun,skip,'collect')
Arcade.leave(skipRun,skip);Arcade.leave(skipRun,skip);step(skipRun,skip,1.6)
assert(skip.done and skipRun.lootCount==2)
print('ARCADE skip accepted delivery and immediate exit pays once PASS')
for selected=1,3 do
 local g,m=setup(4)
 Arcade.input(g,m,'primary');step(g,m,.62);local t=m.t
 Arcade.prepare(g,m);assert(m.t==t and m.spins==1)
 -- Control the first landing so a triple cannot skip the optional reroll.
 for j=1,3 do m.turns[j]=10 end
 step(g,m,2.2);assert(m.state=='choice' and not m.done)
 Arcade.input(g,m,'reel'..selected);local prev={table.unpack(m.reels)}
 Arcade.input(g,m,'primary');Arcade.input(g,m,'primary')
 step(g,m,2.6);assert(m.done and m.spins==2 and not Arcade.scan(g))
 for i=1,3 do if i~=selected then assert(prev[i]==m.reels[i]) end end
 assert(T.dock(g));g.phase='lost';assert(not C.reward(s,g) and not T.seen(s,m.item))
 g.phase='win';g.cargoOnly=true;local copy=C.fresh()
 assert(C.reward(copy,g) and not C.reward(copy,g) and copy['stock'..m.item.id]==m.amount and C.validate(copy))
end
print('ARCADE all hold positions / resume / cargo-only banking / loss PASS')
for n=0,3 do
 local g,m=setup(2)
 Arcade.input(g,m,'primary')
 for j=1,3 do
  assert(m.state=='sweep');m.t=j<=n and math.pi/m.speed or .25
  Arcade.input(g,m,'primary');step(g,m,.69)
 end
 if n==0 then assert(m.retry and not m.done and g.kit.loot==0)
 else assert(m.done and m.hits==n and m.perfect==n and g.kit.loot==1) end
end
print('ARCADE timing / reversed sweep / zero retry / graded rewards PASS')
local g,m=setup(3)
Arcade.input(g,m,'primary');step(g,m,4);assert(m.state=='input')
local first=m.pattern[1]
Arcade.input(g,m,'replay');step(g,m,4);assert(first==m.pattern[1])
Arcade.input(g,m,'pad'..(first%4+1));assert(m.errors==1 and m.state=='wrong')
step(g,m,5);assert(m.index==1)
for _,v in ipairs(m.pattern) do Arcade.input(g,m,'pad'..v) end
assert(m.done and g.lootCount==1 and m.item.site==1)
g,m=setup(1);g.timer=50;assert(not Arcade.scan(g));g.timer=nil
g.boarding=1;assert(not Arcade.scan(g));g.boarding=nil
AI.spawn(g,m.x,m.z,'brute');assert(not Arcade.scan(g))
g.foes={};assert(Arcade.scan(g)==m)
print('ARCADE replay / recover from error / countdown / hostile / boarding gates PASS')
