-- Only the screenshots seed inventory. The "kitTrip" path walks to live
-- containers, then checks loadout controls, extraction and dual-slot saves.
local Game=require('game.Game')
local D=require('ui.Draw')
local K=require('game.FieldKit')
local S=require('game.Supplies')
local P=require('game.Profile')
local T=require('game.Treasure')
local a,tag,co,cmd
local function wait(n) for _=1,n or 1 do coroutine.yield() end end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2;assert(D.pick(x,y)==key,key)
  Game.pointer(a,63,x,y,true);wait();return
 end end
 error('Missing '..key..' on '..a.screen)
end
local function trip()
 wait(3);tap('camp');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run
 local function move(v,stop)
  local path=assert(g.terrain.route(g.p,v))
  while not stop() do
   local p=g.terrain.waypoint(g.p,path);local x,z=p.x-g.p.x,p.z-g.p.z
   if x*x+z*z<.25 then x,z=0,0 end
   cmd={x=x,z=z};assert(g.elapsed<32);wait()
  end
  cmd={}
 end
 for i=1,2 do local b=g.crates[i];move(b,function() return b.got end) end
 local rig=g.kit.rig;assert(rig>0 and g.kit.loot==2 and g.lootCount==0)
 tap('bag');assert(a.kitPage==1 or a.kitPage==3)
 if a.kitPage==1 and a.kitPick~=g.stats.gun then tap('applykit') end
 local weapon=g.stats.gun
 tap('kitpage2');tap('kititem'..rig);tap('applykit');assert(g.kit.rig==0)
 tap('applykit');assert(g.kit.rig==rig)
 tap('goods');tap('kit');tap('depart')
 if not g.departure then
  assert(g.pin);move(g.pin,function() local _,ready=T.dock(g);return ready end)
  tap('bag');tap('depart')
 end
 while a.screen=='play' do wait() end
 assert(g.phase=='win' and g.cargoOnly and not a.error)
 local s=P.load(P.prefix);assert(s.rig==rig and s['vest'..rig]==1 and s.gun==weapon and s.sun==0)
 print('HAUL natural crates / bag switch / field-only extraction / saved rig '..rig..' gun '..weapon)
 tap('next');tap('stash');tap('kit');tap('kitpage2');assert(a.kitPick==rig)
 tap('applykit');assert(P.load(P.prefix).rig==0);tap('applykit');tap('back')
 tap('visit1');tap('launch');while a.screen=='landing' do wait() end
 assert(a.run.kit.dur[rig]==K.armor[rig][2] and a.run.stats.gun==weapon)
 print('HAUL warehouse / re-equip / re-entry PASS')
end
local function reserve()
 wait(3);tap('camp')
 a.save.supply1=25;a.save.supply5=2;a.save.supply7=1;a.save.vest5=1;a.save.rig=5
 tap('stash');tap('kit');tap('kitpage3');tap('kititem1');tap('applykit')
 tap('kitpage4');tap('kititem1');tap('applykit');tap('kititem3');tap('applykit')
 tap('back');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run;local k=g.kit;local stored=P.load(P.prefix)
 assert(stored.supply1==7 and stored.supply5==1 and stored.supply7==0)
 assert(k.stock[1]==18 and k.stock[5]==1 and k.stock[7]==1 and k.rig==5)
 tap('bag');tap('kitpage3');tap('applykit');assert(k.ammo==1)
 tap('kitpage4');tap('kititem1');tap('applykit');assert(k.stock[5]==1)
 g.p.hp=43;tap('applykit');assert(g.p.hp==88 and k.stock[5]==0)
 k.dur[5]=43;tap('kititem3');tap('applykit');assert(k.dur[5]==103 and k.stock[7]==0)
 tap('resume');tap('pause');tap('ask');tap('camp')
 stored=P.load(P.prefix);assert(stored.supply1==7 and stored.supply5==1 and stored.vest5==1)
 print('HAUL reserve debit / special ammo / heal / repair / abandon / reload PASS')
end
local function view()
 wait(3);tap('camp');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run
 if tag=='kitField' then wait(3);return end
 for i=1,6 do S.grant(g,'vest',i) end
 for i=1,9 do S.grant(g,'arms',i,(i+2)%6+1) end
 for i=1,7 do S.grant(g,i<=4 and 'rounds' or 'aid',i) end
 for i=1,3 do S.grant(g,'mod',i) end
 K.action(g,'vest',5);g.kit.dur[5]=83
 if tag=='kitHud' then K.action(g,'use',3);g.kit.last=nil;wait(3);return end
 if tag=='kitStash' then
  K.deposit(g,a.save);tap('pause');tap('ask');tap('camp');tap('stash');tap('kit');tap('kitpage3');tap('applykit');wait(36);return
 end
 tap('bag');tap('kitpage'..(({kitArms=1,kitAmmo=3,kitMed=4,kitMods=5})[tag] or 2))
 if tag=='kitArms' then tap('kititem6') end
end
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 tag=tag:gsub('%d+$','')
 local prefix='ws_demo_qa_supplies_'..tag..'_'
 for i=0,1 do local file=prefix..i..'.json';if fileSystem:FileExists(file) then fileSystem:Delete(file) end end
 a=Game.start(prefix);co=coroutine.create(tag=='kitTrip' and trip or tag=='kitReserve' and reserve or view)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)=='dead' then return end
 local ok,msg=coroutine.resume(co);assert(ok,msg)
 Game.update(a,.05,cmd or {})
end
function Stop() Game.stop(a) end
