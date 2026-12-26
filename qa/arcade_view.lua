-- The field, spin and trip cases walk from a normal landing with movement
-- commands. Dial and memory previews use a cleared patrol and a preset camera.
local Game=require('game.Game')
local D=require('ui.Draw')
local E=require('game.Expedition')
local A=require('game.Arcade')
local T=require('game.Treasure')
local Save=require('game.Profile')
local a,co,cmd,tag,prefix
local function wait(n) for i=1,n or 1 do coroutine.yield() end end
local function button(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do
  if b.key==key then
   local x,y=b.x+b.w/2,b.y+b.h/2;assert(D.pick(x,y)==key,key)
   return x,y
  end
 end
 error('Missing '..key..' on '..a.screen)
end
local function tap(key)
 local x,y=button(key);Game.pointer(a,38,x,y,true);wait()
end
local function flow()
 wait(4);tap('camp');tap('visit1');tap('launch')
 while a.screen=='landing' do wait() end
 local g=a.run
 if tag=='markers' then tap('survey');tap('machinepin1');assert(g.pin==g.machines[1]);return end
 local index=tag:match('^dial') and 2 or tag:match('^memory') and 3 or 1
 local m=g.machines[index]
 if index~=1 then
  g.foes={};g.packs={};g.p.x=m.x;g.p.z=m.z-2.3;wait(6)
 else
  local path=assert(g.terrain.route(g.p,m))
  while not g.machine do
   local p=g.terrain.waypoint(g.p,path);cmd={x=p.x-g.p.x,z=p.z-g.p.z}
   assert(g.elapsed<7);wait()
  end
  cmd={};wait(3)
 end
 assert(g.machine==m)
 if tag=='field' then return end
 tap('machine');assert(a.screen=='machine');local t=g.elapsed
 if tag=='intro' then return end
 if tag=='dialPlay' then
  tap('primary')
  for j=1,3 do
   while m.state~='sweep' or m.t*m.speed<math.pi-.09 do wait() end
   tap('primary')
  end
  wait(19);assert(m.hits==3 and m.done and g.kit.loot==1 and g.kit.guns[m.gun]>=4)
  print('ARCADE dial three hits, weapon in kit PASS')
  return
 elseif tag=='memoryPlay' then
  tap('primary');while m.state~='input' do wait() end
  tap('pad'..(m.pattern[1]%4+1));assert(m.state=='wrong')
  while m.state~='input' do wait() end
  for _,i in ipairs(m.pattern) do tap('pad'..i) end
  assert(m.done and g.lootCount==1);wait(14)
  print('ARCADE memory wrong / retry / exact sequence PASS')
  return
 elseif tag=='dial' then
  tap('primary');wait(9)
  assert(m.state=='sweep');return
 elseif tag=='memory' then
  tap('primary');wait(11);assert(m.state=='show');return
 end
 if tag=='choice' or tag=='settled' then
  -- For the UI capture only, ensure the first pull lands on a pair.
  m.reels={1,1,2}
 end
 local x,y=button('lever')
 Game.pointer(a,37,x,y-18,true);Game.pointer(a,37,x,y+24,false)
 if tag=='grip' then wait(1);return end
 Game.pointer(a,37,x,y+200,false)
 if tag=='choice' or tag=='settled' then m.turns={15,15,15} end
 wait(8)
 assert(m.state=='rolling' and m.spins==1)
 if tag=='spin' then return end
 local frozen=m.t;Game.focus(a,false);wait(5);assert(m.t==frozen);Game.focus(a,true)
 tap('back');assert(a.screen=='play');tap('machine');assert(m.spins==1)
 while m.state=='rolling' do wait() end
 if tag=='choice' then return end
 if tag=='settled' then tap('collect');wait(6);return end
 if m.state=='choice' then
  local fixed1,fixed3=m.reels[1],m.reels[3]
  tap('reel2');tap('primary');while not m.done do wait() end
  assert(m.spins==2 and m.reels[1]==fixed1 and m.reels[3]==fixed3)
 end
 while not m.done do wait() end
 assert(g.lootCount==m.amount and g.bag[m.item.id]==m.amount and g.value==m.item.price*m.amount)
 assert(g.elapsed-t<.6)
 print('ARCADE drag / background / resume / holds / exact payout '..m.label)
 if tag=='result' then wait(11);return end
 tap('back');assert(not g.machine)
 tap('bag');tap('depart')
 if not g.departure then
  while not select(2,T.dock(g)) do
   cmd={x=g.stations[1].x-g.p.x,z=g.stations[1].z-g.p.z};assert(g.elapsed<16);wait()
  end
  cmd={};tap('bag');tap('depart')
 end
 while a.screen=='play' do wait() end
 assert(a.screen=='win' and g.cargoOnly)
 local s=Save.load(prefix);assert(s['stock'..m.item.id]==m.amount and s.sun==0)
 print('ARCADE landing / claim / extract / profile reload PASS')
end
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 tag=tag:gsub('%d+$','');prefix='ws_demo_qa_arcade_'..tag..'_'
 for i=0,1 do local file=prefix..i..'.json';if fileSystem:FileExists(file) then fileSystem:Delete(file) end end
 audio:SetMasterGain(SOUND_EFFECT,.004);audio:SetMasterGain(SOUND_MUSIC,.004)
 a=Game.start(prefix);co=coroutine.create(flow)
 SubscribeToEvent('Update','Tick');SubscribeToEvent(a.vg,'NanoVGRender','Render')
end
function Tick()
 if coroutine.status(co)=='dead' then return end
 local ok,err=coroutine.resume(co);assert(ok,err)
 Game.update(a,.05,cmd)
end
function Render() Game.render(a) end
function Stop() Game.stop(a) end
