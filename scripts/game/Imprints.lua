-- A weapon keeps its best chassis plus two selectable, independently
-- rolled sets of traits. Masks are flat integers for Profile.write.
local I={}
I.list={
 {'速射','攻击间隔缩短 14%','rapid'},
 {'猎王','对精英和首领伤害 +40%','hunter'},
 {'处决','敌人生命低于 35% 时伤害 +55%','execute'},
 {'汲取','直接击杀回复 3 生命','leech'},
 {'弹射','每第三击跳向附近一敌','arc'},
 {'寒潮','每第四击附加冰封','ice'},
 {'引燃','每第三击点燃主目标','fire'},
 {'过载','每第五击触发范围爆炸','blast'},
 {'回流','直接击杀回复 6 护盾','onShield'},
 {'突袭','冲刺后一秒武器伤害 +45%','dashBoost'},
 {'破壁','对铁壳卫的装甲造成三倍磨损','pierce'},
 {'震荡','武器击杀缩短脉冲冷却 0.3 秒','onPulse'}
}
I.slots={0,1,1,2,2,3}
I.max=(1<<#I.list)-1
function I.count(mask)
 local n=0
 while mask>0 do n=n+1;mask=mask&(mask-1) end
 return n
end
function I.roll(tier,avoid)
 local n=I.slots[tier];if not n or n<1 then return 0 end
 local choices={};for i=1,#I.list do choices[i]=i end
 local mask=0
 for j=1,n do
  local pos=math.random(#choices)
  mask=mask|(1<<(table.remove(choices,pos)-1))
 end
 if mask==avoid and n<#I.list then
  mask=(mask&(mask-1))|(1<<(choices[1]-1))
 end
 return mask
end
function I.describe(mask)
 local names={}
 for i,v in ipairs(I.list) do if mask&(1<<(i-1))~=0 then names[#names+1]=v[1] end end
 return #names>0 and table.concat(names,' · ') or '无词条'
end
function I.apply(st,mask)
 st.mask=mask
 for i,v in ipairs(I.list) do if mask&(1<<(i-1))~=0 then st[v[3]]=true end end
 if st.rapid then st.delay=st.delay*.86 end
 return st
end
function I.offer(k,id,grade)
 local old=k.traits[id] or 0
 local rolled=I.roll(grade,old)
 if rolled==0 then return false end
 if old==0 or I.count(rolled)>I.count(old) then
  k.traits[id]=rolled
  if old~=0 then k.spares[id]=old end
 elseif rolled~=k.spares[id] then k.spares[id]=rolled
 else return false end
 k.found[id]=true
 return true
end
function I.price(s,id) return 95+65*math.max(1,s['tier'..id]) end
function I.reforge(s,id)
 if not id or not s['tier'..id] or s['tier'..id]<2 then return false end
 local p=I.price(s,id)
 if s.coins<p or s.metal<2 then return false end
 local mask=I.roll(s['tier'..id],s['trait'..id])
 if mask==s['spare'..id] then
  for i=0,#I.list-1 do
   if mask&(1<<i)==0 then
    local nextMask=(mask&(mask-1))|(1<<i)
    if nextMask~=s['trait'..id] then mask=nextMask;break end
   end
  end
 end
 s['spare'..id]=mask;s.coins=s.coins-p;s.metal=s.metal-2
 return true
end
return I
