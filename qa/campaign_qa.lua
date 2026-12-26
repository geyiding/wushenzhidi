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
 if g.map.forest then
  local target=not g.cache.got and g.cache or E.goal(g)
  local forest=require('game.Forest')
  if g.qaGoal~=target then g.qaPath=assert(forest.route(g.p,target));g.qaGoal=target end
  local turn=forest.waypoint(g.p,g.qaPath)
  return {x=turn.x-g.p.x,z=turn.z-g.p.z,pulse=g.target~=nil}
 end
 local p=g.p;local goal=E.goal(g);local m=g.map;local cmd={}
 local collect=not g.cache.got and (g.id~=8 or g.phase=='evac')
 if collect then goal=g.cache end
 local dx,dz=goal.x-p.x,goal.z-p.z;local d=math.sqrt(dx*dx+dz*dz)
 local function clear(x,z)
  if math.abs(x)>m.X or math.abs(z)>m.Z then return false end
  for _,v in ipairs(m.pillars) do if (x-v[1])^2+(z-v[2])^2<1.35^2 then return false end end
  for _,v in ipairs(m.hazards) do if (x-v[1])^2+(z-v[2])^2<(v[3]+.36)^2 then return false end end
  return true
 end
 local function path(x,z,tx,tz)
  local l=math.ceil(math.sqrt((tx-x)^2+(tz-z)^2)*2)
  for k=1,l do if not clear(x+(tx-x)*k/l,z+(tz-z)*k/l) then return false end end
  return true
 end
 if d>1 and not path(p.x,p.z,goal.x,goal.z) then
  local function round(x) return math.floor(x+.5) end
  local queue={{x=round(p.x),z=round(p.z)}};local seen={};local head=1;local near,nd=nil,math.huge
  while head<=#queue do
   local v=queue[head];head=head+1;local dis=(v.x-goal.x)^2+(v.z-goal.z)^2
   if dis<nd then nd=dis;near=v end
   if dis<.7 then break end
   for i=-1,1 do for j=-1,1 do
    local x,z=v.x+i,v.z+j;local key=x*1000+z
    if not seen[key] and clear(x,z) then seen[key]=true;queue[#queue+1]={x=x,z=z,parent=v} end
   end end
  end
  while near and near.parent and near.parent.parent and not path(p.x,p.z,near.x,near.z) do near=near.parent end
  if near then dx,dz=near.x-p.x,near.z-p.z end
 end
 if d<.67 or (g.phase=='boss' and not collect and d<5 and g.target==goal) then dx,dz=0,0 end
 if g.phase=='boss' and g.boss.mark and g.boss.warn<.53 and g.boss.warn>.34 and g.dash==0 then dx,dz=0,p.z>0 and -1 or 1;cmd.dash=true end
 cmd.x=dx;cmd.z=dz
 if g.mode=='vent' and g.phase=='keys' then cmd.pulse=not collect and d<2.7 else cmd.pulse=g.target~=nil and g.pulse<=0 end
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
