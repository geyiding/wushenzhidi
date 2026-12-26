local Game=require('game.Game')
local D=require('ui.Draw')
local T=require('game.Treasure')
local Save=require('game.Profile')
local prefix='ws_demo_qa_haul_'
local a,co,cmd
local function wait() coroutine.yield() end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2;assert(D.pick(x,y)==key)
  Game.pointer(a,22,x,y,true);wait();return
 end end
 error('Missing '..key..' on '..a.screen)
end
local function test()
 wait();wait();tap('camp');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run
 local function drive(v,stop)
  local path=assert(g.terrain.route(g.p,v))
  while not stop() do
   if a.screen=='loot' then
    cmd={};if a.loot.t>2.3 then Game.action(a,'primary') end
   else
    assert(a.screen=='play' and g.elapsed<90)
    local w=g.terrain.waypoint(g.p,path);local x,z=w.x-g.p.x,w.z-g.p.z
    if x*x+z*z<.25 then x,z=0,0 end
    cmd={x=x,z=z,pulse=g.target~=nil}
   end
   wait()
  end
  cmd={}
 end
 local v=g.stashes[1];drive(v,function() return v.got and a.screen=='play' end)
 assert(g.lootCount==1 and g.value>0 and T.total(a.save)==0)
 local id=g.find.id;local value=g.value
 tap('bag');assert(a.pick==id);tap('depart');assert(g.pin==g.stations[1])
 drive(g.pin,function() local _,near=T.dock(g);return near end)
 tap('bag');tap('depart');assert(g.departure)
 while a.screen=='play' do wait() end
 assert(a.screen=='win' and g.cargoOnly and not a.error)
 local s=Save.load(prefix)
 assert(s.sun==0 and s.best1==0 and s['stock'..id]==1 and s.coins==0)
 print('HAUL 1 field search / return / cargo-only extraction / reload passed')
 tap('next');tap('stash');assert(a.pick==id);tap('sell'..id);tap('cancel')
 assert(a.save['stock'..id]==1 and a.save.coins==0)
 tap('sell'..id);tap('sellok');Game.action(a,'sellok')
 s=Save.load(prefix)
 assert(s['stock'..id]==0 and s.coins==value and T.seen(s,T.items[id]))
 print('HAUL single sale / cancellation / double tap / discovery passed')
 tap('back');a.save.coins=9000
 tap('shop')
 for i=2,9 do
  if i==7 then tap('arms2') end
  tap('buy'..i);tap('ok');assert(a.save.gun==i)
 end
 tap('camp');tap('gear');tap('equip4');assert(Save.load(prefix).gun==4)
 tap('equip9');assert(Save.load(prefix).gun==9)
 print('HAUL all purchases, equipment and saves passed')
end
function Start()
 for i=0,1 do local path=prefix..i..'.json';if fileSystem:FileExists(path) then fileSystem:Delete(path) end end
 a=Game.start(prefix);co=coroutine.create(test)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)=='dead' then return end
 local ok,msg=coroutine.resume(co);assert(ok,msg)
 Game.update(a,.066,cmd or {})
end
function Stop() Game.stop(a) end
