local Game=require('game.Game')
local D=require('ui.Draw')
local E=require('game.Expedition')
local C=require('game.Career')
local P=require('game.Profile')
local a,f,tag,hold,prefix
local function click(key,last)
 if a.lock>0 then return end
 local button
 for _,b in ipairs(D.buttons) do if b.key==key then button=b;if not last then break end end end
 assert(button,'Missing '..key..' on '..a.screen)
 local x=button.x+button.w/2;local y=button.y+button.h/2
 assert(D.pick(x,y)==key,'Covered '..key..' by '..tostring(D.pick(x,y)))
 Game.pointer(a,5,x,y,true);return true
end
function Start()
 f=0;tag='camp';for _,arg in ipairs(GetArguments()) do if arg:match('^%-route=') then tag=arg:sub(8) end end
 prefix='ws_demo_qa_campaign_'..tag..'_'
 for i=0,1 do local fn=prefix..i..'.json';if fileSystem:FileExists(fn) then fileSystem:Delete(fn) end end
 a=Game.start(prefix)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
local function finish(msg) hold=true;print('CAMPAIGN '..f..' '..msg) end
-- Movement-only navigation for acceptance runs. Never changes world or player state.
local function drive(g)
 local f=g.terrain;local p=g.p
 local goal=not g.cache.got and g.cache or E.goal(g)
 if goal~=g.qaGoal or (goal.x-g.qaPath[1].x)^2+(goal.z-g.qaPath[1].z)^2>2 then
  g.qaGoal=goal;g.qaPath=assert(f.route(p,goal))
 end
 local v=f.waypoint(p,g.qaPath)
 local cmd={x=v.x-p.x,z=v.z-p.z,pulse=g.target~=nil}
 local d=(p.x-goal.x)^2+(p.z-goal.z)^2
 if d<.32 or goal==g.boss and d<28 and g.target==goal then cmd.x=0;cmd.z=0 end
 if g.mode=='vent' and g.phase=='keys' then cmd.pulse=d<6 end
 if g.phase=='boss' and g.boss.mark and g.boss.warn<.55 and g.boss.warn>.34 and g.dash==0 then
  cmd.x=0;cmd.z=p.z>goal.z and 1 or -1;cmd.dash=true
 end
 return cmd
end
function TestUpdate()
 if hold then return end;f=f+1
 local cmd={}
 if f>3 and a.lock<=0 then
  if a.screen==tag then finish(tag);return end
  if a.screen=='title' then click('camp')
  elseif a.screen=='camp' then
   if tag=='map' or tag:match('^play') then
    local k=tonumber(tag:match('%d+')) or 1
    for i=1,k-1 do a.save[E.planets[i].icon]=1 end
    click('visit1');a.id=k;a.region=E.planets[k].region
   else click(tag) end
  elseif a.screen=='map' then click('launch')
  elseif a.screen=='play' then
   local limit=({[1]=10,[2]=3,[3]=6,[4]=6,[5]=8,[6]=5,[7]=5,[8]=2,[9]=6,[10]=5})[a.id]
   if a.run.elapsed>limit then finish('play'..a.id) else cmd=drive(a.run) end
  elseif a.screen=='loot' then Game.action(a,'primary') end
 end
 Game.update(a,.066,cmd)
end
function Stop() if a then Game.stop(a) end end
