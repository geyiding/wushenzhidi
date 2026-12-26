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
 a.screen=screen;a.sale=nil;a.offer=nil;a.flash=nil;a.reading=nil;a.joy=nil;a.lock=.16;a.dash=nil;a.pulse=nil;D.buttons={}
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
 W.close();a.run=E.new(a.id,a.save);a.pool=Numbers.CreateFloatPool(42);a.loading=coroutine.create(function() W.open(a.run) end);a.progress=0;change(a,'landing')
end
local function settle(a)
 local g=a.run
 a.reward=C.reward(a.save,g);if a.reward then persist(a) end
 change(a,g.phase);a.lock=.52
end
local rooms={map=true,shop=true,gear=true,ship=true,skills=true,board=true,vault=true}
function Game.action(a,key)
 if not key or a.lock>0 then return end
 local s=a.screen
 if a.inspect then Inspect.action(a,key);return end
 if a.loot:IsActive() then a.loot:Tap();a.lock=.17;return end
 if a.sale then
  if key=='sellok' then
   local ok=Treasure.sell(a.save,a.sale)
   if ok then persist(a);a.flash='已售出，获得 '..a.sale.value..' 信用点' else a.flash='库存或余额已变化' end
   a.untilTime=a.time+1.65
  elseif key~='cancel' and key~='back' then return end
  a.sale=nil;a.lock=.21;D.buttons={};S.play('ui_click');return
 end
 if a.reading then
  if key=='back' or key=='primary' or key=='close' then a.reading=nil;a.lock=.18;D.buttons={} end
  return
 end
 if a.offer then
  if key=='ok' then
   local ok,msg=C.trade(a.save,a.offer.action,a.offer.idx);if ok then persist(a) end
   a.flash=msg;a.untilTime=a.time+1.8
  elseif key~='back' and key~='cancel' then return end
  a.offer=nil;a.lock=.21;D.buttons={};S.play('ui_click');return
 end
 if key=='primary' then key=({title='camp',camp='map',map='launch',pause='resume',survey='resume',bag='resume',stash=a.stashFrom or 'camp',guide='home',win='next',lost='launch',confirm='pause',ending='camp'})[s]
 elseif key=='back' then key=({play='pause',pause='resume',survey='resume',bag='resume',stash=a.stashFrom or 'camp',guide='home',confirm='pause',camp='home',win='next',lost='camp',ending='camp'})[s] or (rooms[s] and 'camp') end
 if not key then return end
 if key=='dash' or key=='pulse' then if s=='play' then a[key]=true end;return end
 S.play('ui_click')
 local act,num=key:match('^(%a+)(%d+)$');local i=tonumber(num)
 if key=='inspect' and (s=='bag' or s=='stash') then Inspect.open(a)
 elseif key=='bag' and s=='play' then
  S.stop();change(a,'bag');Cargo.select(a,a.id)
 elseif key=='depart' and s=='bag' then Treasure.depart(a.run);change(a,'play')
 elseif key=='stash' and (s=='camp' or s=='vault') then
  a.stashFrom=s;change(a,'stash');Cargo.select(a,a.save.lastFind>0 and a.save.lastFind or a.id)
 elseif key=='goods' and s=='stash' then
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
 elseif key=='sound' then a.save.sound=not a.save.sound;S.enabled=a.save.sound;if not S.enabled then S.stop() end;persist(a);a.lock=.15
 elseif act=='read' and s=='vault' and a.save['box'..i]==1 then a.reading=i;D.buttons={};a.lock=.17
 elseif act=='site' and E.planets[i] then a.id=i;a.region=E.planets[i].region;a.lock=.1
 elseif act=='region' then a.region=i;a.lock=.1
 elseif act=='visit' then a.id=i;a.region=E.planets[i].region;change(a,'map')
 elseif key=='next' and a.reward and a.reward.ending then change(a,'ending')
 elseif key=='camp' or key=='home' or key=='next' then
  W.close();a.run=nil;a.reward=nil;a.id=C.next(a.save);a.region=E.planets[a.id].region;change(a,key=='home' and 'title' or 'camp')
 elseif rooms[key] then
  if key=='board' then for n=1,10 do if C.done(a.save,n) and a.save['paid'..n]==0 then a.region=E.planets[n].region;break end end end
  if key=='shop' and s~='vault' then for n=1,5 do if C.done(a.save,n*2-1) and a.save['buy'..n]==0 then a.region=n;break end end end
  change(a,key)
 elseif key=='guide' then change(a,'guide')
 elseif key=='launch' and (s=='map' or s=='lost') then launch(a)
 elseif key=='survey' and s=='play' then
  S.stop();change(a,'survey')
 elseif key=='unpin' and s=='survey' then
  a.run.pin=nil;a.run.path=nil;a.flash=nil;a.lock=.15
 elseif act=='warp' and s=='survey' then
  local ok,msg=Explore.travel(a.run,i)
  if ok then
   a.loading=coroutine.create(function() W.warp(a.run) end)
   a.progress=0;a.transit=true;a.pool=Numbers.CreateFloatPool(42);S.play('objective');change(a,'landing')
  else a.flash=msg;a.untilTime=a.time+1.6 end
 elseif key=='pause' then S.stop();change(a,'pause')
 elseif key=='resume' then change(a,'play')
 elseif key=='ask' then change(a,'confirm')
 elseif act and rooms[s] then
  local q,msg=C.quote(a.save,act,i)
  if q and not q.error and (act=='equip' or act=='claim') then
   local ok,info=C.trade(a.save,act,i);if ok then persist(a) end;a.flash=info;a.untilTime=a.time+1.5
  elseif q and not q.error then q.action=act;q.idx=i;a.offer=q
  else a.flash=msg or q.error;a.untilTime=a.time+1.65 end
  a.lock=.18;D.buttons={}
 end
end
function Game.pointer(a,id,x,y,press)
 if a.inspect then Inspect.pointer(a,id,x,y,press);return end
 if press then
  if a.loot:IsActive() then Game.action(a,'primary');return end
  local action=D.pick(x,y)
  if action then Game.action(a,action);return end
  if a.screen=='survey' and a.lock<=0 then Chart.mark(a,x,y);return end
  if a.screen=='play' and not a.joy and x<D.w*.65 and a.lock<=0 then a.joy={x=x,y=y,dx=0,dy=0,id=id} end
 end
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
 if a.joy and not held[a.joy.id] then a.joy=nil end;a.held=held
 local key=function(k) return input:GetKeyPress(k) end
 if key(KEY_ESCAPE) or key(KEY_P) then Game.action(a,'back')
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
 cmd=cmd or poll(a);a.dash=nil;a.pulse=nil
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
 W.update(g)
 for _,e in ipairs(g.events) do
  if e.sound then S.play(e.sound) else
   local x,y=HUD.point(e.x,e.z,e.h);a.pool:Spawn(e.crit and 'crit' or 'normal',tostring(e.n),x,y,{height=e.crit and 28 or 21,duration=.52,vy=-77,vx=math.sin(g.elapsed*27)*55})
  end
 end
 g.events={}
 if g.rare and not g.reveal and g.phase~='lost' and g.phase~='win' then
  local item=g.rare;g.rare=nil;change(a,'loot');S.play('crate_open')
  a.loot:Play({tier=item.grade==6 and 4 or 3,drawObject=function(size) Cargo.icon(item,0,0,size) end,
   name=item.name,ribbon=Treasure.grade[item.grade]..'秘宝',note='估价 '..item.price..' 信用点，撤离后入库'},
   function() change(a,a.background and 'pause' or 'play') end)
 elseif g.reveal then
  g.rare=nil
  change(a,'loot');a.loot:Play({tier=g.id==1 and 4 or 3,image='art/'..g.map.icon..'.png',name=g.map.loot,ribbon='发现秘宝',note='前往蓝色撤离点，安全带回秘宝'},function() g.reveal=false;change(a,a.background and 'pause' or 'play') end)
 elseif g.phase=='win' or g.phase=='lost' then settle(a) end
end
function Game.render(a)
 D.start()
 if a.inspect then Inspect.draw(a) elseif a.screen=='bag' or a.screen=='stash' then Cargo.draw(a) elseif a.screen=='play' then HUD.draw(a) elseif a.screen=='survey' then Chart.draw(a) elseif a.screen=='loot' then a.loot:Draw(a.vg,0,0,D.w,D.h) else Menu.render(a) end
 if a.error then D.box(D.w/2-117,5,234,31);D.text('存档失败，进度仅本次有效',D.w/2,20,15,D.red) end
 D.finish()
end
function Game.focus(a,focus)
 a.background=not focus
 if not focus then
  S.stop();a.held={};a.joy=nil
  if a.screen=='play' then change(a,'pause') end
 end
end
function Game.stop(a) Inspect.close(a);S.stop();W.close();nvgDelete(a.vg) end
return Game
