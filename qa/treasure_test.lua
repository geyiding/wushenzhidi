package.path='scripts/?.lua;'..package.path
local C=require('game.Career')
local E=require('game.Expedition')
local T=require('game.Treasure')
local s=C.fresh()
local names,prices={},{}
local total=0
for id=1,10 do
 local g=E.new(id,s)
 total=total+#g.stashes
 for _,v in ipairs(g.stashes) do assert(g.terrain.route(g.p,v) and g.terrain.depth(v.x,v.z)>2) end
 local possible={}
 for _,source in ipairs({'salvage','cache','puzzle','guard'}) do
  local grades={0,0,0,0,0,0}
  for n=1,10000 do
   local t=T.roll(id,source,function(max) return max==10000 and n or 1+(n-1)%max end)
   assert(t.site==id);possible[t.id]=true;grades[t.grade]=grades[t.grade]+1
  end
  if id==1 then print('Drops per 10000',source,table.concat(grades,',')) end
 end
 for i=id*15-14,id*15 do
  local v=T.items[i];assert(possible[i] and not names[v.name] and v.price>0)
  names[v.name]=true;prices[#prices+1]=v.price
  g.bag[i]=2;g.lootCount=g.lootCount+2;g.value=g.value+v.price*2
 end
 local before=C.stats(s)
 g.phase='lost';assert(not C.reward(s,g) and s['book'..id]==0)
 g.phase='win';g.cargoOnly=true;assert(C.reward(s,g) and not C.reward(s,g))
 assert(not C.done(s,id) and C.best(s,id)==0 and C.validate(s))
 local after=C.stats(s);for key,value in pairs(before) do assert(value==after[key],key) end
end
table.sort(prices)
print('Unique goods, min/max credits and connected salvage boxes',#prices,prices[1],prices[#prices],total)
local types,count,value=T.total(s)
assert(types==150 and count==300)
local q=T.sale(s,0);assert(q.qty==150 and q.value==value/2)
assert(T.sell(s,q) and not T.sell(s,q) and s.coins==value/2)
for i=1,150 do assert(T.sell(s,T.sale(s,i))) end
types,count=T.total(s)
assert(types==150 and count==0 and s.coins==value and C.validate(s))
local old=C.fresh()
for k in pairs(old) do if k:match('^own[4-9]') or k:match('^book') or k:match('^stock') then old[k]=nil end end
old.lastFind=nil;old.own3=1;old.gun=3;assert(C.validate(old) and old.gun==3 and old.stock150==0)
local function enemy(g,x,z,kind)
 local v={x=x+g.p.x,z=z+g.p.z,id=#g.foes+1,hp=3000,max=3000,kind=kind or 'drone',stun=0,flash=0,cd=20,face=0}
 g.foes[#g.foes+1]=v;return v
end
local coins=s.coins
for i=1,9 do
 if i>1 then assert(C.trade(s,'buy',i) and not C.trade(s,'buy',i)) end
 assert(C.validate(s))
 local g=E.new(1,s);local primary=enemy(g,0,1.7);local line=enemy(g,0,3.4);local flank=enemy(g,2.5,0)
 local far=enemy(g,9,0);local locked=enemy(g,-1,0);locked.locked=true
 E.step(g,.016,{})
 assert(3000-primary.hp==g.stats.dmg and locked.hp==3000)
 if i==1 or i==3 or i==5 or i==7 then assert(line.hp==3000 and flank.hp==3000) end
 if i==2 or i==4 or i==6 or i==9 then assert(line.hp<3000 and flank.hp<3000) end
 if i==8 then assert(line.hp<3000 and flank.hp==3000) end
 assert(far.hp==3000)
 if i==5 or i==7 then
  for _=1,25 do E.step(g,.016,{}) end
  if i==5 then assert(primary.chill and primary.stun>0) else assert(3000-primary.hp==4*g.stats.dmg) end
 end
 if i>=7 then assert(g.ammo==0 and g.reload==0) else assert(g.ammo<g.stats.mag) end
 print('Weapon',i,g.stats.weapon,g.stats.ammo,g.stats.dmg,'PASS')
end
local g=E.new(1,s);local b=g.stashes[1];g.p.x=b.x;g.p.z=b.z
for _=1,24 do E.step(g,.016,{}) end
assert(not b.got and g.searching)
g.p.x=g.map.start[1];g.p.z=g.map.start[2];E.step(g,.016,{})
assert(not b.got and b.progress==0 and not g.searching)
T.take(g,'guard');T.depart(g);assert(g.departure)
g.p.x=g.p.x+5;E.step(g,.016,{});assert(not g.departure and not g.cargoOnly)
print('HAUL PASS: no combat buffs, sales, migration, death, interrupted search and departure')
