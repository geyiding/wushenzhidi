local Game=require('game.Game')
local C=require('game.Career')
local Atlas=require('game.Atlas')
local a
function Start()
 local tag='camp'
 for _,v in ipairs(GetArguments()) do tag=v:match('^%-route=(.*)') or tag end
 local name=tag:match('^%a+');local id=tonumber(tag:match('%d+')) or 1
 a=Game.start('ws_demo_qa_deck_')
 local s=C.fresh()
 if tag:find('Full') then
  s.coins=23764;s.metal=157;s.u1=3;s.u4=2;s.s1=1;s.s3=2;s.s5=1
  for j=1,9 do s[Atlas[j].icon]=1;s['box'..j]=1;s[Atlas[j].timeKey]=123+j end
  for i=2,9 do s['own'..i]=1 end
 end
 a.save=s;a.id=id;a.region=Atlas[id].region;a.screen=name:gsub('Full',''):gsub('Narrow','')
 if a.screen=='gear' then s.gun=id;if id>1 then s['own'..id]=1 end end
 if a.screen=='shop' then a.arms=id end
 if a.screen=='vault' then a.exhibit=tag:find('Full') and 2 or 1 end
 if a.screen=='offer' then a.screen='shop';s.coins=1000;s.own2=0;Game.action(a,'buy2');assert(a.offer) end
 if a.screen=='reading' then a.screen='vault';a.reading=id end
 if a.screen=='win' or a.screen=='lost' or a.screen=='pause' then
  a.run=require('game.Expedition').new(id,s)
  local g=a.run;g.phase=a.screen;g.lootCount=4;g.value=3845;g.kills=28;g.elapsed=176;g.opened=4
  g.bag={[id*15]=1,[id*15-1]=2,[id*15-3]=1}
  g.value=0;for i,count in pairs(g.bag) do g.value=g.value+count*require('game.Treasure').items[i].price end
  a.reward={first=true,coins=550,metal=9,treasure=g.value}
 end
 SubscribeToEvent('Update','TestUpdate');SubscribeToEvent(a.vg,'NanoVGRender','DrawTest')
end
function DrawTest() Game.render(a) end
function TestUpdate() Game.update(a,.033,{}) end
function Stop() Game.stop(a) end
