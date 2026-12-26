-- Deterministic combat fixtures. The separate campaign run uses real routes.
package.path='scripts/?.lua;'..package.path
local C=require('game.Career')
local AI=require('game.EnemyAI')
local E=require('game.Expedition')
local s=C.fresh()
local g=E.new(1,s)
local base=g.terrain
local function reset()
 g.terrain=base;g.foes={};g.bolts={};g.fields={};g.events={};g.fx={}
 g.p.x,g.p.z=0,-125;g.p.hp=100;g.p.shield=60;g.p.immune=0
 g.step=nil;g.elapsed=0;g.slow=0;g.fire=100;g.reload=0;g.ammo=24;g.pulse=0
 g.nextCast=nil;g.phase='keys';g.boss=nil;g.mode='keys';g.focus=nil;g.target=nil
 g.kills=0;g.volley=0;g.burst=0;g.dash=0;g.packs={}
end
local function spawn(kind,x,z)
 local v=AI.spawn(g,x,-125+z,kind);v.cd=0;return v
end
local function run(n,c)
 for i=1,n do E.step(g,1/60,c or {}) end
end
reset()
local d=spawn('drone',0,3);run(1);assert(d.cast=='rush')
run(70);assert(g.p.shield==49 and d.exposed)
reset()
local gun=spawn('gunner',0,7);gun.cd=.5;run(20);assert(math.abs(gun.x)>.25)
run(43);assert(gun.cast=='volley');run(42);assert(#g.bolts==3)
print('BATTLE flanking drone and three-shot strafe passed')
reset()
local r=spawn('ram',0,5);run(1);assert(r.cast=='rush' and AI.armored(r,g.p))
g.fire=0;run(1);assert(r.max-r.hp==9)
run(1,{pulse=true});assert(r.stun>1 and not r.warn and r.exposed and not r.rushing)
g.fire=0;local hp=r.hp;run(1);assert(hp-r.hp==38)
reset()
g.terrain=setmetatable({depth=function(x,z) return z+127 end},{__index=base})
r=spawn('ram',0,5);run(1);local line=r.lines[1];assert(line.w>=-126.61)
run(55,{x=1});run(34);assert(r.exposed>1.8 and r.z>=-126.61 and g.p.shield==60)
print('BATTLE ram frontal reduction, pulse interruption, sidestep, collision and punish passed')
reset()
local sniper=spawn('sniper',0,8);run(1);assert(sniper.cast=='laser')
run(76);assert(g.p.shield==37)
reset()
sniper=spawn('sniper',0,8);run(1);local fixed=sniper.lines[1].u;run(20,{x=1});assert(sniper.lines[1].u==fixed)
run(57);assert(g.p.shield==60)
reset()
local mortar=spawn('mortar',0,7);run(1);assert(mortar.cast=='mortar');run(74);assert(g.p.shield==43)
reset()
mortar=spawn('mortar',0,7);run(2);run(70,{x=1});assert(g.p.shield==60)
print('BATTLE sniper and mortar locked hits and movement evasion passed')
reset()
local patient=spawn('ram',-3,4);patient.hp=85;patient.stun=5
local medic=spawn('medic',1,3);run(1);assert(medic.healing==patient)
run(72);assert(patient.hp>85 and medic.cd>3)
reset()
patient=spawn('ram',-3,4);patient.hp=85;patient.stun=5
medic=spawn('medic',1,3);run(1);AI.interrupt(medic,1.3);run(75);assert(patient.hp==85 and not medic.healing)
reset()
d=spawn('drone',1,0);sniper=spawn('sniper',0,7);run(1);assert(g.target==d)
assert(E.focus(g,sniper.id));run(1);assert(g.target==sniper)
sniper.x=11;run(1);assert(g.target==d and g.focus==sniper)
E.cycle(g);assert(not g.focus);E.cycle(g);assert(g.focus==d)
d.hp=0;run(1);assert(not g.focus)
print('BATTLE heal, interruption, focus fallback, cycling and dead target passed')
reset()
local c=spawn('courier',2,0);run(15);assert(c.x>2 and c.escapeAt)
local n=g.lootCount;run(540);assert(#g.foes==0 and g.kills==0 and g.lootCount==n)
reset()
c=spawn('courier',3,0);c.hp=1;g.fire=0;run(3)
assert(g.lootCount==n+1 and g.find.site==g.id and g.kills==1 and g.find.grade>=2)
print('BATTLE courier flight and local drop exactly once passed')
for _,mode in ipairs({'keys','cold','vent','final'}) do
 reset();g.mode=mode;g.phase='boss';g.boss=spawn('titan',0,7)
 run(1)
 if mode=='keys' then assert(g.boss.cast=='sand' and #g.boss.mark==3)
 elseif mode=='cold' then assert(g.boss.cast=='ring');run(70);assert(#g.bolts==12)
 elseif mode=='vent' then assert(g.boss.cast=='fire');run(80);assert(#g.fields>0)
 else
  assert(g.boss.cast=='laser' and #g.boss.lines==3)
  g.keys={{x=-7,z=-125},{x=7,z=-125}}
  g.boss.hp=g.boss.max/2+1;g.fire=0;run(1)
  assert(g.boss.locked and not g.boss.warn and #g.foes==3)
  g.foes[2].hp=0;g.foes[3].hp=0;run(1)
  assert(not g.boss.locked and g.phase=='boss')
 end
end
reset()
g.mode='cold';g.phase='boss';g.boss=spawn('titan',0,6);g.boss.turn=1;run(81)
assert(g.slow>0 and #g.fields>0);g.boss.stun=10;run(224);assert(g.slow==0 and #g.fields==0)
print('BATTLE four boss patterns, half-health shield transition, frost and expiry passed')
