-- Separate profile and fixed viewpoints for comparing local renders.
local Game=require('game.Game')
local Atlas=require('game.Atlas')
local a,tag,frame
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 local id=tonumber(tag:match('%d+')) or 1
 a=Game.start('ws_demo_qa_routes_view_')
 for i=1,id-1 do a.save[Atlas[i].icon]=1 end
 a.id=id;a.region=Atlas[id].region;a.screen='map';frame=0
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
 if tag:match('star') then return end
 Game.action(a,'launch')
 local g=a.run
 local box=tag:match('plate') and 2 or tag:match('relay') and 8 or tag:match('light') and 6
 if box then g.p.x=g.chests[box].x;g.p.z=g.chests[box].z-3.5;g.elapsed=7
 elseif tag:match('key') then g.p.x=g.keys[1].x-5;g.p.z=g.keys[1].z-5;g.elapsed=8
 elseif tag:match('hazard') then g.p.x=g.map.hazards[1][1]-4;g.p.z=g.map.hazards[1][2]-4;g.elapsed=9
 elseif tag:match('boss') then g.p.x=g.boss.x-6;g.p.z=g.boss.z-5;g.elapsed=9
 end
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if a.screen=='play' then
  frame=frame+1
  if frame==8 and tag:match('chart') then Game.action(a,'survey') end
 end
 Game.update(a,.033,{})
end
function Stop() if a then Game.stop(a) end end
