package.path='scripts/?.lua;'..package.path
local E=require('game.Expedition')
local C=require('game.Career')
local K=require('game.FieldKit')
local S=require('game.Supplies')
local AI=require('game.EnemyAI')
local T=require('game.Treasure')
local s,g
local function reset()
 s=C.fresh();g=E.new(1,s);g.foes={};g.packs={}
end
local function step(n)
 for i=1,n or 1 do E.step(g,1/60,{}) end
end
local total=0
for i=1,10 do
 g=E.new(i,C.fresh())
 assert(g.crates[1].kind=='vest' and g.crates[2].kind=='arms')
 local seen={}
 for _,b in ipairs(g.crates) do
  assert(g.terrain.route(g.p,b))
  seen[b.kind]=true;total=total+1
 end
 for _,k in ipairs({'arms','vest','aid','mod','rounds'}) do assert(seen[k]) end
 print('SUPPLY',i,#g.crates,'reachable')
end
assert(total==212)
reset()
local b=g.crates[1]
g.p.x,g.p.z=b.x,b.z;step(25);assert(g.supplying and not b.got)
g.p.x,g.p.z=0,-122;step(2);assert(g.supplyTime==0)
g.p.x,g.p.z=b.x,b.z;step(40);assert(b.got and g.kit.loot==1 and g.lootCount==0)
assert(not S.open(g,b) and T.dock(g))
local function hit(n)
 g.p.immune=0;g.bolts={{t=1,x=g.p.x,z=g.p.z,vx=0,vz=0,d=n}};step()
end
for i,a in ipairs(K.armor) do
 reset();S.grant(g,'vest',i)
 local k=g.kit;assert(k.rig==i and g.stats.rig==i and k.dur[i]==a[2])
 hit(40);assert(g.p.shield==20 and k.dur[i]==a[2] and g.p.hp==100)
 hit(40);local part=math.ceil(20*a[3]/100)
 assert(k.dur[i]==a[2]-part and g.p.hp==80+part)
 assert(K.action(g,'vest',i) and K.action(g,'vest',i) and k.dur[i]==a[2]-part)
 k.dur[i]=3;hit(10);assert(k.dur[i]==0 and g.stats.rig==0 and g.p.hp==73+part)
 S.grant(g,'aid',7);assert(K.action(g,'use',7) and k.dur[i]==math.min(a[2],60) and g.stats.rig==i)
 if i==6 then E.step(g,1/60,{pulse=true});assert(k.dur[i]==72) end
end
print('ARMOR 6 suits / shield overflow / durability break / no swap refill / repair / pulse PASS')
reset()
for i=5,6 do
 S.grant(g,'aid',i);assert(not K.action(g,'use',i) and g.kit.stock[i]==1)
end
hit(95);assert(K.action(g,'use',5) and g.p.hp==100)
assert(K.action(g,'use',6) and g.p.shield==55)
local function foe(kind,x)
 local v=AI.spawn(g,g.p.x+x,g.p.z+2,kind);v.cd=100;return v
end
for i=1,4 do
 reset();S.grant(g,'rounds',i);g.kit.stock[i]=2
 assert(K.action(g,'use',i));step(2);assert(g.kit.stock[i]==2)
 local v=foe(i==1 and 'shell' or 'gunner',0);local other=foe('gunner',2)
 step();assert(g.kit.stock[i]==1)
 if i==1 then assert(v.plating==102)
 elseif i==2 then g.fire=10;step(32);assert(v.hp<119)
 elseif i==3 then assert(other.hp<other.max)
 else assert(v.chill);g.fire=0;step();assert(v.stun>0) end
 g.fire=0;step();assert(g.kit.ammo==0 and g.kit.stock[i]==0)
end
print('AMMO 4 payloads / AP wear 78 / burning / splash / freeze / auto fallback PASS')
reset()
for id=1,9 do
 for tier=1,6 do
  S.grant(g,'arms',id,tier);assert(K.action(g,'gun',id))
  assert(g.stats.tier==tier and g.stats.gun==id and g.base==g.stats.dmg)
  assert(g.stats.dmg==math.floor(26*C.weapons[id][5]*(1+.1*(tier-1))+.5))
 end
end
K.action(g,'gun',1);g.ammo=3
K.action(g,'gun',7);S.grant(g,'rounds',2);assert(not K.action(g,'use',2))
K.action(g,'gun',1);assert(g.ammo==3)
for i=1,3 do
 S.grant(g,'mod',i);K.action(g,'mod',i)
 assert(g.kit.chip==i)
 if i==1 then assert(g.stats.dmg==45)
 elseif i==2 then assert(g.stats.mag==33 and g.stats.reload<1)
 else assert(g.stats.delay<.175 and g.stats.mag==24) end
end
print('WEAPON 54 quality variants / 3 exclusive mods / switch retains mag PASS')
S.grant(g,'vest',3);S.grant(g,'aid',5)
assert(T.dock(g));g.phase='lost'
assert(not C.reward(s,g) and s.rig==0 and s.own9==0 and s.supply5==0)
g.phase='win';g.cargoOnly=true;assert(C.reward(s,g) and not C.reward(s,g))
assert(s.rig==3 and s.chip==3 and s.own9==1 and s.tier9==6 and s.sun==0 and s.supply5==1)
assert(C.validate(s));s.pack5=1;s.pack2=1;local stored=s.supply2
g=E.new(1,s)
assert(not K.pack(g,s,function() return false end) and s.supply5==1 and g.kit.stock[5]==0)
assert(K.pack(g,s,function() return true end));assert(s.supply5==0 and g.kit.stock[5]==1 and g.kit.stock[2]==20)
g.p.hp=40;assert(K.action(g,'use',5));g.phase='win';assert(C.reward(s,g))
assert(s.supply5==0 and s.supply2==stored and s.sun==1)
local old=C.fresh();for k in pairs(K.limits) do old[k]=nil end
assert(C.validate(old) and old.rig==0);old.rig=3;assert(not C.validate(old))
old.rig=0;old.supply1=-1;assert(not C.validate(old))
reset();local v=foe('shell',0);v.hp=0;step()
local d=g.crates[#g.crates];assert(d.source=='shell');S.open(g,d);assert(g.kit.rig>0)
local n=#g.crates;v=foe('gunner',2);v.hp=0;v.summoned=true;step();assert(#g.crates==n)
local rand=math.random
math.random=function(a,b) return b or a end
S.open(g,{kind='elite'});math.random=rand
assert(g.kit.guns[9]==3)
print('KIT 212 containers / recovery / withdrawal rollback / early and normal win / death / legacy / elite / salvage PASS')
