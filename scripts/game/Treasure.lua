local Rules=require('game.RunRules')
local Kit=require('game.FieldKit')
-- Permanent ids: 15 local finds per landing site, in ascending appraisal order.
-- Physical stock and lifetime discovery are separate. Nothing here modifies combat.
local T={items={},size=15}
T.grade={'普通','精良','稀有','史诗','传说','绝世'}
T.colors={0xc2cbd4,0x65e698,0x58beff,0xcb87ff,0xffc048,0xff5268}
local names={
 {'黄铜铆钉','空油罐','破碎陶片','沙蚀残卷','古铜币','朱砂瓶','石匠凿','祭司印章','虫珀','月牙石雕','双面日晷','青釉圣瓶','黄金王冠','隼神金像','烈阳之泪'},
 {'生锈车钉','漏油壶','旧继电器','作废车票','纪念车币','显影液','铜制扳手','调度电键','火漆标本','袖珍火车','列车长怀表','水晶醒酒壶','宝石肩章','纯金车头','赤沙帝钻'},
 {'冰锥头','冻裂水杯','破损温控板','残缺冰图','极地银币','防冻液','冰芯钻','求救信标','冰封海星','白鲸牙雕','极地罗盘','霜花银壶','冰晶冕','白金鲸像','极光之瞳'},
 {'松脱螺栓','旧保温壶','报废电路板','驿站日记','雪松徽章','稀有冷媒','勘探锤','长波电台','蓝冰花','企鹅木雕','远征勋章','珐琅雪瓶','北境发冠','纯银雪橇','永夜星辉'},
 {'断裂针头','生锈茶罐','碎玻璃片','采样笔记','菌纹钱币','青苔精油','采集镊','生态探头','荧光蝶珀','小鹿根雕','森林之钟','月光花瓶','翡翠藤冠','古树金像','翠梦之心'},
 {'废蜂针','空蜂蜜罐','碎巢板','饲养日志','工蜂铜章','蜂蜡精华','取蜜刀','声波诱器','冰糖蜂珀','蜜蜂木偶','蜂后胸针','紫晶蜜壶','琥珀王冠','黄金蜂后','万年蜜魄'},
 {'弯曲钢钉','冷却油桶','炉渣样片','冶炼蓝图','铸造纪念币','石墨试剂','绝缘钳','精密压力计','火山玻璃','铁砧模型','炉心怀表','赤釉古瓶','熔金腰冠','铸造师金像','炎帝之眼'},
 {'断齿钻头','矿灯油壶','废弃硅片','矿脉草图','老矿工胸章','地热试剂','玄铁矿镐','井下寻矿仪','晶簇原矿','铜铸矿车','探井金表','黑曜石壶','地王宝冠','赤金麒麟','地核红莲'},
 {'舱盖螺丝','氧气空罐','损毁芯片','航向底稿','联邦银元','液态星尘','航标校准器','星图终端','陨石切片','星舰模型','黄道星盘','浮光宝瓶','星环王冠','黄金领航员','创世星核'},
 {'断裂天线','空气滤罐','旧调频板','手写歌单','广播纪念章','磁带清洗液','调音叉','真空收音机','宇宙尘珀','电塔摆件','首播金章','失重瓷瓶','星海头冠','金色留声机','银河之星'}
}
local base={4,6,8,10,14,18,23,32,42,54,88,130,315,520,4200}
local ranges={{1,4},{5,7},{8,10},{11,12},{13,14},{15,15}}
for site,row in ipairs(names) do
 assert(#row==T.size)
 for slot,name in ipairs(row) do
  local grade=1
  while slot>ranges[grade][2] do grade=grade+1 end
  local id=#T.items+1
  local price=math.floor(base[slot]*(1+.085*(site-1))+.5)
  T.items[id]={id=id,name=name,site=site,slot=slot,grade=grade,price=price,color=T.colors[grade],slots=grade>=5 and 3 or grade>=3 and 2 or 1}
 end
end
-- Cumulative weights per 10,000 rolls. Every site can produce all six tiers.
local odds={
 salvage={5300,8100,9510,9940,9995,10000},
 cache={1900,4900,7900,9600,9980,10000},
 puzzle={0,900,4650,8500,9900,10000},
 guard={0,600,3550,7900,9850,10000}
}
function T.roll(site,source,random)
 local rnd=random or math.random
 local n=rnd(10000)
 for grade,limit in ipairs(odds[source]) do if n<=limit then
  local r=ranges[grade]
  return T.items[(site-1)*15+r[1]+rnd(r[2]-r[1]+1)-1]
 end end
end
function T.begin(g)
 g.capacity=Rules.capacity(g.kit.profile);g.used=0;g.pending={}
 g.bag={};g.value=0;g.lootCount=0;g.stashes={}
 for i,p in ipairs(g.map.rooms) do
  if i~=1 and p~=g.map.exit and p~=g.map.center then
   -- Off the direct centreline. No search point overlaps a mission fixture.
   for k=1,14 do
    local a=i*2.4+k*.81;local r=p[3]*(.43+.1*(k%3))
    local x,z=p[1]+r*math.cos(a),p[2]+r*math.sin(a)
    local safe=g.terrain.depth(x,z)>2.1 and (g.id~=2 or math.abs(z)>3)
    for _,v in ipairs(g.stations) do if (x-v.x)^2+(z-v.z)^2<30 then safe=false end end
    for _,v in ipairs(g.map.hazards) do if (x-v[1])^2+(z-v[2])^2<(v[3]+1.6)^2 then safe=false end end
    if safe then g.stashes[#g.stashes+1]={x=x,z=z};break end
   end
  end
 end
end
-- Never silently delete valuable loot. The overflow dialog proposes the
-- cheapest set of individual pieces that frees enough room, excluding insurance.
function T.remove(g,id,count)
 local left=(g.bag[id] or 0)-count
 if left<0 or left==0 and g.secured==id then return false end
 g.bag[id]=left>0 and left or nil
 if left==0 and g.find and g.find.id==id then g.find=nil end
 g.used=g.used-count*T.items[id].slots;g.value=g.value-count*T.items[id].price
 g.lootCount=g.lootCount-count
 return true
end
function T.plan(g)
 local q=g.pending[1];if not q then return end
 local need=g.used+q.item.slots*q.n-g.capacity
 local dp={[0]={cost=0,items={}}}
 for id=(g.id-1)*15+1,g.id*15 do
  local p=T.items[id]
  for _=1,(g.bag[id] or 0)-(g.secured==id and 1 or 0) do
   for j=need-1,0,-1 do
    local old=dp[j];local dest=math.min(need,j+p.slots)
    if old and (not dp[dest] or old.cost+p.price<dp[dest].cost) then
     local next={cost=old.cost+p.price,items={table.unpack(old.items)}}
     next.items[#next.items+1]=id;dp[dest]=next
    end
   end
  end
 end
 q.swap=dp[math.max(need,0)]
 return q
end
function T.resolve(g,accept)
 local q=T.plan(g);if not q or (accept and not q.swap) then return false end
 table.remove(g.pending,1)
 if accept then
  for _,id in ipairs(q.swap.items) do assert(T.remove(g,id,1)) end
  T.award(g,q.item,q.n,false)
 end
 return true
end
function T.archive(s,item,n)
 local key='stock'..item.id;local book='book'..item.site
 s[key]=s[key]+n;s[book]=s[book]|(1<<(item.slot-1))
end
function T.insure(s,g)
 if g.paid or g.insured or not g.secured or not g.bag[g.secured] or s.locker~=1 then return false end
 local id=g.secured;local p=T.items[id];g.insured=p
 T.archive(s,p,1)
 return true
end
function T.award(g,item,n,displayed)
 if g.capacity and g.used+n*item.slots>g.capacity then
  g.pending[#g.pending+1]={item=item,n=n}
  return item,false
 end
 if g.capacity then g.used=g.used+n*item.slots end
 g.bag[item.id]=(g.bag[item.id] or 0)+n
 g.value=g.value+item.price*n;g.lootCount=g.lootCount+n
 if not displayed then
  g.find=item;g.findUntil=g.elapsed+2.65
  if item.grade>=5 then g.rare=item
  else g.events[#g.events+1]={sound='loot'..item.grade,delay=.14} end
 end
 return item,true
end
function T.take(g,source)
 return T.award(g,T.roll(g.id,source),1)
end
function T.search(g,dt,sound,emit)
 g.searching=nil
 for _,v in ipairs(g.stashes) do if not v.got then
  local d=(g.p.x-v.x)^2+(g.p.z-v.z)^2
  if d<121 and not v.seen and g.terrain.clear(g.p,v) then v.seen=true end
  if d<3.61 and v.seen and not g.puzzle and g.terrain.clear(g.p,v) then
   if (v.progress or 0)==0 then sound(g,'search') end
   v.progress=(v.progress or 0)+dt
   g.searching=v
   if v.progress>=.85 then
    v.got=true;g.searching=nil
    require('game.Director').raise(g,1)
    T.take(g,'salvage');sound(g,'pack');emit(g,'ring',v.x,v.z,.42,{size=2.1})
   end
  else v.progress=0 end
 end end
end
function T.dock(g)
 if (g.lootCount==0 and not Kit.cargo(g)) or g.phase=='evac' or g.timer then return end
 local best,dd=nil,math.huge
 for _,v in ipairs(g.stations) do if v.active then
  local d=(v.x-g.p.x)^2+(v.z-g.p.z)^2
  if d<dd then best,dd=v,d end
 end end
 return best,dd<=4^2
end
function T.depart(g)
 local v,ready=T.dock(g)
 if not v then return end
 if ready then g.departure=v;g.boarding=0;g.pin=nil
 else g.pin=v;g.path=nil;g.notice='到达石台后，打开背包带货撤离';g.message=3 end
end
function T.deposit(s,g)
 for id,n in pairs(g.bag) do
  T.archive(s,T.items[id],n)
 end
end
function T.seen(s,item) return s['book'..item.site]&(1<<(item.slot-1))~=0 end
function T.pinned(s,item)
 return s['pinned'..item.site]&(1<<(item.slot-1))~=0
end
function T.toggle(s,item)
 if not T.seen(s,item) then return false end
 local key='pinned'..item.site
 s[key]=s[key]~(1<<(item.slot-1))
 return true
end
function T.total(s)
 local types,count,value=0,0,0
 for i,v in ipairs(T.items) do
  local n=s['stock'..i]
  if T.seen(s,v) then types=types+1 end
  count=count+n;value=value+n*v.price
 end
 return types,count,value
end
function T.sale(s,id)
 local qty,value=0,0
 if id~=0 and not T.items[id] then return end
 for i,v in ipairs(T.items) do
  local n=s['stock'..i]
  local take=id==0 and math.max(0,n-1) or id==i and math.min(1,n) or 0
  qty=qty+take;value=value+take*v.price
 end
 if qty==0 then return end
 return {id=id,qty=qty,value=value}
end
function T.sell(s,quote)
 local now=T.sale(s,quote.id)
 if not now or now.qty~=quote.qty or now.value~=quote.value or s.coins+now.value>1e12 then return false end
 if now.id==0 then
  for i=1,#T.items do s['stock'..i]=math.min(1,s['stock'..i]) end
 else local k='stock'..now.id;s[k]=s[k]-1 end
 s.coins=s.coins+now.value;return true
end
return T
