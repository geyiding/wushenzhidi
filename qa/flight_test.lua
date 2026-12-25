local Game=require('game.Game')
local D=require('ui.Draw')
local Save=require('game.Profile')
local a,f,route,target,stage,hold,tag
local routes={{{-1,-2},{-7,-3},{-2,1},{6,2},{2,3.7},{-3,4.3},{-3,9},{-3,6.9}},{{7,-6},{7,-4},{6,0},{0,-1.2},{-7,-2},{-8,3},{-3,5},{-2,8},{4,9},{4,6.6}}}
local function log(s) print('WSQA '..f..' '..s) end
local function check(key)
 if key~=stage then stage=key;log(key);if tag==key then hold=true end end
end
function Start()
 f=0;target=1
 for _,arg in ipairs(GetArguments()) do if arg:match('^%-route=') then tag=arg:sub(8) end end
 local prefix='ws_demo_qa_';for i=0,1 do local fn=prefix..i..'.json';if fileSystem:FileExists(fn) then fileSystem:Delete(fn) end end
 a=Game.start(prefix);SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
local function click(key)
 if a.lock>0 then return false end
 for _,b in ipairs(D.buttons) do if b.key==key then Game.pointer(a,5,b.x+b.w*.5,b.y+b.h*.5,true);return true end end
 error('Button missing '..key)
end
function TestUpdate()
 if hold then return end
 f=f+1;local cmd={};local g=a.run
 if f>3 then
  if a.screen=='title' then click('map')
  elseif a.screen=='map' then
   if a.id==1 then check('map') else check('unlocked') end
   if not hold and click('launch') then route=routes[a.id];target=1 end
  elseif a.screen=='play' then
   local p=g.p;local dx,dz=0,0
   if g.phase=='keys' or (g.phase=='boss' and target<=#route and g.boss.cd>.35) then
    local q=assert(route[target],'missed key');dx=q[1]-p.x;dz=q[2]-p.z
    if dx*dx+dz*dz<.25 then target=target+1 end
   elseif g.phase=='boss' then
    if g.boss.warn and g.boss.mark and g.boss.warn<.54 then dx=1;dz=0;cmd.dash=g.dash<=0 end
    if p.x>4 then dx=-1 end
    if g.boss and (g.boss.x-p.x)^2+(g.boss.z-p.z)^2>33 then dx=g.boss.x-p.x;dz=g.boss.z-p.z end
   elseif g.phase=='loot' then dx=g.loot.x-p.x;dz=g.loot.z-p.z
   else dx=-p.x;dz=-7-p.z;if dx*dx+dz*dz<.4 then dx=0;dz=0 end end
   cmd.x=dx;cmd.z=dz;cmd.pulse=g.elapsed>1.5 and g.pulse==0 and g.target~=nil
   if g.elapsed>.45 then check(g.phase..a.id..'-'..g.count) end
   if g.elapsed>45 then log(string.format('stuck target %s x %.1f z %.1f hp %s',target,p.x,p.z,p.hp));error('route stalled') end
  elseif a.screen=='loot' then
   if a.loot.t>2.23 then check('reveal'..a.id);if not hold then Game.action(a,'primary') end end
  elseif a.screen=='win' then
   check('win'..a.id);local s=Save.load('ws_demo_qa_');assert(s.sun==1 and s.void==a.id-1,'bad save')
   if a.id==1 then if not hold then click('next') end else log('BOTH CLEARED AND RELOADED');hold=true end
  elseif a.screen=='lost' then log('death');hold=true end
 end
 if not hold then Game.update(a,.05,cmd) end
end
function Stop() if a then Game.stop(a) end end
