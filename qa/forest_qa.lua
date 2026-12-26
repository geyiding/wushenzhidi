-- Isolated screenshot fixtures. The travel/collection run is in forest_test.lua.
local Game=require('game.Game')
local F=require('game.Forest')
local D=require('ui.Draw')
local World=require('game.World')
local a,tag,ready
function Start()
 tag='start'
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 a=Game.start('ws_demo_qa_forest_view_')
 a.save.sun=1;a.save.void=1;a.id=5;a.region=3;a.screen='map'
 if tag~='star' then
  Game.action(a,'launch')
  local coords={falls={-78,116},red={91,-80},lake={-5,1},violet={-83,95},cache={-156,58},amber={81,113},coast={-131,14},east={170,-28},seal={53,-153},fork={-20,-99},bridge={-6,-18}}
  local v=coords[tag]
  if v then local p=a.run.p;p.x,p.z=v[1],v[2];assert(F.depth(p.x,p.z)>.39,tag);a.run.elapsed=7 end
 end
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
local function tap(key)
 for _,v in ipairs(D.buttons) do if v.key==key then
  local x,y=v.x+v.w/2,v.y+v.h/2
  assert(D.pick(x,y)==key);Game.pointer(a,12,x,y,true);return
 end end
 error('missing button '..key)
end
function TestUpdate()
 if a.screen=='play' and not ready then
  local g=a.run
  if tag=='overview' or tag=='chart' or tag=='travel' or tag=='guide' then
   if tag~='chart' and tag~='guide' then
    for i=-95,95 do for j=-85,85 do if F.sample(i,j)>0 then g.seen[F.index(i,j)]=true end end end
    for _,o in ipairs(g.stations) do o.active=true end
    if tag=='overview' then for _,o in ipairs(g.chests) do o.found=true end end
   end
  end
  World.update(g);ready=0
 end
 if ready and a.screen~='landing' then
  ready=ready+1
  if ready==8 and (tag=='overview' or tag=='chart' or tag=='travel' or tag=='guide') then tap('survey');assert(a.screen=='survey') end
  if tag=='guide' and ready==15 then
   local q=a.chart
   Game.pointer(a,2,q.x+q.k*101,q.y-q.k*98,true);assert(a.run.pin and a.run.path)
  end
  if tag=='travel' then
   if ready==15 then assert(a.run.elapsed<.6);tap('warp2');assert(a.screen=='landing' and a.run.p.x==-126) end
   if ready==23 then tap('survey') end
   if ready==31 then tap('resume');assert(a.screen=='play');print('FOREST survey input and travel passed') end
  end
 end
 Game.update(a,.033,{})
end
function Stop() if a then Game.stop(a) end end
