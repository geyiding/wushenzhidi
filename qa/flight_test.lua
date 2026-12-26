local Game=require('game.Game')
local D=require('ui.Draw')
local W=require('game.World')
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
local co,cmd
local function wait(n) for i=1,n or 1 do coroutine.yield() end end
local function tap(key,last)
 while a.lock>0 do wait() end
 assert(click(key,last));wait()
end
local function flow()
 wait(4);tap('camp')
 for i=1,10 do
  assert(a.screen=='camp');tap('visit'..C.next(a.save));local main=i%2==0 and i-1 or i
  if a.id~=main then tap('site'..main) end
  if i~=main then tap('site'..i) end
  tap('launch');while a.screen=='landing' do wait() end
  local g=a.run;assert(g.id==i);local prev=''
  while a.screen=='play' or a.screen=='loot' do
   if a.panel=='swap' then
    local q=g.pending[1]
    Game.action(a,q.swap and q.item.price*q.n>q.swap.cost and 'accept' or 'pass');cmd={}
   elseif a.screen=='loot' then if a.loot.t>2.22 then Game.action(a,'primary') end;cmd={}
   else
    if prev~=g.phase then print('CAMPAIGN '..f..' map '..i..' '..g.phase);prev=g.phase end
    cmd=drive(g)
   end
   assert(g.elapsed<550,'stalled site '..i..' '..g.p.x..' '..g.p.z);wait()
  end
  cmd={};assert(a.screen=='win','defeat at '..i..' '..g.p.x..' '..g.p.z)
  assert(g.cache.got and C.done(a.save,i) and P.load(prefix)['box'..i]==1 and not a.error)
  print('CAMPAIGN WIN '..i..' t='..math.ceil(g.elapsed)..' hp='..g.p.hp..' kills='..g.kills..' saved')
  tap('next');if i==9 then assert(a.screen=='ending');tap('camp') end
  tap('board');tap('claim'..i);tap('camp')
  if i<=5 then tap('gear');tap('upgrade1');tap('ok');tap('camp') end
  local order={5,6,1,1,2,2,3,3,4,4}
  tap('skills');tap('learn'..order[i]);tap('ok');tap('camp')
 end
 for r=5,1,-1 do
  tap('vault');tap('region'..r);tap('read'..(2*r-1));assert(a.reading==2*r-1 and #D.buttons==1);tap('close')
  tap('read'..(2*r));assert(a.reading==2*r);tap('close');tap('shop');assert(a.region==r)
  tap('collect'..r);tap('ok');tap('camp')
 end
 print('CAMPAIGN all archive entries and regional shops checked')
 tap('vault');local s=P.load(prefix);local t=C.summary(s)
 assert(not a.error and t.found==25 and t.sites==10 and t.stars==5 and t.sets==5 and t.spent==10 and t.jobs==0 and s.u1==5)
 finish('ALL 10 SITES 25 ITEMS 5 SETS RELOADED')
end
local function tick()
 f=f+1
 co=co or coroutine.create(flow)
 if coroutine.status(co)~='dead' then local ok,err=coroutine.resume(co);if not ok then hold=true;error(err) end end
 Game.update(a,.066,cmd or {})
end
function TestUpdate()
 if hold then return end
 tick()
 -- Collapse travel time only. UI taps, loading, reveals and settlement get full frames.
 for _=1,3 do
  if hold or a.panel or a.screen~='play' or #W.pending>0 then break end
  tick()
 end
end
function Stop() if a then Game.stop(a) end end
