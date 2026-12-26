-- Run without -nosound. Use very low device gains in this test process only.
local G=require('game.Game')
local A=require('game.Sound')
local P=require('game.Profile')
local D=require('ui.Draw')
local T=require('game.Treasure')
local AI=require('game.EnemyAI')
local a,co,route
local prefix='ws_demo_qa_fx_'
local function wait(n) for i=1,n or 1 do coroutine.yield() end end
local function tap(key)
 while a.lock>0 do wait() end
 for _,v in ipairs(D.buttons) do if v.key==key then
  local x,y=v.x+v.w*.5,v.y+v.h*.5
  assert(D.pick(x,y)==key,key)
  G.pointer(a,8,x,y,true);wait();return
 end end
 error('missing '..key..' on '..a.screen)
end
local function test()
 wait(12)
 if route=='soundTitle' then return end
 assert(audio.playing and A.theme and A.score.playing and A.score.timePosition>0)
 local n=0
 for key,spec in pairs(A.bank) do
  local o=A.sounds[key];assert(o and o.frequency==24000 and o.length>.01,key)
  local player=spec.pool.voices[spec.pool.index]
  assert(A.play(key,.01) and player.playing and player.frequency>0,key)
  assert(not A.play(key),key)
  n=n+1
 end
 assert(n==69)
 print('AUDIO 69 WAV assets played and duplicate starts suppressed')
 wait(10);tap('sound');assert(not a.save.sound and A.score.playing and not A.play('ui'))
 tap('music');wait(2);assert(not A.score.playing and not P.load(prefix).music)
 tap('sound');assert(A.enabled and not A.score.playing)
 tap('music');wait(5);assert(A.score.playing and P.load(prefix).music)
 tap('camp');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run
 for i=1,5 do
  local prev=g.map;g.map=require('game.Atlas')[2*i-1]
  A.update(a,.04);g.map=prev
  assert(A.region==i and A.air.playing)
  local src=cache:GetResource('Sound','audio/expedition/region'..i..'.ogg')
  assert(src.looped and src.length>10)
 end
 wait(10);assert(A.air.timePosition>0 and A.region==1)
 print('AUDIO hardware running, independent toggles, music and all five looping regions PASS')
 local foe=AI.spawn(g,g.p.x+2,g.p.z,'shell');g.fire=0;wait(2)
 assert(A.clock-A.bank.pulse.last<.12 and A.clock-A.bank.plate.last<.12)
 g.foes={};wait(12)
 local hazard=AI.spawn(g,g.p.x+1,g.p.z+1,'volatile')
 hazard.cd=0;g.fire=2;wait(2)
 assert(hazard.warn and next(A.guards))
 G.action(a,'pulse');wait(3);assert(not next(A.guards) and #g.bombs==0)
 print('AUDIO pulse cancels detonation warning PASS')
 for grade=5,6 do
  local item
  for _,v in ipairs(T.items) do if v.grade==grade then item=v;break end end
  local key='loot'..grade;local before=A.bank[key].last
  g.rare=item;wait();assert(a.screen=='loot' and A.bank[key].last==before)
  if grade==5 then wait(15) else wait(4);G.action(a,'primary');wait(2) end
  assert(A.bank[key].last>before,key);local at=A.bank[key].last
  wait(12);assert(A.bank[key].last==at)
  while a.screen=='loot' do G.action(a,'primary');wait() end
 end
 print('AUDIO shooting, armor impact, gold reveal and fast-forwarded red reveal once PASS')
 A.event({sound='casing',delay=.2});G.focus(a,false)
 assert(not A.score.playing and not A.air.playing and #A.pending==0 and not A.play('pulse'))
 G.focus(a,true);wait(10);assert(a.screen=='pause' and not A.air.playing)
 if route:match('soundPause') then return end
 tap('music');wait(2);tap('sound');assert(not A.score.playing and not A.enabled)
 tap('resume');wait(4);assert(not A.air.playing and not A.score.playing)
 print('AUDIO pause, focus changes, delayed effects cleared and muted resume PASS')
end
function Start()
 for _,arg in ipairs(GetArguments()) do route=arg:match('^%-route=(.*)') or route end
 route=route or ''
 for i=0,1 do local f=prefix..i..'.json';if fileSystem:FileExists(f) then fileSystem:Delete(f) end end
 audio:SetMasterGain(SOUND_EFFECT,.005);audio:SetMasterGain(SOUND_MUSIC,.005)
 a=G.start(prefix);co=coroutine.create(test)
 SubscribeToEvent('Update','Tick');SubscribeToEvent(a.vg,'NanoVGRender','Render')
end
function Tick()
 if coroutine.status(co)=='dead' then return end
 local ok,err=coroutine.resume(co);assert(ok,err)
 G.update(a,.05,{pulse=a.pulse})
end
function Render() G.render(a) end
function Stop() G.stop(a) end
