-- Repeatable weapon comparisons using the real ruins terrain and combat loop.
package.path='scripts/?.lua;'..package.path
local C=require('game.Career')
local E=require('game.Expedition')
local AI=require('game.EnemyAI')
local Packs=require('game.Encounters')
local g
local function reset(gun)
 local save=C.fresh();save.gun=gun or 1;save['own'..save.gun]=1
 g=E.new(1,save);g.packs={};g.foes={};g.p.x=0;g.p.z=-125
 g.fire=gun and 0 or 100
end
local function spawn(k,x,z)
 local v=AI.spawn(g,x,z-125,k);v.cd=0;return v
end
local function run(n,cmd)
 for i=1,n do E.step(g,1/60,cmd or {});g.events={} end
end
local time={}
for gun=1,9 do
 reset(gun)
 assert(Packs.brood(g,{x=0,z=-119},18,AI.spawn)==18)
 for tick=1,900 do run(1);if g.kills==18 then break end end
 assert(g.kills==18 and g.p.hp>0)
 time[gun]=g.elapsed
 print(('BROOD %s 18 kills / %d attacks / %.2fs / hp %d shield %d'):format(g.stats.weapon,g.volley,g.elapsed,g.p.hp,g.p.shield))
end
assert(time[6]<time[1]/3 and time[9]<time[1] and time[3]>time[6]*5)
for _,gun in ipairs({1,3,8}) do
 reset(gun)
 local shell=spawn('shell',0,3);local breaks
 for tick=1,600 do
  run(1)
  if shell.plating==0 then breaks=breaks or g.volley else assert(shell.hp==shell.max) end
  if g.kills==1 then break end
 end
 assert(g.kills==1 and breaks==({[1]=16,[3]=1,[8]=2})[gun])
 print(('PLATE %s breaks on hit %d / kills on hit %d'):format(g.stats.weapon,breaks,g.volley))
end
reset()
local s=spawn('shell',0,4);run(1);assert(s.cast=='salute')
run(1,{pulse=true});assert(s.plating==0 and s.hp==66 and s.exposed and not s.warn)
run(110);assert(s.plating==0)
reset()
local b=spawn('brute',0,3);run(1)
assert(b.hp==680 and not b.plating and b.cast=='slam')
run(75);assert(b.exposed and g.p.shield==28)
g.fire=0;run(1);assert(b.hp==642)
reset()
b=spawn('brute',0,3);run(1);run(76,{x=1})
assert(b.exposed and g.p.shield==60)
print('HEAVY pulse cracks shell, slam hits and misses, punish damage 38 vs 26 passed')
reset(1)
local ward=spawn('ward',2,5);local ward2=spawn('ward',-2,5)
local ally=spawn('gunner',0,3);run(1)
assert(AI.shielded(ally) and ally.max-ally.hp==10 and not ward.protector)
AI.interrupt(ward,3.5);run(1);assert(ally.protector==ward2)
ward2.hp=0;g.fire=0;run(1);assert(not AI.shielded(ally) and ally.max-ally.hp==36)
g.fire=100;run(220);assert(AI.shielded(ally))
run(1,{pulse=true});assert(ward.stun>3 and not AI.shielded(ally))
reset()
ward=spawn('ward',2,4);ally=spawn('gunner',0,3)
local base=g.terrain;g.terrain=setmetatable({clear=function() return false end},{__index=base})
AI.links(g);assert(not AI.shielded(ally))
print('WARD 60% protection, no stacking or wall links, replacement, destruction and pulse passed')
reset()
local bug=spawn('volatile',0,2);local other=spawn('gunner',2,3);other.stun=2
run(1);assert(bug.cast=='detonate');run(65)
assert(g.p.shield==39 and other.hp==30 and g.kills==0 and #g.bombs==0)
reset(3)
spawn('volatile',0,2);g.fire=0;run(1)
assert(#g.bombs==1 and g.kills==1);run(1,{pulse=true});run(60)
assert(#g.bombs==0 and g.p.shield==60)
reset(3)
spawn('volatile',0,2);spawn('volatile',0,5);run(1);g.fire=100
assert(#g.bombs==1);run(53);assert(#g.bombs==1 and g.kills==2 and g.p.shield==39)
run(54);assert(#g.bombs==0 and g.p.shield==18)
print('BLAST timed self-detonation, collateral, disarm and delayed chain passed')
reset(1)
local sac=spawn('splitter',0,3);sac.hp=23;sac.guard={}
run(1);assert(#g.foes==6)
for _,m in ipairs(g.foes) do assert(m.guard==sac.guard and m.kind=='mite' and g.terrain.depth(m.x,m.z)>.24) end
assert(Packs.brood(g,sac,24,AI.spawn)==20 and #g.foes==26)
assert(Packs.brood(g,sac,10,AI.spawn)==0)
reset()
sac=spawn('splitter',0,3);sac.hp=100;run(1,{pulse=true})
assert(#g.foes==0 and g.kills==1)
print('SPLIT six guard offspring, 26 local cap, pulse finisher passed')
-- A dying guard must hand its chest lock to the brood. Killing it away
-- from the chest or returning later must never grant a second reward.
g=E.new(6,C.fresh())
local guard
for _,p in ipairs(g.packs) do if p.box and p.roles:find('p',1,true) then guard=p end end
assert(guard and not guard.box.got)
local box=guard.box
g.p.x,g.p.z=box.x,box.z;g.foes={};g.fire=100
Packs.wake(g,guard,AI.spawn);g.packs={}
for _,u in ipairs(g.foes) do assert(u.guard==box);u.hp=0 end
run(2);assert(#g.foes==6 and not box.got)
for _,u in ipairs(g.foes) do assert(u.guard==box);u.hp=0 end
run(5);assert(box.got and g.opened==1 and g.lootCount==1)
run(30);assert(g.opened==1 and g.lootCount==1)
print('GUARD hive vault stays locked through split, pays once after clear')
local seen={}
for i=1,10 do
 local site=E.new(i,C.fresh());local groups=0
 for _,p in ipairs(site.packs) do
  if p.roles:find('*',1,true) then groups=groups+1 end
  if not p.awake then Packs.wake(site,p,AI.spawn) end
 end
 assert(groups>0)
 for _,e in ipairs(site.foes) do
  seen[e.kind]=true
  if e.kind=='mite' then assert(e.hp<=26 and site.terrain.depth(e.x,e.z)>.23) end
 end
 print('SITE',site.map.name,'broods',groups,'all loaded actors',#site.foes)
end
for _,k in ipairs({'mite','shell','brute','ward','splitter','volatile'}) do assert(seen[k],k) end
print('ARCHETYPES 6 roles, 9 weapons, 10 sites PASS')
