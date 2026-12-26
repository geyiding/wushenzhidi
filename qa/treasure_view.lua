local Game=require('game.Game')
local T=require('game.Treasure')
local D=require('ui.Draw')
local a,tag,ready
local function tap(key)
 for _,b in ipairs(D.buttons) do if b.key==key then
  local x,y=b.x+b.w/2,b.y+b.h/2
  assert(D.pick(x,y)==key);Game.pointer(a,8,x,y,true);return
 end end
 error('missing '..key)
end
function Start()
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 a=Game.start('ws_demo_qa_cargo_view_')
 a.save.coins=5000
 local s=a.save
 if tag=='stash' or tag=='sale' or tag=='book' then
  s.book1=32767
  for i=1,15 do s['stock'..i]=i%4+1 end
  a.screen='camp';Game.action(a,'stash')
 elseif tag=='shop' or tag=='arms' then a.screen='shop';a.arms=tag=='shop' and 1 or 2
 elseif tag=='gear' or tag=='camp' or tag=='vault' then a.screen=tag
 else
  local gun=tonumber(tag:match('%d+')) or 1
  s.gun=gun;if gun>1 then s['own'..gun]=1 end
  a.screen='map';a.id=1;Game.action(a,'launch')
  local g=a.run
  if tag=='bag' or tag=='rare' then
   for _,id in ipairs({1,2,5,8,10,12,13,15}) do g.bag[id]=1;g.value=g.value+T.items[id].price;g.lootCount=g.lootCount+1 end
   if tag=='rare' then g.rare=T.items[15] end
  elseif tag=='search' then
   local o=g.stashes[1];g.p.x=o.x+1;g.p.z=o.z
  elseif tag:match('weapon') then
   local o=g.packs[1];g.p.x=o.x;g.p.z=o.z;g.elapsed=7
  end
 end
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate()
 if a.screen~='landing' then
  ready=(ready or 0)+1
  if ready==14 and tag=='sale' then tap('sell0') end
  if ready==14 and tag=='bag' then tap('bag') end
  if ready==14 and tag=='book' then tap('page2') end
 end
 Game.update(a,.033,{})
end
function Stop() if a then Game.stop(a) end end
