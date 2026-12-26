-- Isolated visual fixtures with preset enemy positions, attack timers and damage.
-- The regular expedition simulation resolves every attack and interruption.
local Game=require('game.Game')
local D=require('ui.Draw')
local AI=require('game.EnemyAI')
local E=require('game.Expedition')
local HUD=require('ui.HUD')
local a,tag,f,site,route,arrived
local natural={ruins=1,basin=6,cannon=6}
function Start()
 tag='rush'
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 tag=tag:gsub('Mobile','')
 a=Game.start('ws_demo_qa_battle_')
 site=natural[tag] or ({final=9,cold=3,vent=7})[tag] or 1
 for i=1,site-1,2 do a.save[E.planets[i].icon]=1 end
 if tag=='cannon' then a.save.gun=6;a.save.own6=1 end
 a.screen='map';a.id=site
 Game.action(a,'launch')
 if site~=1 and not natural[tag] then
  local g=a.run
  g.p.x=g.map.center[1]-3;g.p.z=g.map.center[2]-5
  g.packs={}
 end
 f=0
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
local function spawn(k,x,z,cd)
 local g=a.run
 local v=AI.spawn(g,g.p.x+x,g.p.z+z,k)
 assert(g.terrain.depth(v.x,v.z)>.4,k)
 v.cd=cd or 0;return v
end
local function setup()
 local g=a.run
 g.elapsed=10;g.fire=20
 if tag=='brood' or tag=='armor' or tag=='tower' or tag=='bomb' or tag=='split' or tag=='shatter' then
  g.p.x,g.p.z=-7,-123;g.packs={}
 end
 if tag=='brood' then
  require('game.Encounters').brood(g,{x=g.p.x-4,z=g.p.z+6},18,AI.spawn)
 elseif tag=='armor' or tag=='shatter' then
  spawn('shell',-4,3);spawn('brute',3,1)
 elseif tag=='tower' then
  spawn('ward',0,5);spawn('gunner',5,2,1);spawn('shell',-5,2,2)
 elseif tag=='bomb' or tag=='split' then
  local bomb=spawn('volatile',-2,1);spawn('splitter',4,2)
  if tag=='split' then bomb.hp=0 end
 elseif tag=='rush' or tag=='break' then
  spawn('ram',-5,4);spawn('gunner',5,5,1.6);spawn('drone',6,-3,1.4)
 elseif tag=='mortar' then
  spawn('mortar',5,5);spawn('sniper',-7,1);spawn('drone',5,-3,2)
 elseif tag=='heal' then
  local ram=spawn('ram',-4,3,2);ram.hp=110
  spawn('medic',1,6);spawn('gunner',5,1,.23)
 elseif tag=='chase' then
  spawn('courier',3,2);spawn('drone',-5,1)
 elseif tag=='focus' then
  spawn('drone',-4,2,1.1);spawn('sniper',4,4,1.4)
 elseif tag=='final' or tag=='cold' or tag=='vent' then
  local boss=g.boss or spawn('titan',3,5)
  boss.cd=0;g.boss=boss;g.phase='boss'
  if tag=='cold' then boss.turn=1 end
  if tag=='final' then boss.split=true end
 elseif tag=='intel' or tag=='more' then Game.action(a,'pause')
 end
end
function TestUpdate()
 local cmd={}
 -- Traverse a real branch from spawn with movement commands only.
 if natural[tag] and a.screen~='landing' then
  local g=a.run;local pack=g.packs[site==1 and 2 or 1]
  if arrived then return end
  route=route or assert(g.terrain.route(g.p,pack))
  local v=g.terrain.waypoint(g.p,route)
  Game.update(a,.05,{x=v.x-g.p.x,z=v.z-g.p.z})
  if g.volley>=(tag=='cannon' and 1 or 3) then
   local n=0
   for _,u in ipairs(g.foes) do if u.kind=='mite' then n=n+1 end end
   assert(pack.awake and g.kills+n==(site==1 and 12 or 16))
   local W=require('game.World');local bodies=0
   for u,m in pairs(W.actors) do
    if u.kind=='mite' then assert(m.body.enabled and u.hp>0);bodies=bodies+1 end
   end
   assert(bodies==n and #W.mites==g.kills)
   for _,m in ipairs(W.mites) do assert(not m.body.enabled) end
   print('BATTLE '..tag..' branch passed, kills='..g.kills..' remaining='..n)
   arrived=true
  end
  return
 end
 if a.screen~='landing' then
  f=f+1
  if f==1 then setup() end
  if tag=='intel' or tag=='more' then
   if f==12 then Game.action(a,'pause') end
   if f==22 then Game.action(a,'intel');assert(a.screen=='intel') end
   if tag=='more' and f==32 then Game.action(a,'intelPage');assert(a.intelPage==2) end
  elseif tag=='focus' then
   if f==12 then
    local v=a.run.foes[2]
    local x,y=HUD.point(v.x,v.z,1.18)
    Game.pointer(a,44,x,y,true)
    assert(a.aimTap and a.aimTap.foe==v.id)
    Game.update(a,.025);assert(a.run.focus==v and a.run.target==v)
    print('BATTLE manual focus PASS');return
   end
  elseif (tag=='break' or tag=='shatter') and f==16 then
   cmd.pulse=true
  end
  if f==26 and tag=='break' then assert(a.run.foes[1].exposed) end
  if tag~='intel' and tag~='more' and f>=((tag=='cold' or tag=='vent') and 81 or 27) then return end
 end
 Game.update(a,.025,cmd)
end
function Stop() Game.stop(a) end
