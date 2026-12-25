local Game=require('game.Game')
local Save=require('game.Profile')
local D=require('ui.Draw')
local a,co
local function wait(n) for i=1,n or 1 do coroutine.yield() end end
local function click(key)
 while a.lock>0 do wait(1) end
 for _,b in ipairs(D.buttons) do if b.key==key then Game.pointer(a,1,b.x+b.w*.5,b.y+b.h*.5,true);wait(1);return end end
 error('missing '..key)
end
local function ready() while a.screen=='landing' or a.lock>0 do wait(1) end;assert(a.screen=='play') end
local function run()
 wait(3);click('guide');click('sound');click('home');click('map');click('planet2');Game.action(a,'launch');assert(a.screen=='map')
 click('planet1');click('launch');ready();local g=a.run
 Game.pointer(a,3,52,300,true);Game.pointer(a,3,88,320,false);assert(a.joy.dx>20);Game.focus(a,false);assert(not a.joy);Game.focus(a,true)
 local elapsed=g.elapsed;wait(12);assert(a.screen=='pause' and elapsed==g.elapsed)
 click('ask');click('pause');click('resume');ready();assert(g.elapsed>elapsed)
 click('pause');click('ask');click('map');assert(not a.run and a.save.sun==0)
 print('WSQA pause, input, confirm and cancel passed')
 click('launch');ready();local player=a.run.p;player.hp=1;player.shield=0
 local drone=a.run.foes[1];drone.x=player.x+.2;drone.z=player.z;drone.cd=0;wait(2);assert(a.screen=='lost' and a.save.sun==0)
 click('launch');ready();assert(a.run.p.hp==100 and a.run.count==0 and a.run.elapsed<.5)
 local prefix='ws_demo_qa_edge_';local s=Save.load(prefix);s.sun=12;assert(Save.write(s));s.sun=13;assert(Save.write(s));local path=prefix..(s.serial%2)..'.json'
 local file=File(path,FILE_WRITE);file:WriteString('{');file:Close();assert(Save.load(prefix).sun==12)
 print('WSQA death, retry, corrupt slot fallback passed');Game.focus(a,false)
end
function Start()
 a=Game.start('ws_demo_qa_edge_');co=coroutine.create(run);SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)~='dead' then local ok,msg=coroutine.resume(co);assert(ok,msg) end
 Game.update(a,.05,{})
end
function Stop() if a then Game.stop(a) end end
