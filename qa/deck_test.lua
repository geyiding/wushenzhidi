-- Local UI traversal. A single previous clear and a test budget allow the first upgrades.
local Game=require('game.Game')
local Atlas=require('game.Atlas')
local C=require('game.Career')
local D=require('ui.Draw')
local Profile=require('game.Profile')
local a,co,prefix
local function wait(n) for _=1,n or 1 do coroutine.yield() end end
local function tap(key)
 while a.lock>0 do wait() end
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2
  assert(x>0 and x<D.w and y>0 and y<D.h and D.pick(x,y)==key,'bad hit '..key)
  Game.pointer(a,2,x,y,true);wait();return
 end end
 error('Missing '..key..' on '..a.screen)
end
local function flow()
 wait(3);tap('camp');tap('map');tap('site3');tap('catalog45');assert(a.pick==45)
 tap('back');assert(a.screen=='map' and a.id==3)
 tap('board');tap('region1');tap('claim1');assert(a.save.paid1==1)
 tap('vault')
 for r=1,5 do
  tap('region'..r)
  for slot=1,5 do tap('exhibit'..slot);assert(a.exhibit==slot) end
  assert(D.images[Atlas[r*2-1].art] and D.images[Atlas[r*2].art] and D.images['objects/buy'..r..'.png'])
 end
 assert(D.images['objects/archive.png'])
 print('DECK all 25 journal entries loaded')
 tap('region1');tap('exhibit2');assert(a.exhibit==2)
 tap('read1');assert(#D.buttons==1 and a.reading==1);tap('close')
 tap('shop');tap('collect1');assert(#D.buttons==2);tap('cancel');assert(a.save.buy1==0)
 tap('collect1');tap('ok');assert(a.save.buy1==1)
 tap('gear');for i=1,9 do assert(D.images['objects/weapon'..i..'.png']) end;tap('shopgun9');assert(a.arms==2 and a.wantGun==9)
 tap('buy9');tap('ok');assert(a.save.gun==9)
 tap('gear');tap('equip1');tap('upgrade1');tap('ok');assert(a.save.u1==1)
 tap('ship');tap('upgrade4');tap('ok');assert(a.save.u4==1)
 tap('skills');tap('learn1');tap('ok');assert(a.save.s1==1)
 tap('reset0');tap('ok');assert(a.save.s1==0)
 tap('camp');tap('stash');tap('back');tap('visit3')
 assert(a.id==3 and a.screen=='map' and not a.error)
 local s=Profile.load(prefix)
 assert(s.gun==1 and s.own9==1 and s.u1==1 and s.u4==1 and s.buy1==1 and s.paid1==1 and C.summary(s).points==1)
 print('DECK 8 screens, loot preview, contracts, archive, trade, gear, ship, skills and reload PASS')
end
function Start()
 prefix='ws_demo_qa_deck_flow_'..graphics:GetWidth()..'_'
 for i=0,1 do local path=prefix..i..'.json';if fileSystem:FileExists(path) then fileSystem:Delete(path) end end
 a=Game.start(prefix);a.save.coins=6000;a.save.metal=200;a.save.sun=1;a.save.box1=1
 co=coroutine.create(flow)
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if coroutine.status(co)~='dead' then local ok,msg=coroutine.resume(co);assert(ok,msg) end
 Game.update(a,.066,{})
end
function Stop() Game.stop(a) end
