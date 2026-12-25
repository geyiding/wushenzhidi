local E=require('game.Expedition')
local W=require('game.World')
local Save=require('game.Profile')
local S=require('game.Sound')
local D=require('ui.Draw')
local Menu=require('ui.Menus')
local HUD=require('ui.HUD')
local Numbers=require('ui.NumberFont')
local Loot=require('ui.LootReveal')
local Game={}
local function change(a,screen)
 a.screen=screen;a.joy=nil;a.lock=.16;a.dash=nil;a.pulse=nil;D.buttons={}
end
local function persist(a)
 a.error=not Save.write(a.save)
end
function Game.start(prefix)
 local a={time=0,screen='title',lock=0,id=1,save=Save.load(prefix),held={},loot=Loot.New(),vg=nvgCreate(1)}
 D.init(a.vg);D.size();Numbers.Configure({assetBasePath='ui/number_fonts'})
 Loot.Configure({fontFace='sans',promptBottomOffset=37});input.mouseVisible=true;S.open();S.enabled=a.save.sound
 return a
end
local function launch(a)
 if a.id==2 and a.save.sun==0 then return end
 W.close();a.run=E.new(a.id,a.save);a.pool=Numbers.CreateFloatPool(42);a.loading=coroutine.create(function() W.open(a.run) end);a.progress=0;change(a,'landing')
end
local function settle(a)
 local g=a.run
 if g.phase=='win' then
  local k=g.map.icon;local n=a.save[k];a.save[k]=n+1;a.save.kills=a.save.kills+g.kills
  a.bonus=n>0 and ('已入库  ·  共 '..(n+1)..' 件') or k=='sun' and '步枪伤害 +4  ·  霜裂冰原已开放' or '护盾上限 +20  ·  双星探索完成'
  persist(a)
 end
 change(a,g.phase);a.lock=.52
end
function Game.action(a,key)
 if not key or a.lock>0 then return end
 local s=a.screen
 if a.loot:IsActive() then a.loot:Tap();a.lock=.17;return end
 if key=='primary' then key=({title='map',map='launch',pause='resume',guide='home',win='next',lost='launch',confirm='pause'})[s]
 elseif key=='back' then key=({play='pause',pause='resume',guide='home',confirm='pause',map='home',win='next',lost='map'})[s] end
 if not key then return end
 if key=='dash' or key=='pulse' then if s=='play' then a[key]=true end;return end
 S.play('ui_click')
 if key=='sound' then a.save.sound=not a.save.sound;S.enabled=a.save.sound;if not S.enabled then S.stop() end;persist(a);a.lock=.15
 elseif key=='planet1' or key=='planet2' then a.id=key=='planet1' and 1 or 2
 elseif key=='map' or key=='home' or key=='next' then
  if key=='next' and a.id==1 then a.id=2 end
  W.close();a.run=nil;change(a,key=='home' and 'title' or 'map')
 elseif key=='guide' then change(a,'guide')
 elseif key=='launch' then launch(a)
 elseif key=='pause' then S.stop();change(a,'pause')
 elseif key=='resume' then change(a,'play')
 elseif key=='ask' then change(a,'confirm') end
end
function Game.pointer(a,id,x,y,press)
 if press then
  if a.loot:IsActive() then Game.action(a,'primary');return end
  local action=D.pick(x,y)
  if action then Game.action(a,action);return end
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
 elseif key(KEY_RETURN) then Game.action(a,'primary')
 elseif a.screen=='map' and (key(KEY_LEFT) or key(KEY_RIGHT)) then Game.action(a,a.id==1 and 'planet2' or 'planet1')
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
 if a.loot:IsActive() then a.loot:Update(dt);return end
 if a.screen=='landing' then
  local ok,progress=coroutine.resume(a.loading);assert(ok,progress)
  if coroutine.status(a.loading)=='dead' then
   a.loading=nil;change(a,a.background and 'pause' or 'play')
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
 if g.reveal then
  change(a,'loot');a.loot:Play({tier=g.id==1 and 4 or 3,image='art/'..g.map.icon..'.png',name=g.map.loot,ribbon='发现秘宝',note='返回降落点，撤离后入库'},function() g.reveal=false;change(a,a.background and 'pause' or 'play') end)
 elseif g.phase=='win' or g.phase=='lost' then settle(a) end
end
function Game.render(a)
 D.start()
 if a.screen=='play' then HUD.draw(a) elseif a.screen=='loot' then a.loot:Draw(a.vg,0,0,D.w,D.h) else Menu.render(a) end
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
function Game.stop(a) S.stop();W.close();nvgDelete(a.vg) end
return Game
