-- End-to-end UrhoX traversal. Prime only the two preceding campaign clears.
local Game=require('game.Game')
local D=require('ui.Draw')
local Profile=require('game.Profile')
local prefix='ws_demo_qa_forest_run_'
local a,co,cmd,done
local function wait() coroutine.yield() end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2
  assert(D.pick(x,y)==key);Game.pointer(a,6,x,y,true);wait();return
 end end
 error('Missing button '..key)
end
local function flow()
 wait();wait();tap('camp');tap('visit5');tap('launch')
 while a.screen=='landing' do wait() end
 assert(a.screen=='play' and a.id==5)
 local g=a.run;local F=g.terrain
 tap('survey')
 local elapsed=g.elapsed
 while a.lock>0 do wait() end
 local q=a.chart
 Game.pointer(a,6,q.x,q.y,true);wait();assert(g.pin and #g.path>0)
 tap('unpin');assert(not g.pin and g.elapsed==elapsed);tap('resume')
 local function drive(v,what,reached)
  local path=assert(F.route(g.p,v));local started=g.elapsed
  while a.screen=='play' or a.screen=='loot' do
   if a.screen=='loot' then
    cmd={};if a.loot.t>2.2 then Game.action(a,'primary') end
   else
    if reached and reached() or v.got or v.active or (what=='seed' and g.phase=='evac') then break end
    local u=F.waypoint(g.p,path);local x,z=u.x-g.p.x,u.z-g.p.z
    if x*x+z*z<.22 then x,z=0,0 end
    cmd={x=x,z=z,pulse=g.prompt~=nil or g.target~=nil}
    assert(g.elapsed-started<95 and F.depth(g.p.x,g.p.z)>.38,what..' stalled')
   end
   wait()
  end
  cmd={}
  print('FOREST '..what..' t='..math.ceil(g.elapsed)..' caches='..g.opened..' spores='..g.count..' kills='..g.kills)
  assert(a.screen~='lost')
 end
 local b,k,w=g.chests,g.keys,g.stations
 for _,v in ipairs({b[2],k[1],b[8],w[2],b[1],k[4],b[5],w[4],b[6],k[5],b[7],w[3],b[4],k[2],b[3],w[5],k[3]}) do
  if v.lock then
   local q=v.lock
   drive(v,'lock',function() return (g.p.x-v.x)^2+(g.p.z-v.z)^2<1 end)
   for attempt=1,8 do
    if q.solved then break end
    local n=v.kind=='lights' and ({[0]=2,3,1,2,1,1,2})[q.lit] or q.order[q.step+1]
    if q.contact==n then drive(v,'release',function() return not q.contact end) end
    drive(q.plates[n],'plate '..n,function() return q.solved or q.contact==n end)
   end
   assert(q.solved)
  end
  drive(v,v.name or 'spore')
 end
 drive(g.loot,'seed');drive(g.escape,'evac')
 assert(a.screen=='win' and not a.error and g.mask==255 and g.count==5)
 local s=Profile.load(prefix)
 assert(s.forestBest==math.ceil(g.elapsed) and s.forestMask==255 and s.box5==1 and s.seed==1 and s.coins==a.reward.coins and s.metal==21)
 print('FOREST ALL 8 CACHES, 5 SPORES, 5 STATIONS, SEED, EXTRACTION AND SAVE RELOAD PASSED')
 done=true
end
function Start()
 for i=0,1 do local fn=prefix..i..'.json';if fileSystem:FileExists(fn) then fileSystem:Delete(fn) end end
 a=Game.start(prefix);a.save.sun=1;a.save.void=1;a.id=5;a.region=3
 co=coroutine.create(flow)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if done then return end
 local ok,msg=coroutine.resume(co);if not ok then done=true;error(msg) end
 Game.update(a,.066,cmd or {})
end
function Stop() if a then Game.stop(a) end end
