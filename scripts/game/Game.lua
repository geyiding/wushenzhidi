local Director=require('game.Director')
local Panels=require('ui.RunPanels')
local Arcade=require('game.Arcade')
local ArcadeView=require('ui.Arcade')
local Kit=require('game.FieldKit')
local Loadout=require('ui.Loadout')
local Inspect=require('ui.Inspect')
local Cargo=require('ui.Cargo')
local Treasure=require('game.Treasure')
local E=require('game.Expedition')
local W=require('game.World')
local Save=require('game.Profile')
local S=require('game.Sound')
local D=require('ui.Draw')
local Menu=require('ui.Menus')
local HUD=require('ui.HUD')
local Numbers=require('ui.NumberFont')
local Loot=require('ui.LootReveal')
local C=require('game.Career')
local Explore=require('game.Exploration')
local Chart=require('ui.Survey')
local Game={}
local function change(a,screen)
 a.pull=nil;a.leverRange=nil
 a.screen=screen;a.kitPage=nil;a.wantGun=nil;a.sale=nil;a.offer=nil;a.flash=nil;a.reading=nil;a.joy=nil;a.aimTap=nil;a.lock=.16;a.dash=nil;a.pulse=nil;D.buttons={}
end
local function persist(a)
 a.error=not Save.write(a.save)
end
function Game.start(prefix)
 local a={time=0,screen='title',lock=0,id=1,save=Save.load(prefix),held={},loot=Loot.New(),vg=nvgCreate(1)}
 D.init(a.vg);D.size();Numbers.Configure({assetBasePath='ui/number_fonts'})
 Loot.Configure({fontFace='sans',promptBottomOffset=37});input.mouseVisible=true;S.open();S.enabled=a.save.sound
 a.id=C.next(a.save);a.region=E.planets[a.id].region
 return a
end
local function launch(a)
 if not C.open(a.save,a.id) then return end
 W.close();a.run=E.new(a.id,a.save,{rank=a.rank,contract=a.contract})
 if not Kit.pack(a.run,a.save,Save.write) then a.error=true end
 a.pool=Numbers.CreateFloatPool(42);a.loading=coroutine.create(function() W.open(a.run) end);a.progress=0;change(a,'landing')
end
local function settle(a)
 local g=a.run
 S.quiet();S.play(g.phase=='win' and 'extract' or 'fail')
 a.reward=C.reward(a.save,g)
 if a.reward or (g.phase=='lost' and Treasure.insure(a.save,g)) then persist(a) end
 change(a,g.phase);a.lock=.52
end
local rooms={map=true,shop=true,gear=true,ship=true,skills=true,board=true,vault=true}
local function machineSound(cue)
 if not cue then return end
 local pad=tonumber(cue:match('^pad([1234])$'))
 if pad then S.play('loot2',.72,nil,({.74,.94,1.17,1.46})[pad])
 else S.play(cue) end
end
local function operate(a,key)
 local m=a.machine
 if key=='back' or key=='leave' or m.done and key=='primary' then
  local delivery=Arcade.leave(a.run,m)
  a.machine=nil;change(a,'play');machineSound(delivery or 'ui');return
 end
 local cue=Arcade.input(a.run,m,key)
 if cue then
  machineSound(cue);a.lock=m.done and .32 or .09;D.buttons={};a.pull=nil
 end
end
function Game.action(a,key)
 if not key or a.lock>0 then return end
 local s=a.screen
 if a.panel then Panels.action(a,key,persist);return end
 if key=='plan' and s=='map' then Panels.open(a,'plan');return end
 if key=='manage' and s=='bag' and a.pick and a.run.bag[a.pick] then Panels.open(a,'manage');return end
 if key=='traits' and a.kitPage==1 and (s=='stash' or s=='bag') then Panels.open(a,'traits');return end
 if key=='incident' and s=='play' then
  local offer=Director.offer(a.run)
  if offer then a.deal=offer;a.tradePick=1;Panels.open(a,'trade')
  elseif Director.start(a.run) then S.play('signal');a.lock=.18;D.buttons={} end
  return
 end
 if s=='machine' then
  if not a.background then operate(a,key) end
  return
 end
 if key=='machine' and s=='play' then
  local m=Arcade.scan(a.run)
  if m then
   if a.run.pin==m then a.run.pin=nil;a.run.path=nil end
   Arcade.prepare(a.run,m);S.quiet();S.play('equip');a.machine=m;change(a,'machine')
  end
  return
 end
 if a.inspect then Inspect.action(a,key);return end
 if a.loot:IsActive() then a.loot:Tap();a.lock=.17;return end
 if a.sale then
  if key=='sellok' then
   local ok=Treasure.sell(a.save,a.sale)
   if ok then persist(a);S.play('coins');a.flash='已售出，获得 '..a.sale.value..' 信用点' else a.flash='库存或余额已变化' end
   a.untilTime=a.time+1.65
  elseif key~='cancel' and key~='back' then return end
  a.sale=nil;a.lock=.21;D.buttons={};S.play('ui');return
 end
 if a.reading then
  if key=='back' or key=='primary' or key=='close' then a.reading=nil;a.lock=.18;D.buttons={} end
  return
 end
 if a.offer then
  if key=='ok' then
   local ok,msg=C.trade(a.save,a.offer.action,a.offer.idx);if ok then persist(a);S.play(a.offer.action=='buy' and 'equip' or 'coins') end
   a.flash=msg;a.untilTime=a.time+1.8
  elseif key~='back' and key~='cancel' then return end
  a.offer=nil;a.lock=.21;D.buttons={};S.play('ui');return
 end
 if key=='primary' then key=({title='camp',camp='map',map='launch',pause='resume',survey='resume',bag='resume',stash=a.stashFrom or 'camp',guide='home',win='next',lost='launch',intel='pause',confirm='pause',ending='camp'})[s]
 elseif key=='back' then key=({play='pause',pause='resume',survey='resume',bag='resume',stash=a.stashFrom or 'camp',guide='home',intel='pause',confirm='pause',camp='home',win='next',lost='camp',ending='camp'})[s] or (rooms[s] and 'camp') end
 if not key then return end
 if key=='cycle' and s=='play' then E.cycle(a.run);return end
 if key=='dash' or key=='pulse' then if s=='play' then a[key]=true end;return end
 S.play('ui')
 local act,num=key:match('^(%a+)(%d+)$');local i=tonumber(num)
 if Loadout.action(a,key,act,i,persist) then return end
 if key=='inspect' and (s=='bag' or s=='stash') then Inspect.open(a)
 elseif key=='bag' and s=='play' then
  S.quiet();change(a,'bag');Cargo.select(a,a.id)
  if a.run.lootCount==0 and (Kit.cargo(a.run) or a.run.kit.loot>0 or a.run.kit.rig>0) then Loadout.action(a,'kit') end
 elseif key=='depart' and s=='bag' then Treasure.depart(a.run);change(a,'play')
 elseif key=='stash' and (s=='camp' or rooms[s]) then
  a.stashFrom=s=='vault' and 'vault' or 'camp';change(a,'stash');Cargo.select(a,a.save.lastFind>0 and a.save.lastFind or a.id)
 elseif act=='catalog' and s=='map' and Treasure.items[i] then
  a.stashFrom='map';change(a,'stash');Cargo.select(a,Treasure.items[i].site);a.pick=i
 elseif act=='shopgun' and s=='gear' and C.weapons[i] then
  a.arms=i>=7 and 2 or 1;change(a,'shop')
  a.wantGun=i
 elseif key=='goods' and (s=='stash' or s=='bag') then
  Cargo.select(a,a.cargoSite);a.lock=.12;D.buttons={}
 elseif key=='collection' and s=='stash' then
  Cargo.select(a,a.cargoSite,true);a.lock=.12;D.buttons={}
 elseif key=='track' and s=='stash' and a.pick then
  local p=Treasure.items[a.pick]
  a.flash=E.planets[p.site].name..(p.grade>=4 and ' · 优先找机关箱和守卫箱' or p.grade==1 and ' · 搜寻物资箱和基础密藏' or ' · 搜寻棕色箱和紫色密藏')
  a.untilTime=a.time+3;a.lock=.15
 elseif key=='pin' and s=='stash' then
  if Cargo.pin(a) then
   persist(a);a.flash=Treasure.pinned(a.save,Treasure.items[a.pick]) and '已置顶到秘宝收藏' or '已取消置顶'
   a.untilTime=a.time+1.25
  end
  a.lock=.18;D.buttons={}
 elseif act=='folio' and a.collecting and s=='stash' then
  Cargo.select(a,a.cargoSite,true,i);a.lock=.14;D.buttons={}
 elseif act=='page' and s=='stash' and E.planets[i] then
  Cargo.select(a,i);a.lock=.14;D.buttons={}
 elseif act=='pick' and (s=='bag' or s=='stash') and Treasure.items[i] and (Treasure.items[i].site==a.cargoSite or s=='stash' and a.collecting and Treasure.seen(a.save,Treasure.items[i])) then
  a.pick=i;a.changed=a.time;a.lock=.07;a.flash=nil
 elseif act=='sell' and s=='stash' and (i==0 or i==a.pick) then
  a.sale=Treasure.sale(a.save,i);a.lock=.16;D.buttons={}
  if not a.sale then a.flash='暂无可出售的重复品';a.untilTime=a.time+1.3 end
 elseif act=='arms' and s=='shop' then a.arms=i;a.lock=.13;D.buttons={}
 elseif act=='browse' and s=='gear' then a.arms=i;change(a,'shop')
 elseif key=='sound' then
  a.save.sound=not a.save.sound;S.enabled=a.save.sound
  if not S.enabled then S.quiet() else S.play('ui') end
  persist(a);a.lock=.15
 elseif key=='music' then a.save.music=not a.save.music;persist(a);a.lock=.15
 elseif act=='exhibit' and s=='vault' and i>=1 and i<=5 then
  a.exhibit=i;a.lock=.09
 elseif act=='read' and s=='vault' and a.save['box'..i]==1 then a.reading=i;D.buttons={};a.lock=.17
 elseif act=='site' and E.planets[i] then a.id=i;a.region=E.planets[i].region;a.lock=.1
 elseif act=='region' then a.region=i;a.exhibit=1;a.lock=.1
 elseif act=='visit' then a.id=i;a.region=E.planets[i].region;change(a,'map')
 elseif key=='next' and a.reward and a.reward.ending then change(a,'ending')
 elseif key=='camp' or key=='home' or key=='next' then
  if s=='confirm' and a.run and Treasure.insure(a.save,a.run) then persist(a) end
  W.close();a.run=nil;a.reward=nil;a.id=C.next(a.save);a.region=E.planets[a.id].region;change(a,key=='home' and 'title' or 'camp')
 elseif rooms[key] then
  if key==s then return end
  if key=='map' and (s=='board' or s=='vault') and E.planets[a.id].region~=a.region then a.id=2*a.region-1 end
  a.exhibit=1
  if key=='board' then for n=1,10 do if C.done(a.save,n) and a.save['paid'..n]==0 then a.region=E.planets[n].region;break end end end
  if key=='shop' and s~='vault' then for n=1,5 do if C.done(a.save,n*2-1) and a.save['buy'..n]==0 then a.region=n;break end end end
  change(a,key)
 elseif key=='guide' then change(a,'guide')
 elseif key=='launch' and (s=='map' or s=='lost') then launch(a)
 elseif key=='survey' and s=='play' then
  S.quiet();change(a,'survey')
 elseif key=='deeper' and s=='survey' then
  if Director.descend(a.run) then
   a.flash='深潜 '..a.run.depth..' 层  ·  敌人强化，合金增加'
   a.untilTime=a.time+2;a.lock=.3;D.buttons={}
  end
 elseif act=='routeEvent' and s=='survey' then
  local o=a.run.incidents[i]
  if o and not o.done then
   a.run.pin=o;a.run.path=nil;Explore.guide(a.run,o)
   a.flash=o.def.detail;a.untilTime=a.time+2.6;a.lock=.16
  end
 elseif act=='machinepin' and s=='survey' then
  local machine=a.run.machines[i]
  if machine and machine.seen and not machine.done then
   a.run.pin=machine;a.run.path=nil;Explore.guide(a.run,machine)
   a.flash='已标记'..Arcade.names[machine.kind];a.untilTime=a.time+1.6;a.lock=.15
  end
 elseif key=='unpin' and s=='survey' then
  a.run.pin=nil;a.run.path=nil;a.flash=nil;a.lock=.15
 elseif act=='warp' and s=='survey' then
  local ok,msg=Explore.travel(a.run,i)
  if ok then
   a.loading=coroutine.create(function() W.warp(a.run) end)
   a.progress=0;a.transit=true;a.pool=Numbers.CreateFloatPool(42);S.play('signal');change(a,'landing')
  else a.flash=msg;a.untilTime=a.time+1.6 end
 elseif key=='intel' and s=='pause' then a.intelPage=1;change(a,'intel')
 elseif key=='intelPage' and s=='intel' then a.intelPage=a.intelPage==2 and 1 or 2;a.lock=.15;D.buttons={}
 elseif key=='pause' then S.quiet();change(a,'pause')
 elseif key=='resume' then change(a,'play')
 elseif key=='ask' then change(a,'confirm')
 elseif act and rooms[s] then
  local q,msg=C.quote(a.save,act,i)
  if q and not q.error and (act=='equip' or act=='claim') then
   local ok,info=C.trade(a.save,act,i);if ok then persist(a);S.play(act=='equip' and 'equip' or 'coins') end;a.flash=info;a.untilTime=a.time+1.5
  elseif q and not q.error then q.action=act;q.idx=i;a.offer=q
  else a.flash=msg or q.error;a.untilTime=a.time+1.65 end
  a.lock=.18;D.buttons={}
 end
end
function Game.pointer(a,id,x,y,press)
 if a.panel then
  if press and not a.background then Game.action(a,D.pick(x,y)) end
  return
 end
 if a.screen=='machine' then
  if a.background or a.lock>0 then return end
  if a.pull then
   if id~=a.pull.id then return end
   a.pull.value=math.max(0,math.min(1,(y-a.pull.y)/a.leverRange))
   if a.pull.value>=.8 then Game.action(a,'primary') end
  elseif press then
   local action=D.pick(x,y)
   if action=='lever' then a.pull={id=id,y=y,value=0}
   else Game.action(a,action) end
  end
  return
 end
 if a.inspect then Inspect.pointer(a,id,x,y,press);return end
 if press then
  if a.loot:IsActive() then Game.action(a,'primary');return end
  local action=D.pick(x,y)
  if action then Game.action(a,action);return end
  if a.screen=='survey' and a.lock<=0 then Chart.mark(a,x,y);return end
  if a.screen=='play' and a.lock<=0 then
   local foe=HUD.enemyAt(a.run,x,y)
   if foe then a.aimTap={id=id,foe=foe,x=x,y=y,time=a.time} end
  end
  if a.screen=='play' and not a.joy and x<D.w*.65 and a.lock<=0 then a.joy={x=x,y=y,dx=0,dy=0,id=id} end
 end
 local tap=a.aimTap
 if tap and tap.id==id and (x-tap.x)^2+(y-tap.y)^2>9^2 then a.aimTap=nil end
 local j=a.joy;if j and j.id==id then
  local dx,dy=x-j.x,y-j.y;local scale=math.max(1,math.sqrt(dx*dx+dy*dy)/37);j.dx=dx/scale;j.dy=dy/scale
 end
end
local function poll(a)
 local held={}
 local count=input.numTouches
 for i=0,count-1 do
  local touch=input:GetTouch(i);local id=touch.touchID;held[id]=true;a.touch=true
  Game.pointer(a,id,touch.position.x/D.scale,touch.position.y/D.scale,not a.held[id])
 end
 if count==0 and input:GetMouseButtonDown(MOUSEB_LEFT) then
  held.mouse=true;Game.pointer(a,'mouse',input.mousePosition.x/D.scale,input.mousePosition.y/D.scale,not a.held.mouse)
 end
 if a.pull and not held[a.pull.id] then
  local v=a.pull.value;a.pull=nil
  if v<.08 or v>=.52 then Game.action(a,'primary') end
 end
 local tap=a.aimTap
 if tap and not held[tap.id] then
  if a.screen=='play' and a.time-tap.time<.38 then E.focus(a.run,tap.foe) end
  a.aimTap=nil
 end
 if a.joy and not held[a.joy.id] then a.joy=nil end;a.held=held
 local key=function(k) return input:GetKeyPress(k) end
 if key(KEY_ESCAPE) or key(KEY_P) then Game.action(a,'back')
 elseif key(KEY_F) and a.screen=='play' then Game.action(a,a.run.nearIncident and 'incident' or 'machine')
 elseif a.screen=='machine' and (key(KEY_1) or key(KEY_2) or key(KEY_3) or key(KEY_4)) then
  local n=key(KEY_1) and 1 or key(KEY_2) and 2 or key(KEY_3) and 3 or 4
  Game.action(a,(a.machine.kind==1 and 'reel' or 'pad')..n)
 elseif a.screen=='machine' and key(KEY_C) then Game.action(a,'collect')
 elseif a.screen=='machine' and key(KEY_R) then Game.action(a,'replay')
 elseif key(KEY_Q) and a.screen=='play' then Game.action(a,'cycle')
 elseif key(KEY_B) and (a.screen=='play' or a.screen=='bag') then Game.action(a,a.screen=='bag' and 'resume' or 'bag')
 elseif key(KEY_M) and (a.screen=='survey' or a.screen=='play') then Game.action(a,a.screen=='survey' and 'resume' or 'survey')
 elseif key(KEY_RETURN) then Game.action(a,'primary')
 elseif a.screen=='stash' and (key(KEY_LEFT) or key(KEY_RIGHT)) then Game.action(a,Cargo.turn(a,key(KEY_LEFT) and -1 or 1))
 elseif a.screen=='map' and (key(KEY_LEFT) or key(KEY_RIGHT)) then Game.action(a,'site'..((a.id+(key(KEY_LEFT) and 8 or 0))%10+1))
 elseif key(KEY_SPACE) or key(KEY_LSHIFT) then Game.action(a,a.screen=='play' and 'dash' or 'primary')
 elseif key(KEY_E) then Game.action(a,'pulse') end
 local function heldKey(l,r) return (input:GetKeyDown(l) or input:GetKeyDown(r)) and 1 or 0 end
 local x=heldKey(KEY_D,KEY_RIGHT)-heldKey(KEY_A,KEY_LEFT);local z=heldKey(KEY_W,KEY_UP)-heldKey(KEY_S,KEY_DOWN)
 if a.joy then x=a.joy.dx/37;z=-a.joy.dy/37 end
 local yaw=math.rad(W.yaw);local c,s=math.cos(yaw),math.sin(yaw)
 return {x=x*c+z*s,z=z*c-x*s,dash=a.dash,pulse=a.pulse}
end
function Game.update(a,dt,cmd)
 dt=math.min(dt,.066);a.time=a.time+dt;a.lock=math.max(0,a.lock-dt);D.size()
 S.update(a,dt)
 local modal=a.panel
 cmd=cmd or poll(a);a.dash=nil;a.pulse=nil
 if a.panel or modal then return end
 if a.screen=='play' and #a.run.pending>0 then Panels.open(a,'swap');return end
 if a.screen=='machine' then
  if not a.background then
   local m=a.machine;local done=m.done
   machineSound(Arcade.tick(a.run,m,dt))
   if m.done and not done then a.lock=.32;D.buttons={} end
  end
  return
 end
 if a.inspect then Inspect.update(a);return end
 if a.loot:IsActive() then a.loot:Update(dt);return end
 if a.screen=='landing' then
  local ok,progress=coroutine.resume(a.loading);assert(ok,progress)
  if coroutine.status(a.loading)=='dead' then
   a.loading=nil;a.transit=nil;change(a,a.background and 'pause' or 'play')
  else a.progress=progress end
  return
 end
 if a.screen~='play' then return end
 local g=a.run;a.pool:Update(dt)
 local left=dt
 while left>0 do
  local h=math.min(left,1/60);E.step(g,h,cmd);left=left-h
 end
 local _,blocked=Arcade.scan(g);g.machineBlocked=blocked
 W.update(g)
 for _,e in ipairs(g.events) do
  if e.sound then S.event(e) else
   local x,y=HUD.point(e.x,e.z,e.h);a.pool:Spawn(e.crit and 'crit' or 'normal',tostring(e.n),x,y,{height=e.crit and 28 or 21,duration=.52,vy=-77,vx=math.sin(g.elapsed*27)*55})
  end
 end
 g.events={}
 if g.phase~='lost' and #g.pending>0 and not g.reveal and not g.rare then
  Panels.open(a,'swap')
 elseif g.rare and not g.reveal and g.phase~='lost' and g.phase~='win' then
  local item=g.rare;g.rare=nil;change(a,'loot')
  a.loot:Play({onReveal=function() S.play('loot'..item.grade) end,tier=item.grade==6 and 4 or 3,drawObject=function(size) Cargo.icon(item,0,0,size) end,
   name=item.name,ribbon=Treasure.grade[item.grade]..'秘宝',note='估价 '..item.price..' 信用点，撤离后入库'},
   function() change(a,a.background and 'pause' or 'play') end)
 elseif g.reveal then
  g.rare=nil
  change(a,'loot');a.loot:Play({onReveal=function() S.play(g.id==1 and 'loot5' or 'loot6') end,tier=g.id==1 and 4 or 3,image='art/'..g.map.art,name=g.map.loot,ribbon='发现秘宝',note='前往蓝色撤离点，安全带回秘宝'},function() g.reveal=false;change(a,a.background and 'pause' or 'play') end)
 elseif g.phase=='win' or g.phase=='lost' then settle(a) end
end
function Game.render(a)
 D.start()
 if a.screen=='machine' then ArcadeView.draw(a) elseif a.inspect then Inspect.draw(a) elseif a.kitPage then Loadout.draw(a) elseif a.screen=='bag' or a.screen=='stash' then Cargo.draw(a) elseif a.screen=='play' then HUD.draw(a) elseif a.screen=='survey' then Chart.draw(a) elseif a.screen=='loot' then a.loot:Draw(a.vg,0,0,D.w,D.h) else Menu.render(a) end
 if a.panel then Panels.draw(a) end
 if a.error then D.box(D.w/2-117,5,234,31);D.text('存档失败，进度仅本次有效',D.w/2,20,15,D.red) end
 D.finish()
end
function Game.focus(a,focus)
 a.background=not focus;S.background=a.background
 if not focus then
  S.stop();a.held={};a.joy=nil;a.pull=nil
  if a.screen=='play' and not a.panel then change(a,'pause') end
 end
end
function Game.stop(a) Inspect.close(a);S.stop();W.close();nvgDelete(a.vg) end
return Game
