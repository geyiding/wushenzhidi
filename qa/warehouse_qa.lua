local Game=require('game.Game')
local D=require('ui.Draw')
local T=require('game.Treasure')
local Save=require('game.Profile')
local a,co,tag
local prefix='ws_demo_qa_warehouse_'
local function wait(n) for _=1,n or 1 do coroutine.yield() end end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2
  assert(D.pick(x,y)==key,key)
  Game.pointer(a,7,x,y,true);wait();return
 end end
 error('Missing '..key..' in '..a.screen)
end
local function flow()
 wait(3);tap('camp');tap('stash')
 if tag=='empty' then assert(T.total(a.save)==0);return end
 if tag=='first' then
  tap('track');assert(a.flash);tap('page2');tap('pick29');tap('visit2')
  assert(a.screen=='map' and a.id==2);print('WAREHOUSE clue and map PASS');return
 end
 if tag=='bagview' then
  tap('back');tap('visit1');tap('launch')
  while a.screen=='landing' do wait() end
  a.run.bag[4]=1;a.run.lootCount=1;a.run.value=T.items[4].price
  tap('bag');tap('inspect');wait(3);tap('close');tap('resume')
  assert(a.screen=='play');print('WAREHOUSE bag inspect restore PASS');return
 end
 local target=tonumber(tag:match('%d+')) or 15
 if tag=='all' then
  for site=1,10 do
   if site>1 then tap('page'..site) end
   for j=1,15 do
    local id=(site-1)*15+j
    tap('pick'..id);assert(a.pick==id and D.images[string.format('relics/%03d.png',id)])
   end
  end
  print('WAREHOUSE 150/150 thumbnails loaded and selected')
  tap('page1');tap('pick15');tap('pin')
  assert(T.pinned(Save.load(prefix),T.items[15]))
  tap('collection');assert(a.pick==15);tap('folio2');tap('folio1')
  tap('inspect');wait(3);tap('inView');tap('resetView');tap('close')
  tap('sell15');tap('cancel');assert(a.save.stock15==2)
  tap('sell0');tap('sellok');assert(a.save.stock15==1)
  tap('sell15');tap('sellok')
  assert(a.save.stock15==0 and T.seen(Save.load(prefix),T.items[15]))
  tap('pin');tap('goods');tap('gear');assert(a.screen=='gear')
  tap('camp');tap('stash');tap('shop');assert(a.screen=='shop')
  print('WAREHOUSE pin, page, inspect, sales, save and navigation PASS');return
 end
 local site=(target-1)//15+1
 for i=2,site do tap('page'..i) end
 tap('pick'..target)
 if tag:match('^inspect') then
  tap('inspect');wait(7)
  Game.pointer(a,9,D.w/2,D.h/2,true);Game.pointer(a,9,D.w/2+106,D.h/2+54,false)
  assert(a.inspect.angle>20)
 elseif tag:match('^fav') then tap('pin');tap('collection')
 elseif tag:match('^sell') then tap('sell'..target)
 end
 print('WAREHOUSE '..tag..' ready')
end
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 prefix=prefix..tag..'_'
 for j=0,1 do local f=prefix..j..'.json';if fileSystem:FileExists(f) then fileSystem:Delete(f) end end
 a=Game.start(prefix);a.save.coins=7586;a.save.metal=128
 if tag~='empty' and tag~='first' then
  for i=1,10 do a.save['book'..i]=32767 end
  for i=1,150 do a.save['stock'..i]=i%7==1 and 2 or 1 end
 end
 co=coroutine.create(flow)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)~='dead' then local ok,err=coroutine.resume(co);assert(ok,err) end
 Game.update(a,.05,{})
end
function Stop() Game.stop(a) end
