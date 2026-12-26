-- Permanent blueprints and selected loadout live in the profile. A run owns
-- separate durability, ammunition, consumables and unbanked discoveries.
local K={}
local min,max,floor=math.min,math.max,math.floor
K.grade={'普通','优良','稀有','史诗','传说','绝世'}
K.color={0xd3e4eb,0x66e8a4,0x59bcff,0xc595ff,0xffc34c,0xff7168}
-- durability, absorption after shields, movement delta, colour, passive
K.armor={
 {'斥候轻甲',45,30,.6,0x63e6ca,'移动速度 +0.6 米/秒'},
 {'巡卫战甲',80,45,0,0x62baff,'标准防护，无移速损失'},
 {'猎隼机甲',70,40,.35,0xf6b960,'冲刺冷却缩短 0.6 秒'},
 {'回流护甲',90,50,0,0x79edff,'护盾每秒额外恢复 5 点'},
 {'壁垒重甲',160,75,-.65,0xff8862,'移动速度降低 0.65 米/秒'},
 {'星核战甲',130,65,0,0xd79aff,'施放脉冲修复 12 点耐久'}
}
K.stock={
 {'穿甲弹',18,'破甲效率 ×3，贯穿正面装甲',0xffc561},
 {'燃烧弹',20,'点燃 2 秒，每半秒灼烧一次',0xff7546},
 {'爆裂弹',12,'命中后溅射 3 米内的其他敌人',0xff9970},
 {'冰封弹',20,'命中减速，连续两击冻结小怪',0x7ceaff},
 {'急救包',1,'恢复 45 点生命',0x7ef5ad},
 {'护盾电池',1,'恢复 55 点护盾',0x6beaff},
 {'装甲维修包',1,'修复当前护甲 60 点耐久',0xffce6d}
}
K.mods={{'增压核心','武器伤害 +15%'},{'快拆弹匣','弹匣 +35%，换弹时间 −25%'},{'加速模组','攻击间隔 −12%'}}
K.crates={arms={'武器箱',0xf6a249},vest={'护甲箱',0x58caff},rounds={'弹药箱',0xf7d566},
 aid={'医疗箱',0x65e992},mod={'配件箱',0xcb98ff},elite={'军械箱',0xff7562},scrap={'战场遗物',0xffc669}}
K.limits={rig=6,chip=3}
for i=1,9 do K.limits['tier'..i]=6 end
for i=1,6 do K.limits['vest'..i]=1 end
for i=1,3 do K.limits['mod'..i]=1 end
for i=1,#K.stock do K.limits['supply'..i]=1e9;K.limits['pack'..i]=1 end
function K.valid(s)
 if s.rig>0 and s['vest'..s.rig]~=1 or s.chip>0 and s['mod'..s.chip]~=1 then return false end
 for i=2,9 do if s['tier'..i]>0 and s['own'..i]~=1 then return false end end
 return true
end
function K.power(tier) return 1+(max(1,tier)-1)*.1 end
function K.adjust(st,rig,chip,tier)
 st.tier=max(1,tier);st.rig=rig;st.chip=chip
 local armor=K.armor[rig]
 if armor then st.speed=st.speed+armor[4] end
 if rig==3 then st.dash=st.dash-.6 elseif rig==4 then st.regen=st.regen+5 end
 if chip==2 and not st.melee then st.mag=math.ceil(st.mag*1.35);st.reload=st.reload*.75 end
 if chip==3 then st.delay=st.delay*.88 end
 return st
end
function K.begin(g,s)
 local k={dur={},stock={},guns={},mods={},rig=s.rig,chip=s.chip,ammo=0,changes=0,loot=0,mag={},profile=s}
 g.kit=k;g.crates={}
 k.traits={};k.spares={};k.found={}
 if k.rig>0 then k.dur[k.rig]=K.armor[k.rig][2] end
 for i=1,9 do
  if i==1 or i==s.gun then k.guns[i]=max(1,s['tier'..i]) end
  k.traits[i]=s['trait'..i];k.spares[i]=s['spare'..i]
 end
 if k.chip>0 then k.mods[k.chip]=true end
 for i=1,#K.stock do k.stock[i]=0 end
end
-- Pay once at launch, including a retry. Abandoning or closing the game
-- cannot restore used cargo. A failed write leaves both sides untouched.
function K.pack(g,s,write)
 local any=false
 for i,o in ipairs(K.stock) do
  if s['pack'..i]==1 and s['supply'..i]>0 then
   local n=min(s['supply'..i],o[2])
   s['supply'..i]=s['supply'..i]-n;g.kit.stock[i]=n;any=true
  end
 end
 if not any or write(s) then return true end
 for i,n in ipairs(g.kit.stock) do s['supply'..i]=s['supply'..i]+n;g.kit.stock[i]=0 end
 return false
end
function K.deposit(g,s)
 local k=g.kit
 if not k then return end
 for i,n in pairs(k.guns) do
  if i>1 then s['own'..i]=1 end
  s['tier'..i]=max(s['tier'..i],n)
  s['trait'..i]=k.traits[i];s['spare'..i]=k.spares[i]
 end
 for i in pairs(k.dur) do s['vest'..i]=1 end
 for i,v in ipairs(k.mods) do if v then s['mod'..i]=1 end end
 for i,n in ipairs(k.stock) do s['supply'..i]=min(1e9,s['supply'..i]+n) end
 s.rig=k.rig;s.chip=k.chip;s.gun=g.stats.gun
end
function K.cargo(g)
 if not g.kit then return false end
 if g.kit.loot==0 then return false end
 if g.kit.changes>0 then return true end
 for _,v in ipairs(g.kit.stock) do if v>0 then return true end end
 return false
end
function K.refresh(g,gun)
 local k=g.kit;local old=g.stats
 local st=require('game.Career').stats(k.profile,gun or old.gun,k)
 if st.gun~=old.gun then
  k.mag[old.gun]={g.ammo,g.reload}
  local m=k.mag[st.gun]
  g.ammo=m and min(m[1],st.mag) or st.mag;g.reload=m and m[2] or 0
  g.fire=max(g.fire,.32);g.swing=nil
  if st.melee then k.ammo=0 end
 else g.ammo=min(st.mag,g.ammo) end
 g.stats=st;g.base=st.dmg
end
function K.action(g,act,i)
 local k=g.kit
 if act=='gun' and k.guns[i] then K.refresh(g,i)
 elseif act=='vest' and k.dur[i] then k.rig=k.rig==i and 0 or i;K.refresh(g)
 elseif act=='mod' and k.mods[i] then k.chip=k.chip==i and 0 or i;K.refresh(g)
 elseif act=='use' and K.stock[i] and k.stock[i]>0 then
  if i<=4 then
   if g.stats.melee then return false,'先换成热武器' end
   k.ammo=k.ammo==i and 0 or i
  else
   local p=g.p
   if i==5 and p.hp<g.stats.hp then g.usedMed=true;p.hp=min(g.stats.hp,p.hp+45)
   elseif i==6 and p.shield<p.maxShield then p.shield=min(p.maxShield,p.shield+55)
   elseif i==7 and k.rig>0 and k.dur[k.rig]<K.armor[k.rig][2] then
    k.dur[k.rig]=min(K.armor[k.rig][2],k.dur[k.rig]+60);K.refresh(g)
   else return false,i==7 and (k.rig==0 and '请先穿戴护甲' or '耐久已满') or i==5 and '生命已满' or '护盾已满' end
   k.stock[i]=k.stock[i]-1
  end
 else return false,'尚未获取' end
 return true
end
function K.absorb(g,d)
 local k=g.kit
 if d<=0 or k.rig==0 or k.dur[k.rig]==0 then return d end
 local i=k.rig;local n=min(k.dur[i],math.ceil(d*K.armor[i][3]/100))
 k.dur[i]=k.dur[i]-n
 if k.dur[i]==0 then
  g.notice='护甲破损，打开背包修复';g.message=2.2;K.refresh(g)
 end
 return d-n
end
function K.fire(g)
 local k=g.kit;local i=k.ammo
 if i==0 or g.stats.melee then return 0 end
 if k.stock[i]<=0 then k.ammo=0;return 0 end
 k.stock[i]=k.stock[i]-1
 if k.stock[i]==0 then k.ammo=0;g.notice='特种弹耗尽，已切回常规弹';g.message=1.7 end
 return i
end
return K
