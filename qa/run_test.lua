-- Keep seeded logic tests independent of the persistent game profile.
package.path='scripts/?.lua;'..package.path
local C=require('game.Career')
local E=require('game.Expedition')
local R=require('game.RunRules')
local I=require('game.Imprints')
local AI=require('game.EnemyAI')
local D=require('game.Director')
local K=require('game.FieldKit')
local T=require('game.Treasure')
local S=require('game.Supplies')
local Arcade=require('game.Arcade')
math.randomseed(40627)
local function check(name) print('RUNS',name,'PASS') end
local s=C.fresh()
local old=C.fresh()
old.tier2=5;old.own2=1;old.sun=1;old.stock1=1;old.book1=1
for k in pairs(old) do if k:match('^trait') or k:match('^spare') or k:match('^rank') or k:match('^clue') then old[k]=nil end end
old.provisioned=nil;old.locker=nil;old.cargoLv=nil;old.jobsDone=nil
assert(C.validate(old) and old.provisioned==1 and old.own2==1 and old.stock1==1 and old.tier2==5)
assert(R.unlocked(old,1)==2 and R.unlocked(old,2)==1)
old.trait2=13;assert(not C.validate(old));old.trait2=0;assert(C.validate(old))
local g=E.new(1,s,{rank=3,contract=1})
assert(g.rank==1 and not R.purchase(s,1))
s.coins=9999;s.metal=100
for n=1,3 do assert(R.purchase(s,1)) end
assert(not R.purchase(s,1) and R.capacity(s)==28 and R.purchase(s,2) and not R.purchase(s,2))
check('migration / bad mask / lock / upgrade price + cap')
s=C.fresh();s.locker=1
g=E.new(1,s);T.award(g,T.items[1],4,true);T.award(g,T.items[2],12,true)
g.secured=1;T.award(g,T.items[15],1,true);local p=T.plan(g)
assert(p.swap.cost==12 and g.lootCount==16)
assert(T.resolve(g,true) and g.bag[1]==1 and g.bag[15]==1 and g.used==16 and not T.remove(g,1,1))
assert(g.value==4+12*6+4200 and g.lootCount==14)
T.award(g,T.items[14],1,true);assert(T.resolve(g,false) and not g.bag[14])
assert(T.insure(s,g) and not T.insure(s,g) and s.stock1==1 and s.stock15==0)
g.phase='lost';assert(not C.reward(s,g));assert(C.validate(s))
check('16 slots / minimum value exchange / refusal / protected item / loss')
s=C.fresh()
for i=1,6 do s['vest'..i]=1 end;s.rig=2;s.chip=1;s.mod1=1;s.mod2=1
for i=2,9 do s['own'..i]=1 end;s.gun=6
g=E.new(1,s);assert(g.kit.guns[1] and g.kit.guns[6] and not g.kit.guns[2])
assert(g.kit.dur[2] and not g.kit.dur[1] and not g.kit.mods[2])
assert(not K.action(g,'vest',1) and not K.action(g,'gun',2))
for tier=1,6 do for j=1,80 do local mask=I.roll(tier);assert(I.count(mask)==I.slots[tier]) end end
S.grant(g,'arms',6,6);S.grant(g,'arms',6,6);assert(g.kit.spares[6]>0)
g.phase='win';assert(C.reward(s,g) and s.trait6>0 and s.spare6>0 and C.validate(s))
local oldTrait=s.trait6;local oldSpare=s.spare6
s.coins=0;assert(not I.reforge(s,6) and s.spare6==oldSpare)
s.coins=1000;s.metal=2;assert(I.reforge(s,6));assert(s.coins==515 and s.metal==0 and oldTrait==s.trait6 and s.spare6~=oldSpare)
check('starting gear limited / affix capacity / same-tier reroll / reforge')
local function fight(mask)
 local prof=C.fresh();prof.tier1=6;prof.trait1=mask
 local run=E.new(1,prof);run.foes={};run.packs={};run.p.hp=68;run.p.shield=20
 local v=AI.spawn(run,run.p.x,run.p.z+3,'gunner')
 v.stun=5;return run,v
end
local function shot(g) E.step(g,1/60,{}) end
for i,v in ipairs(I.list) do
 local run,u=fight(1<<(i-1));assert(run.stats[v[3]]==true)
 local expected=run.stats.dmg
 if i==1 then assert(run.stats.delay<.175)
 elseif i==2 then D.promote(run,u,1);shot(run);assert(u.max-u.hp==math.ceil(expected*1.4))
 elseif i==3 then u.hp=45;shot(run);assert(u.hp<=0)
 elseif i==4 then u.hp=1;shot(run);assert(run.p.hp==71)
 elseif i==5 or i==8 then
  local b=AI.spawn(run,u.x+1.5,u.z,'gunner');run.volley=i==5 and 2 or 4;shot(run);assert(b.hp<b.max)
 elseif i==6 then run.volley=3;shot(run);assert(u.chill)
 elseif i==7 then run.volley=2;shot(run);assert(u.burn==4)
 elseif i==9 then u.hp=1;shot(run);assert(run.p.shield==26)
 elseif i==10 then E.step(run,1/60,{dash=true});assert(u.max-u.hp==math.ceil(expected*1.45))
 elseif i==11 then u.kind='shell';u.plating=180;shot(run);assert(u.plating==180-expected*3)
 elseif i==12 then run.pulse=2;u.hp=1;shot(run);assert(run.pulse<1.7) end
end
check('all 12 traits in actual weapon simulation')
local function dist(g,b) return math.sqrt((b.x-g.p.x)^2+(b.z-g.p.z)^2) end
local profile=C.fresh();local starter=E.new(1,profile)
for i=1,2 do S.open(starter,starter.crates[i]) end
assert(starter.crates[1].intro and starter.crates[2].intro)
starter.phase='win';starter.cargoOnly=true;C.reward(profile,starter)
local count=0
for n=1,20 do
 local run=E.new(1,profile)
 for _,list in ipairs({run.crates,run.machines,run.stashes,run.chests}) do
  for _,b in ipairs(list) do if dist(run,b)<=12 then count=count+1 end end
 end
 assert(not T.dock(run))
end
assert(count==0);check('20 repeat landings at ruins / no loot within 12 m')
local explored=0;local seen={};local variations=0;local total=0
for id,m in ipairs(E.planets) do
 local last
 for j=1,4 do
  local run=E.new(id,profile);local f=run.terrain
  assert(#run.machines==4 and #run.incidents==3)
  local fp={}
  for i,o in ipairs(run.incidents) do
   seen[o.def.id]=true;assert(f.route(run.p,o));explored=explored+1
   fp[i]=o.def.id..o.x..o.z
  end
  for _,b in ipairs(run.crates) do assert(f.route(run.p,b));total=total+1 end
  fp=table.concat(fp)
  if last and fp~=last then variations=variations+1 end
  last=fp
 end
end
assert(variations==30);for _,d in ipairs(R.events) do assert(seen[d.id]) end
print('RUNS routes',explored,'event markers',total,'crates',variations,'changed runs')
for _,spec in ipairs(R.events) do
 local run=E.new(1,C.fresh(),{contract=3});local o=run.incidents[1];o.def=spec
 run.foes={};run.packs={};run.p.x=o.x;run.p.z=o.z
 D.tick(run,.01)
 if spec.trade then
  local empty=D.offer(run);assert(empty and not D.exchange(run,empty,1))
  T.award(run,T.items[1],2,true);run.secured=1;assert(#D.offer(run).fee==1)
  T.award(run,T.items[2],1,true)
  local quote=D.offer(run);assert(D.exchange(run,quote,2) and not D.exchange(run,quote,2))
  assert(run.bag[1]==1 and run.used==1 and run.resolved==1 and run.kit.guns[o.offers[2]])
 else
 assert(D.start(run) and not D.start(run));assert(#run.foes>0)
 for i=1,3 do
  for _,v in ipairs(run.foes) do v.hp=0 end
  shot(run)
  if spec.hold and i==1 then
   assert(not o.done);D.tick(run,8.1)
  end
 end
 assert(o.done and run.resolved==1 and select(2,R.progress(run)),spec.id)
 assert(not D.start(run) and run.heat>=2)
 end
 check('event '..spec.id)
end
local prof=C.fresh();g=E.new(1,prof,{contract=4});g.kills=20;g.usedMed=true
assert(not select(2,R.progress(g)))
D.raise(g,15);assert(g.heat==5 and #g.waves==4)
for i=1,4 do g.elapsed=i*20;D.tick(g,.01);D.tick(g,2.1) end
local boss=false
for _,v in ipairs(g.foes) do if v.wild then boss=true end end
assert(boss);check('heat thresholds and wild boss / no-med contract')
for rank=1,3 do
 g=E.new(1,prof,{rank=3,contract=3});assert(g.rank==rank)
 g.resolved=1;g.phase='win';local reward=C.reward(prof,g)
 assert(reward and not C.reward(prof,g) and prof.rank1==rank and prof.jobsDone==rank)
end
assert(prof.clue1==6)
g=E.new(1,prof,{rank=3,contract=3});assert(not D.descend(g))
for _,o in ipairs(g.incidents) do o.done=true end
g.resolved=3;assert(D.descend(g) and g.depth==2 and #g.incidents==3 and not D.descend(g))
g.resolved=4;g.phase='win';g.cargoOnly=true;local last=prof.sun
assert(C.reward(prof,g) and prof.sun==last and g.bounty==396 and prof.stock15==1 and g.researched)
assert(C.validate(prof))
g=E.new(1,prof);g.phase='win';g.resolved=3;C.reward(prof,g);assert(prof.stock15==1)
check('difficulty unlock / deep run / early extraction / local red research once')
