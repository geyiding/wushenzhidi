local Rules=require('game.RunRules')
local Traits=require('game.Imprints')
local Kit=require('game.FieldKit')
local Treasure=require('game.Treasure')
local A=require('game.Atlas')
local C={}
-- Name, magazine, range, firing interval, damage scale, trait, price, tracer.
C.weapons={
 {'脉冲步枪',24,9.5,.175,1,'全距离均衡连射',0,0x12dfff},
 {'散射炮',10,6.8,.36,1.92,'近距同时命中三敌',320,0xffcc60},
 {'轨道枪',8,13,.53,3.35,'远距重击单个目标',480,0xff8171},
 {'弧光链枪',16,9,.29,1.26,'电弧向附近两敌跳跃',560,0xd094ff},
 {'霜针冲锋枪',28,10,.15,.79,'减速，三击冻结小怪',620,0x80ffff},
 {'熔爆重炮',6,10.5,.63,3.18,'爆炸波及周围 3.8 米',740,0xff8a3f},
 {'双刃匕首',0,3.2,.14,1.35,'连刺三次触发重击',180,0x75ffbf,'melee'},
 {'裂阵长枪',0,4.7,.41,3.58,'沿直线贯穿多敌',390,0xffe9a0,'melee'},
 {'破城战斧',0,3.65,.69,6.35,'近身环斩并震退',520,0xffac67,'melee'}
}
C.ammo={'脉冲弹','霰弹','钨芯弹','电弧弹','冰针弹','高爆弹','双刃','枪锋','重刃'}
C.skills={{'速射','射击间隔 -8%'},{'鹰眼','暴击所需弹数 -1'},{'闪避','冲刺冷却 -0.5 秒'},{'疾行','移速 +0.6 米 / 秒'},{'震荡','脉冲伤害 +65'},{'回流','脉冲回盾 +18'}}
C.mods={{'武器组件','基础伤害',4},{'生命强化','生命上限',20},{'护盾电容','护盾上限',15},{'扩展货舱','返航合金',1},{'医疗舱','每秒回盾',3},{'跃迁引擎','撤离时间',-.35}}
local limits={lastFind=10,kills=1e12,serial=1e12,coins=1e12,metal=1e12,gun=#C.weapons}
for i=2,#C.weapons do limits['own'..i]=1 end
for i,m in ipairs(A) do
 limits[m.maskKey]=255;limits[m.timeKey]=1e9
 limits[m.icon]=1e12;limits['box'..i]=1;limits['best'..i]=1e9;limits['paid'..i]=1 end
for i=1,6 do limits['s'..i]=2;limits['u'..i]=i<4 and 5 or 3;if i<=5 then limits['buy'..i]=1 end end
for i=1,#Treasure.items do limits['stock'..i]=1e9 end
for i=1,#A do limits['book'..i]=32767;limits['pinned'..i]=32767 end
local additions={provisioned=1,cargoLv=#Rules.upgrades[1].price,locker=1,jobsDone=1e9}
for i=1,#A do additions['rank'..i]=#Rules.levels;additions['clue'..i]=Rules.clueGoal end
for i=1,#C.weapons do additions['trait'..i]=Traits.max;additions['spare'..i]=Traits.max end
for k,n in pairs(Kit.limits) do limits[k]=n end
for k,n in pairs(additions) do limits[k]=n end
function C.fresh()
 local s={version=2,sound=true,music=true};for key in pairs(limits) do s[key]=0 end;s.gun=1;return s
end
function C.done(s,i) return s[A[i].icon]>0 end
function C.open(s,i) return A[i] and (i==1 or C.done(s,i%2==0 and i-1 or i-2)) end
function C.next(s)
 for i=1,9,2 do if not C.done(s,i) then return i end end
 for i=2,10,2 do if not C.done(s,i) then return i end end
 for i=1,10 do if s['box'..i]==0 then return i end end
 return 9
end
function C.set(s,r)
 local a=r*2-1;local n=s['buy'..r]
 for i=a,a+1 do n=n+(C.done(s,i) and 1 or 0)+s['box'..i] end
 return n
end
function C.summary(s)
 local t={points=0,spent=0,sites=0,sets=0,found=0,jobs=0,stars=0}
 for i=1,10 do if C.done(s,i) then t.sites=t.sites+1;t.jobs=t.jobs+1-s['paid'..i];if i%2==1 then t.stars=t.stars+1 end end end
 for i=1,6 do t.spent=t.spent+s['s'..i] end
 for i=1,5 do local n=C.set(s,i);t.found=t.found+n;if n==5 then t.sets=t.sets+1 end end
 t.points=t.sites-t.spent;return t
end
function C.validate(data)
 if type(data)~='table' or (data.version~=1 and data.version~=2) then return end
 if data.version==1 then
  local s=C.fresh();for _,k in ipairs({'sun','void','kills','serial','sound','music'}) do s[k]=data[k] end;data=s
 end
 if data.music==nil or data.version==1 then data.music=data.sound end
 if type(data.music)~='boolean' then return end
 if data.lastFind==nil then data.lastFind=0 end
 for i=1,#Treasure.items do
  local key='stock'..i
  if data[key]==nil then data[key]=0 end
 end
 for i=1,#A do
  if data['book'..i]==nil then data['book'..i]=0 end
  if data['pinned'..i]==nil then data['pinned'..i]=0 end
 end
 for i=4,#C.weapons do
  local key='own'..i
  if data[key]==nil then data[key]=0 end
 end
 for i,m in ipairs(A) do
  if data[m.timeKey]==nil then data[m.timeKey]=0 end
  if data[m.maskKey]==nil then data[m.maskKey]=data['box'..i]==1 and 1 or 0 end
 end
 local migrated=data.provisioned==nil
 for key in pairs(additions) do if data[key]==nil then data[key]=0 end end
 for key in pairs(Kit.limits) do if data[key]==nil then data[key]=0 end end
 for k,limit in pairs(limits) do
  local v=data[k];if type(v)~='number' or v<0 or v>limit or math.tointeger(v)==nil then return end;data[k]=math.tointeger(v)
 end
 for i,v in ipairs(Treasure.items) do if data['stock'..i]>0 and not Treasure.seen(data,v) then return end end
 if not Kit.valid(data) then return end
 for i=1,#C.weapons do
  local slots=Traits.slots[math.max(1,data['tier'..i])]
  if Traits.count(data['trait'..i])>slots or Traits.count(data['spare'..i])>slots then return end
 end
 if migrated and (data.kills>0 or data.lastFind>0 or C.summary(data).sites>0) then data.provisioned=1 end
 if type(data.sound)~='boolean' or data.gun<1 or (data.gun>1 and data['own'..data.gun]==0) or C.summary(data).points<0 then return end
 for i=2,6,2 do if data['s'..i]>0 and data['s'..(i-1)]==0 then return end end
 return data
end
function C.damage(s,id,k)
 local base=26+(s.sun>0 and 4 or 0)+4*s.u1+2*C.summary(s).sets
 local tier=k and k.guns[id] or s['tier'..id]
 local chip=k and k.chip or s.chip
 return math.floor(base*C.weapons[id][5]*Kit.power(tier or 1)*(chip==1 and 1.15 or 1)+.5)
end
function C.stats(s,id,k)
 id=id or s.gun
 local w=C.weapons[id];local rig=k and k.rig or s.rig
 if k and k.dur[rig]==0 then rig=0 end
 local st=Kit.adjust({weapon=w[1],mag=w[2],range=w[3],delay=w[4]*(1-.08*s.s1),dmg=C.damage(s,id,k),gun=id,
  hp=100+20*s.u2,shield=60+(s.void>0 and 20 or 0)+15*s.u3,regen=7+3*s.u5,wait=2-.35*s.u6,
  dash=2.6-.5*s.s3,reload=1.25,pulseCD=5.5,melee=w[9]=='melee',ammo=C.ammo[id],tint=w[8],
  speed=5.6+.6*s.s4,pulse=138+65*s.s5,heal=18*s.s6,crit=7-s.s2},rig,k and k.chip or s.chip,k and k.guns[id] or s['tier'..id])
 return Traits.apply(st,k and k.traits[id] or s['trait'..id] or 0)
end
-- Keep the old arena speed record intact. It cannot be compared to a large-map run.
function C.best(s,id)
 return s[A[id].timeKey]
end
function C.discovered(mask)
 local n=0
 for i=0,7 do n=n+((mask>>i)&1) end
 return n
end
function C.reward(s,g)
 if g.paid or g.phase~='win' then return end;g.paid=true
 local id,key=g.id,g.map.icon;local first=s[key]==0;local cache=g.cache.got
 local coins=110+g.kills*6+g.earned+(first and 100 or 0);local metal=3+s.u4+g.alloy
 local _,contractWon=Rules.progress(g)
 local contract=contractWon and Rules.contracts[g.contract]
 local bounty=contract and math.floor(contract.pay*g.difficulty.reward) or 0
 local extra=contract and contract.metal or 0
 if contract then s.jobsDone=s.jobsDone+1 end
 g.bounty=bounty
 if not g.cargoOnly then
  s['rank'..id]=math.max(s['rank'..id],g.rank)
  coins=math.floor(coins*g.difficulty.reward)
 end
 s.provisioned=1
 Treasure.deposit(s,g);Kit.deposit(g,s)
 local relic=Treasure.items[id*15];local clueKey='clue'..id
 if not Treasure.seen(s,relic) and g.resolved>0 then
  s[clueKey]=math.min(Rules.clueGoal,s[clueKey]+Rules.clues(g))
  g.clueProgress=s[clueKey]
  if g.clueProgress==Rules.clueGoal then
   Treasure.archive(s,relic,1);g.researched=relic
  end
 end
 if g.lootCount>0 or g.researched then s.lastFind=g.id end
 local mask=g.map.maskKey;s[mask]=s[mask]|g.mask
 if g.cargoOnly then
  if cache then s['box'..id]=1 end
  s.coins=s.coins+g.earned+bounty;s.metal=s.metal+g.alloy+extra;s.kills=s.kills+g.kills
  return {coins=g.earned+bounty,metal=g.alloy+extra,treasure=g.value,first=false}
 end
 local best=g.map.timeKey;local secs=math.max(1,math.ceil(g.elapsed))
 if s[best]==0 or secs<s[best] then s[best]=secs end
 if cache then s['box'..id]=1 end
 coins=coins+bounty;metal=metal+extra
 s.coins=s.coins+coins;s.metal=s.metal+metal;s[key]=s[key]+1;s.kills=s.kills+g.kills
 return {coins=coins,metal=metal,treasure=g.value,first=first,ending=first and id==9}
end
-- A quote and its mutation are computed together, then re-checked on confirmation.
function C.quote(s,action,i)
 local q={price=0,metal=0};local k
 if action=='upgrade' and C.mods[i] then
  k='u'..i;local n=s[k];if n>=(i<=3 and 5 or 3) then return nil,'已满级' end
  q.price=90+n*55;q.metal=2+n;q.name=C.mods[i][1]..'升至 '..(n+1)..' 级'
 elseif action=='learn' and C.skills[i] then
  k='s'..i;if s[k]>=2 then return nil,'已满级' end
  if i%2==0 and s['s'..(i-1)]==0 then return nil,'先学'..C.skills[i-1][1] end
  if C.summary(s).points<1 then return nil,'技能点不足' end
  q.name='学习'..C.skills[i][1];q.cost='消耗 1 技能点'
 elseif action=='reset' then
  if C.summary(s).spent==0 then return nil,'暂无加点' end
  q.name='重置全部技能';q.cost='返还全部已用技能点';q.apply=function() for j=1,6 do s['s'..j]=0 end end
 elseif action=='buy' and C.weapons[i] and i>1 then
  k='own'..i;if s[k]>0 then return nil,'已购入' end
  q.price=C.weapons[i][7];q.name='购入'..C.weapons[i][1];q.apply=function() s[k]=1;s.gun=i end
 elseif action=='equip' and C.weapons[i] then
  if i>1 and s['own'..i]==0 then return nil,'尚未购入' end
  if s.gun==i then return nil,'已装备' end
  q.name='装备'..C.weapons[i][1];q.apply=function() s.gun=i end
 elseif action=='supply' then
  q.name='购入 5 合金';q.price=100;q.apply=function() s.metal=s.metal+5 end
 elseif action=='collect' and A.items[i] then
  k='buy'..i;if s[k]>0 then return nil,'已收藏' end
  if not C.done(s,2*i-1) then return nil,'完成本星主线后开放' end
  q.name='收藏'..A.items[i];q.price=360
 elseif action=='claim' and A[i] then
  k='paid'..i;if s[k]>0 then return nil,'已领取' end
  if not C.done(s,i) then return nil,'尚未撤离' end
  q.name='领取委托奖励';q.apply=function() s[k]=1;s.coins=s.coins+120;s.metal=s.metal+2 end
 else return nil,'不可用' end
 q.apply=q.apply or function() s[k]=s[k]+1 end
 q.cost=q.cost or (q.price..' 信用点'..(q.metal>0 and '  ·  '..q.metal..' 合金' or ''))
 if s.coins<q.price then q.error='还差 '..(q.price-s.coins)..' 信用点' elseif s.metal<q.metal then q.error='还差 '..(q.metal-s.metal)..' 合金' end
 return q
end
function C.trade(s,action,i)
 local q,reason=C.quote(s,action,i);if not q or q.error then return false,reason or q.error end
 s.coins=s.coins-q.price;s.metal=s.metal-q.metal;q.apply();return true,q.name..'成功'
end
return C
