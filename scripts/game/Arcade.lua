-- A cabinet owns its attempt until extraction. Closing its panel cannot
-- roll a new prize, rewind a spin or duplicate a completed transaction.
local T=require('game.Treasure')
local Supplies=require('game.Supplies')
local A={}
A.names={'星运贩卖机','磁轨校准仪','回声记忆台'}
A.colors={0xffbb49,0x54ebff,0xc89aff}
local pi=math.pi
local function d2(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end
local function clear(g,p)
 if g.terrain.depth(p.x,p.z)<2.35 then return false end
 for _,list in ipairs({g.crates,g.stashes,g.chests,g.stations,g.keys,g.machines}) do
  for _,o in ipairs(list) do
   if d2(o,p)<5.5^2 then return false end
   if o.lock then for _,b in ipairs(o.lock.plates) do if d2(b,p)<6^2 then return false end end end
  end
 end
 for _,v in ipairs(g.map.hazards) do
  if (p.x-v[1])^2+(p.z-v[2])^2<(v[3]+3)^2 then return false end
 end
 return true
end
local function place(g,room,kind,first)
 for i=0,45 do
  local angle=(first and 2.1 or .71*g.id+kind)+i*2.4
  local r=first and 7.4+i%4 or 8+i%7
  local p={x=room.x+r*math.sin(angle),z=room.z+r*math.cos(angle)}
  if clear(g,p) and g.terrain.clear(room,p,1.1) then
   p.kind=kind;p.first=first;p.state='idle';p.t=0;p.seen=first
   p.order=#g.machines+1;g.machines[p.order]=p
   return true
  end
 end
end
function A.place(g)
 g.machines={}
 if g.kit.profile.provisioned==0 then place(g,g.p,1,true) end
 local count=#g.packs-2
 local occupied={}
 if #g.machines==0 then
  for j=1,count do
   if place(g,g.packs[j],1,false) then occupied[j]=true;break end
  end
 end
 for index,kind in ipairs({2,3,1}) do
  local start=({2,math.floor(count*.41),math.floor(count*.78)})[index]
  for j=0,count-1 do
   local pos=(start+j-1)%count+1
   if not occupied[pos] and place(g,g.packs[pos],kind,false) then occupied[pos]=true;break end
  end
 end
end
function A.scan(g)
 local near
 for _,m in ipairs(g.machines) do
  local d=d2(m,g.p)
  if not m.done and d<19^2 and g.terrain.clear(g.p,m) then
   m.seen=true
   if d<=4.25^2 then near=m end
  end
 end
 g.machine=near
 if not near then return end
 if g.boarding or g.timer or g.departure then return nil,'撤离中无法操作' end
 if g.puzzle or g.supplying or g.searching then return nil,'请先完成当前交互' end
 for _,v in ipairs(g.foes) do
  if v.hp>0 and v.kind~='courier' and (d2(g.p,v)<9^2 or v.warn and d2(g.p,v)<17^2) and g.terrain.clear(g.p,v) then
   return nil,'先清理附近敌人'
  end
 end
 return near
end
local function nextPattern(g,m)
 m.pattern={}
 for i=1,3+math.ceil(g.map.region/2) do
  local n=math.random(4)
  if n==m.pattern[i-1] then n=n%4+1 end
  m.pattern[i]=n
 end
 m.errors=0
end
function A.prepare(g,m)
 if m.prepared then return end
 m.prepared=true
 if m.kind==1 then
  local deep=m.first and 0 or 1
  local slots={math.random(1,4)+deep*3,math.random(5,6)+deep*2,7+deep*3,math.random(8,9)+deep*3,10+deep*3}
  m.symbols={}
  for j,n in ipairs(slots) do m.symbols[j]=T.items[(g.id-1)*15+n] end
  m.reels={1,3,2};m.spins=0
 elseif m.kind==2 then
  m.gun=math.random(1,9);m.hits=0;m.perfect=0;m.round=0
 else nextPattern(g,m) end
end
local function finish(m,name,tier)
 m.done=true;m.state='result';m.t=0;m.label=name;m.tier=tier
 return 'loot'..tier
end
local function give(g,m,item,count)
 local _,stored=T.award(g,item,count,true);m.waiting=stored==false
 m.item=item;m.amount=count
 return finish(m,item.name..'  × '..count,item.grade)
end
function A.payout(m)
 local a,b,c=table.unpack(m.reels)
 if a==b and a==c then return m.symbols[a],3,1 end
 if a==b then return m.symbols[a],2,3 end
 if b==c then return m.symbols[b],2,1 end
 if a==c then return m.symbols[c],2,2 end
 return m.symbols[b],1,1
end
local function settle(m)
 m.state='settled';m.t=0
 return 'unlock'
end
local function spin(m)
 m.spins=m.spins+1;m.state='rolling';m.t=0;m.stops={};m.from={};m.turns={}
 for i=1,3 do
  if m.spins==1 or m.selected==i then
   m.from[i]=m.reels[i];m.turns[i]=10+i*2+math.random(0,4)
   m.stops[i]=m.spins==1 and .98+i*.36 or 1.32
  end
 end
 return 'reload'
end
function A.position(m,i)
 if not m.stops or not m.stops[i] then return m.reels[i] end
 local f=math.min(1,m.t/m.stops[i])
 return m.from[i]+m.turns[i]*(1-(1-f)^2)
end
local function calibrate(m)
 m.state='sweep';m.t=0;m.round=m.round+1
 m.center=math.random()*(2*pi);m.width=.64-.075*m.round
 m.dir=m.round==2 and -1 or 1;m.speed=2.55+.58*m.round
 return 'charge'
end
function A.angle(m)
 return m.center+m.dir*(m.t*m.speed-pi)
end
local function stop(m)
 local delta=math.abs((A.angle(m)-m.center+pi)%(2*pi)-pi)
 m.good=delta<=m.width;m.bull=delta<=m.width*.32
 if m.good then m.hits=m.hits+1 end
 if m.bull then m.perfect=m.perfect+1 end
 m.frozen=A.angle(m);m.state='hit';m.t=0
 return m.bull and 'loot3' or m.good and 'signal' or 'plate'
end
local function playPattern(m)
 m.state='show';m.t=0;m.index=1;m.lit=nil;m.flash=0
 return 'ui'
end
function A.input(g,m,key)
 if not m or m.done then return end
 if m.kind==1 then
  if m.state=='choice' then
   if key=='collect' then return settle(m) end
   local n=tonumber(key:match('^reel([123])$'))
   if n then m.selected=n;return 'ui' end
  end
  if key=='primary' and (m.state=='idle' or m.state=='choice') then return spin(m) end
 elseif m.kind==2 and key=='primary' then
  if m.state=='idle' then return calibrate(m) end
  if m.state=='sweep' and m.t>.12 then return stop(m) end
 elseif m.kind==3 then
  if m.state=='idle' and key=='primary' then return playPattern(m) end
  if m.state=='input' then
   if key=='replay' then return playPattern(m) end
   local n=tonumber(key:match('^pad([1234])$'))
   if not n then return end
   m.lit=n;m.flash=.23
   if n~=m.pattern[m.index] then
    m.errors=m.errors+1;m.state='wrong';m.t=0;return 'warning'
   end
   m.index=m.index+1
   if m.index>#m.pattern then
    local item=T.roll(g.id,m.errors==0 and 'guard' or 'puzzle')
    return give(g,m,item,1)
   end
   return 'pad'..n
  end
 end
end
-- An accepted prize is final even if the player skips the delivery animation.
function A.leave(g,m)
 if not m.done and m.state=='settled' then
  local item,n=A.payout(m)
  local cue=give(g,m,item,n)
  if not m.waiting then g.notice='已入包  '..m.label;g.message=2 end
  return cue
 end
end
function A.tick(g,m,dt)
 m.t=m.t+dt
 if m.done then return end
 if m.state=='settled' and m.t>=.92 then
  local item,n=A.payout(m)
  return give(g,m,item,n)
 elseif m.state=='rolling' then
  local cue,active
  for i=1,3 do
   if m.stops[i] then
    if m.t>=m.stops[i] then
     m.reels[i]=(m.from[i]+m.turns[i]-1)%#m.symbols+1
     m.stops[i]=nil;cue='plate'
    else active=true end
   end
  end
  if not active then
   local _,amount,free=A.payout(m)
   if m.spins==2 or amount==3 then return settle(m) end
   m.selected=free;m.state='choice';m.t=0;return 'signal'
  end
  if cue then return cue end
  if math.floor(m.t*9)~=math.floor((m.t-dt)*9) then return 'ui' end
 elseif m.state=='hit' and m.t>.64 then
  if m.round<3 then return calibrate(m) end
  if m.hits==0 then m.state='idle';m.t=0;m.round=0;m.retry=true;return 'warning' end
  local tier=1+m.hits+(m.perfect>=2 and 1 or 0)
  local note=Supplies.grant(g,'arms',m.gun,tier)
  if g.kit.lastPage==1 then m.weapon=m.gun else m.converted=true end
  return finish(m,note,m.weapon and tier or 2)
 elseif m.state=='wrong' and m.t>.82 then return playPattern(m)
 elseif m.state=='show' then
  local elapsed=m.t-.35
  if elapsed>=#m.pattern*.62 then m.state='input';m.lit=nil;m.t=0;return 'unlock' end
  if elapsed>=0 then
   local n=math.floor(elapsed/.62)+1
   local lit=elapsed%.62<.41 and m.pattern[n] or nil
   if lit~=m.lit then m.lit=lit;if lit then return 'pad'..lit end end
  end
 elseif m.state=='input' then
  m.flash=m.flash-dt;if m.flash<=0 then m.lit=nil end
 end
end
return A
