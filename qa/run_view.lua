-- Isolated profile. UI through actual hit regions. The "walk" case starts
-- with empty stock, collects an event at normal speed and extracts.
local Game=require('game.Game')
local T=require('game.Treasure')
local C=require('game.Career')
local E=require('game.Expedition')
local K=require('game.FieldKit')
local R=require('game.RunRules')
local D=require('ui.Draw')
local P=require('game.Profile')
local AI=require('game.EnemyAI')
local a,co,cmd,tag,prefix
local function wait(n) for _=1,n or 1 do coroutine.yield() end end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do
  if b.key==key then
   local x,y=b.x+b.w*.5,b.y+b.h*.5
   assert(D.pick(x,y)==key,'covered '..key);Game.pointer(a,24,x,y,true);wait();return
  end
 end
 error('no '..key..' in '..a.screen..' '..tostring(a.panel))
end
local function flow()
 wait(4);tap('camp')
 local s=a.save
 if tag~='walk' and tag~='map' then
  s.coins=7600;s.metal=95;s.sun=1;s.rank1=2;s.provisioned=1
  s.tier1=6;s.trait1=1+4+128;s.spare1=8+32+512
 end
 if tag=='traits' or tag=='forge' then
  tap('stash');tap('kit');tap('kitpage1');tap('traits')
  if tag=='traits' then return end
  local old=s.coins;local active=s.trait1
  tap('roll');assert(old==s.coins);tap('roll')
  local rolled=s.spare1
  assert(s.coins==old-485 and s.trait1==active and not a.error)
  tap('swapTraits');assert(s.trait1==rolled and P.load(prefix).trait1==rolled)
  tap('closePanel');tap('back')
  print('RUNS forge charged once + swap persisted')
 end
 tap('map');if a.id~=1 then tap('site1') end
 if tag=='map' then return end
 tap('plan')
 if tag=='walk' then
  tap('rank3');assert(a.wantRank==1);tap('job3')
 else
  tap('rank3');tap('job3')
 end
 if tag=='plan' then return end
 if tag=='jobs' then
  tap('otherJobs');tap('job6');tap('applyPlan');assert(a.contract==6)
  tap('plan');assert(a.offers[1]==6);tap('job6');tap('applyPlan');assert(a.contract==0)
  print('RUNS contract pagination / replace / deselect PASS');return
 end
 if tag=='base' or tag=='forge' or tag=='manage' or tag=='abandon' then
  tap('base');if tag=='base' then return end
  local balance=s.coins;tap('expand2');assert(s.coins==balance);tap('expand2')
  assert(P.load(prefix).locker==1 and s.coins==balance-1250)
  tap('plan')
 end
 tap('applyPlan');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run;assert(g.rank==(tag=='walk' and 1 or 3) and g.contract==3)
 if tag=='swap' or tag=='forge' or tag=='manage' or tag=='abandon' then
  T.award(g,T.items[1],12,true);T.award(g,T.items[9],2,true)
  if tag~='swap' then
   tap('bag');tap('pick9');tap('manage');if tag=='manage' then return end
   tap('secure');assert(g.secured==9);tap('resume')
  end
  T.award(g,T.items[15],1,true);wait(2)
  assert(a.panel=='swap' and g.pending[1].swap.cost==12)
  if tag=='swap' then return end
  local frozen=g.elapsed;wait(6);assert(g.elapsed==frozen)
  tap('accept');assert(g.bag[15]==1 and g.used==16)
  while a.screen=='loot' do Game.action(a,'primary');wait() end
  if tag=='abandon' then tap('pause');tap('ask');tap('camp')
  else
   g.p.shield=0;g.p.hp=1;g.p.immune=0
   g.bolts={{x=g.p.x,z=g.p.z,vx=0,vz=0,t=1,d=99}};wait(2);assert(a.screen=='lost')
  end
  local saved=P.load(prefix)
  assert(saved.stock9==1 and saved.stock1==0 and saved.stock15==0 and T.seen(saved,T.items[9]))
  print('RUNS '..tag..' full bag replacement and insurance deposited one item PASS');return
 end
 tap('survey')
 if tag=='survey' then return end
 local q=g.incidents[1]
 for _,o in ipairs(g.incidents) do if o.def.id=='pod' then q=o end end
 if q.def.trade then q=g.incidents[2] end
 tap('routeEvent'..q.order);assert(g.pin==q);tap('resume')
 if tag=='walk' then
  local function drive(v,done)
   local path=assert(g.terrain.route(g.p,v))
   while not done() do
    assert(g.elapsed<320 and g.phase~='lost','stalled '..g.elapsed)
    if a.screen=='loot' then Game.action(a,'primary');cmd={}
    elseif a.panel=='swap' then Game.action(a,'accept');cmd={}
    else
     local p=g.terrain.waypoint(g.p,path)
     cmd={x=p.x-g.p.x,z=p.z-g.p.z,pulse=g.target~=nil}
     if (v.x-g.p.x)^2+(v.z-g.p.z)^2<.6 then cmd.x=0;cmd.z=0 end
    end
    wait()
   end
   cmd={}
  end
  drive(q,function() return g.nearIncident==q and a.screen=='play' end)
  wait(5);tap('incident')
  drive(q,function() return q.done and a.screen=='play' end)
  assert(g.resolved==1 and select(2,R.progress(g)))
  drive(g.stations[1],function() return select(2,T.dock(g)) and a.screen=='play' end)
  wait(5);tap('bag');tap('depart')
  while a.screen=='play' or a.screen=='loot' do
   if a.screen=='loot' then Game.action(a,'primary') end
   cmd={pulse=g.target~=nil};wait()
  end
  assert(a.screen=='win' and g.cargoOnly and g.bounty==180 and not a.error)
  local t=P.load(prefix);assert(t.jobsDone==1 and t.sun==0 and t.provisioned==1)
  print('RUNS natural '..q.def.id..' / alert '..g.heat..' / extraction t='..math.ceil(g.elapsed)..' / contract reloaded PASS');return
 end
 if tag~='deep' then g.packs={} end;g.foes={};g.p.x=q.x;g.p.z=q.z-2.8;wait(12)
 if tag=='trade' or tag=='barter' then
  for _,d in ipairs(R.events) do if d.trade then q.def=d end end
  q.offers={4,9};T.award(g,T.items[2],1,true);T.award(g,T.items[6],1,true)
  tap('incident');tap('barter2')
  if tag=='barter' then
   tap('closePanel');assert(g.lootCount==2 and not q.done)
   tap('incident');tap('barter2');tap('exchange');Game.action(a,'exchange')
   assert(g.kit.guns[9]==5 and g.used==0 and g.resolved==1 and q.done)
   print('RUNS dealer cancel / payment / one weapon / no double claim PASS')
  end
  return
 end
 if tag=='deep' then
  for _,o in ipairs(g.incidents) do o.done=true end
  g.resolved=3;wait(2);tap('survey');tap('deeper');assert(g.depth==2 and #g.incidents==3)
  print('RUNS nightmare next wave PASS');return
 end
 if tag=='event' then return end
 tap('incident');g.fire=20;wait(14)
end
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 tag=tag:gsub('%d+$','');prefix='ws_demo_qa_runs_'..tag..'_'
 for i=0,1 do local path=prefix..i..'.json';if fileSystem:FileExists(path) then fileSystem:Delete(path) end end
 a=Game.start(prefix);math.randomseed(1024);co=coroutine.create(flow)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','Render')
end
function Render() Game.render(a) end
function Tick()
 if coroutine.status(co)=='dead' then return end
 local ok,msg=coroutine.resume(co);assert(ok,msg)
 Game.update(a,.05,cmd or {})
end
function TestUpdate()
 for i=1,4 do
  Tick();if tag~='walk' or a.screen~='play' or a.panel then return end
 end
end
function Stop() Game.stop(a) end
