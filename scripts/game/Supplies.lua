local Traits=require('game.Imprints')
local K=require('game.FieldKit')
local C=require('game.Career')
local S={}
local function dist(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end
local function add(g,x,z,kind,source)
 local b={x=x,z=z,kind=kind,source=source}
 g.crates[#g.crates+1]=b
 return b
end
local function safe(g,b)
 if g.terrain.depth(b.x,b.z)<1.65 then return false end
 for _,list in ipairs({g.stashes,g.stations,g.chests,g.keys,g.crates}) do
  for _,v in ipairs(list) do if dist(v,b)<5^2 then return false end end
 end
 for _,v in ipairs(g.map.hazards) do if (b.x-v[1])^2+(b.z-v[2])^2<(v[3]+2)^2 then return false end end
 return true
end
local function nearby(g,at,r,a,kind)
 for j=0,15 do
  local u=a+2.4*j;local b={x=at.x+math.sin(u)*r,z=at.z+math.cos(u)*r}
  if safe(g,b) and g.terrain.clear(at,b,.68) then return add(g,b.x,b.z,kind) end
 end
end
function S.place(g)
 local first=g.kit.profile.provisioned==0
 if first then
  local vest=nearby(g,g.p,6.5,-1,'vest')
  local arms=nearby(g,g.p,8.5,1,'arms')
  if vest then vest.intro=true end
  if arms then arms.intro=true end
 end
 local order={'rounds','aid','mod','arms','rounds','vest','aid','mod'}
 local offset=math.random(#order)
 local phase=math.random()*6.28
 for i,v in ipairs(g.packs) do
  if not v.box then
   local kind=order[1+(i+offset)%#order]
   local box=nearby(g,v,6+(i%4),i*1.7+phase,kind)
   if not box then nearby(g,v,6+(i%4),i*1.7,kind) end
   if not first and i<=2 then nearby(g,v,10,phase+i*3,i==1 and 'vest' or 'arms') end
  end
 end
end
-- Only substantial enemies leave salvage. No extra rewards from spawned
-- swarms or a nest's endless defenders.
function S.drop(g,v)
 local hard=v.kind=='shell' or v.kind=='brute' or v.kind=='ward'
 local gun=v.kind=='sniper' or v.kind=='gunner' or v.kind=='mortar'
 if not hard and not gun and v.kind~='medic' then return end
 if v.summoned or (not hard and math.random(3)~=1) then return end
 add(g,v.x,v.z,'scrap',v.kind)
end
local function roll(elite)
 local r=math.random(1000)
 if elite then return r<=20 and 6 or r<=120 and 5 or r<=450 and 4 or 3 end
 return r<=2 and 6 or r<=15 and 5 or r<=90 and 4 or r<=260 and 3 or r<=620 and 2 or 1
end
local function stock(k,i)
 local o=K.stock[i]
 k.stock[i]=k.stock[i]+o[2]
 return o[1]..' ×'..o[2]
end
function S.grant(g,kind,i,tier)
 local k=g.kit;local note;local unlock=true
 local upgrade=kind=='arms' and (k.guns[i] or 0)<tier
 local newRoll=kind=='arms' and tier>=2 and Traits.offer(k,i,tier)
 if upgrade or newRoll then
  k.guns[i]=math.max(tier,k.guns[i] or 0,k.profile['tier'..i])
  note=(upgrade and K.grade[tier] or '新词条')..' · '..C.weapons[i][1]
  if g.stats.gun==i then K.refresh(g) end
 elseif kind=='vest' and not k.dur[i] then
  k.dur[i]=K.armor[i][2];note=K.armor[i][1]
  if k.rig==0 then K.action(g,'vest',i);note=note..' · 已穿戴' end
 elseif kind=='mod' and not k.mods[i] then
  k.mods[i]=true;note=K.mods[i][1]
 elseif kind=='rounds' or kind=='aid' then unlock=false;note=stock(k,i)
 else
  unlock=false;i=kind=='vest' and 7 or math.random(1,4)
  kind=i>4 and 'aid' or 'rounds';note='重复装备换得'..stock(k,i)
 end
 if unlock then k.changes=k.changes+1 end
 k.lastPage=(kind=='arms' and 1 or kind=='vest' and 2 or kind=='rounds' and 3 or kind=='aid' and 4 or 5)
 k.lastPick=kind=='aid' and i-4 or i
 k.loot=k.loot+1;k.last=note;k.lastUntil=g.elapsed+3
 return note
end
function S.open(g,b)
 if b.got then return end
 b.got=true
 local kind=b.kind;local elite=kind=='elite'
 if elite then kind='arms'
 elseif kind=='scrap' then
  if b.source=='shell' then kind='vest'
  elseif b.source=='brute' then kind='arms';elite=true
  elseif b.source=='ward' then kind='mod'
  elseif b.source=='medic' then kind='aid'
  else kind=math.random(2)==1 and 'rounds' or 'arms' end
 end
 local n=kind=='arms' and math.random(1,9) or kind=='vest' and math.random(1,6) or
  kind=='mod' and math.random(1,3) or kind=='rounds' and math.random(1,4) or math.random(5,7)
 -- A new pilot should actually find another weapon at the first cache.
 if b.intro then n=kind=='arms' and math.random(2,3) or math.random(1,2) end
 local tier=kind=='arms' and roll(elite) or 1
 if b.intro then tier=math.min(tier,2)
 elseif kind=='arms' then tier=math.min(6,tier+g.difficulty.bonus) end
 return S.grant(g,kind,n,tier)
end
function S.search(g,dt,sound,emit)
 local best,d=nil,1.9^2;g.supplying=nil
 for _,v in ipairs(g.crates) do
  if not v.got then
   local r=dist(g.p,v)
   if r<12^2 and (not v.seen or r<d) and g.terrain.clear(g.p,v) then
    v.seen=true
    if r<d then best=v;d=r end
   end
  end
 end
 if g.searching or g.puzzle or g.boarding then best=nil end
 if g.lastCrate~=best then g.supplyTime=0;g.lastCrate=best end
 if not best then return end
 if g.supplyTime==0 then sound(g,'search') end
 g.supplying=best;g.supplyTime=g.supplyTime+dt
 if g.supplyTime>=.65 then
  S.open(g,best);g.supplying=nil
  if not best.intro then require('game.Director').raise(g,1) end
  emit(g,'ring',best.x,best.z,.42,{size=1.9});sound(g,best.kind=='scrap' and 'pack' or 'chest')
  if g.kit.lastPage==1 then sound(g,'loot'..g.kit.guns[g.kit.lastPick],nil,.15)
  elseif g.kit.lastPage==2 then sound(g,'equip',nil,.15)
  elseif best.kind~='scrap' then sound(g,'pack',nil,.16) end
 end
end
return S
