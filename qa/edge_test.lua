local Game=require('game.Game')
local Save=require('game.Profile')
local D=require('ui.Draw')
local C=require('game.Career')
local E=require('game.Expedition')
local a,co
local prefix='ws_demo_qa_edge_'
local function logic()
 local s=C.fresh();local n=C.stats(s);assert(not C.trade(s,'buy',2) and not C.trade(s,'learn',1) and not C.trade(s,'claim',1))
 s.coins=10000;s.metal=1000;s.sun=1;s.void=1
 assert(C.trade(s,'claim',1));assert(not C.trade(s,'claim',1));assert(C.trade(s,'buy',2));assert(C.stats(s).mag==10);assert(not C.trade(s,'buy',2))
 assert(C.trade(s,'buy',3) and C.stats(s).range==13);assert(C.trade(s,'equip',1))
 assert(not C.trade(s,'learn',2));assert(C.trade(s,'learn',1) and C.trade(s,'learn',2) and C.stats(s).delay<n.delay)
 assert(C.trade(s,'reset',0) and C.summary(s).points==2)
 for i=1,6 do for k=1,i<4 and 5 or 3 do assert(C.trade(s,'upgrade',i)) end;assert(not C.trade(s,'upgrade',i)) end
 local stat=C.stats(s);assert(stat.hp==200 and stat.shield==155 and stat.dmg==50 and stat.wait<1 and stat.regen==16)
 local g=E.new(8,s);g.p.x=g.loot.x;g.p.z=g.loot.z;E.step(g,.016,{});assert(g.reveal);g.reveal=false;g.timer=.01;E.step(g,.016,{});assert(g.timeout and g.phase=='lost' and not C.reward(s,g))
 g=E.new(1,s);g.phase='win';assert(C.reward(s,g) and not C.reward(s,g))
 print('CAMPAIGN cap, funds, skill, timeout and reward checks passed')
end
local function wait(n) for i=1,n or 1 do coroutine.yield() end end
local function click(key)
 while a.lock>0 do wait(1) end
 for _,b in ipairs(D.buttons) do if b.key==key then Game.pointer(a,1,b.x+b.w*.5,b.y+b.h*.5,true);wait(1);return end end
 error('missing '..key)
end
local function ready() while a.screen=='landing' or a.lock>0 do wait(1) end;assert(a.screen=='play') end
local function run()
 wait(3);click('guide');click('sound');click('home');click('camp');click('visit1');click('site3');Game.action(a,'launch');assert(a.screen=='map')
 click('site1');click('launch');ready();local g=a.run
 Game.pointer(a,3,52,300,true);Game.pointer(a,3,88,320,false);assert(a.joy.dx>20);Game.focus(a,false);assert(not a.joy);Game.focus(a,true)
 local elapsed=g.elapsed;wait(12);assert(a.screen=='pause' and elapsed==g.elapsed)
 click('intel');assert(a.screen=='intel' and a.intelPage==1)
 click('intelPage');assert(a.intelPage==2 and elapsed==g.elapsed)
 click('intelPage');assert(a.intelPage==1);click('pause');assert(a.screen=='pause')
 print('WSQA both intel pages and frozen simulation passed')
 click('ask');click('pause');click('resume');ready();assert(g.elapsed>elapsed)
 click('pause');click('ask');click('camp');assert(not a.run and a.save.sun==0)
 print('WSQA pause, input, confirm and cancel passed')
 a.save.coins=500;click('shop');click('buy2');assert(a.offer and #D.buttons==2);click('cancel');assert(a.save.coins==500);click('buy2');click('ok');Game.action(a,'ok');assert(a.save.gun==2 and a.save.coins==180)
 click('camp');click('gear');click('equip1');click('camp');click('visit1');click('launch');ready();local player=a.run.p;player.hp=1;player.shield=0
 -- The landing is safe now. Wake a real encounter before forcing contact damage.
 local pack=a.run.packs[1];player.x=pack.x;player.z=pack.z;wait(1)
 local drone
 for _,v in ipairs(a.run.foes) do if v.kind=='drone' then drone=v;break end end
 assert(drone);drone.x=player.x+.2;drone.z=player.z;drone.cd=0;wait(14);assert(a.screen=='lost' and a.save.sun==0)
 click('launch');ready();assert(a.run.p.hp==100 and a.run.count==0 and a.run.elapsed<.5)
 local file=File(prefix..'1.json',FILE_WRITE);file:WriteString(cjson.encode({version=1,serial=71,sun=2,void=1,kills=40,sound=false}));file:Close()
 local s=Save.load(prefix);assert(s.sun==2 and s.void==1 and not s.sound and s.kills==40 and C.next(s)==5 and C.stats(s).shield==80 and s.version==2);s.sun=12;assert(Save.write(s));s.sun=13;assert(Save.write(s));local path=prefix..(s.serial%2)..'.json'
 local file=File(path,FILE_WRITE);file:WriteString('{');file:Close();assert(Save.load(prefix).sun==12)
 print('WSQA death, retry, corrupt slot fallback passed');Game.focus(a,false)
end
function Start()
 for i=0,1 do local fn=prefix..i..'.json';if fileSystem:FileExists(fn) then fileSystem:Delete(fn) end end
 logic();a=Game.start(prefix);co=coroutine.create(run);SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)~='dead' then local ok,msg=coroutine.resume(co);assert(ok,msg) end
 Game.update(a,.05,{})
end
function Stop() if a then Game.stop(a) end end
