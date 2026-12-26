-- Isolated loading/teleport stress. Activate one destination in each fixture.
local Game=require('game.Game')
local A=require('game.Atlas')
local D=require('ui.Draw')
local a,co
local function wait() coroutine.yield() end
local function ready()
 while a.screen=='landing' or a.lock>0 do wait() end
 assert(a.screen=='play')
end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2
  assert(D.pick(x,y)==key);Game.pointer(a,5,x,y,true);wait();return
 end end
 error('missing '..key)
end
local function test()
 wait();wait()
 for id=1,10 do
  a.id=id;a.region=A[id].region;a.screen='map';a.lock=0
  Game.action(a,'launch');ready()
  local g=a.run;local s=g.stations[2]
  assert(g.map==A[id] and not s.active and g.opened==0)
  assert(g.terrain.depth(g.p.x,g.p.z)>.39)
  s.active=true
  tap('survey');local t=g.elapsed;tap('warp2')
  ready();assert(g.p.x==s.x and g.p.z==s.z and g.elapsed-t<.4)
  tap('pause');tap('ask');tap('camp');assert(not a.run)
  print('ROUTES '..id..' entry/warp/abandon passed')
 end
 print('ROUTES all 10 loading cycles complete')
end
function Start()
 a=Game.start('ws_demo_qa_routes_cycle_')
 for _,m in ipairs(A) do a.save[m.icon]=1 end
 co=coroutine.create(test)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)~='dead' then local ok,msg=coroutine.resume(co);assert(ok,msg) end
 Game.update(a,.06,{})
end
function Stop() if a then Game.stop(a) end end
