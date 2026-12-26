local Kit=require('game.FieldKit')
local EnemyModels=require('game.EnemyModels')
local M=require('game.Mesh')
local A={}
local steel,ink,silver,white,orange,cyan,eye=0x46556a,0x152033,0x889da9,0xeee9d6,0xfa8125,0x42f5ff,0xe0ffff
function A.device(root,mat,kind)
 local s=M.new(root,kind);local c=kind=='cache' and 0xf17cff or kind=='escort' and cyan or orange
 if Kit.crates[kind] then
  local tint=Kit.crates[kind][2];local w=kind=='arms' and 2.05 or kind=='scrap' and .89 or 1.4
  local h=kind=='scrap' and .39 or kind=='vest' and .94 or .64
  s:box(0,h*.5,0,w,h,1.02,ink);s:box(0,h,0,w+.05,.16,1.09,steel)
  for d=-1,1,2 do
   s:box(d*w*.39,h*.53,0,.12,h+.15,1.13,tint)
   s:box(0,h*.64,d*.52,w*.44,.16,.12,tint)
  end
  if kind=='aid' then
   s:box(0,h+.1,0,.61,.045,.19,white);s:box(0,h+.11,0,.19,.05,.63,white)
  elseif kind=='rounds' then
   for j=-1,1 do s:box(j*.23,h+.12,0,.11,.12,.59,tint) end
  elseif kind=='vest' then
   s:disc(0,h+.09,0,.36,.06,tint,6);s:disc(0,h+.15,0,.23,.04,ink,6)
  else s:box(0,h+.11,0,w*.46,.09,.26,tint) end
 elseif kind=='salvage' then
  s:box(0,.32,0,1.37,.64,1.05,0x273745)
  s:box(0,.64,0,1.44,.2,1.1,0xac6431)
  for d=-1,1,2 do s:box(d*.44,.39,0,.14,.76,1.14,0xe4b561) end
  s:box(0,.72,0,.5,.11,.31,0xffe7a4)
 elseif kind=='hive' then
  s:loft(0,0,0,8,0x773152,{{0,1.45},{.56,1.2},{1.67,.68},{2.27,.28}})
  for i=1,8 do local x,z=math.sin(i*.785),math.cos(i*.785);s:orb(x,.68,z,.32,.49,.31,0xff8546,6) end
  s:orb(0,2,0,.6,.71,.6,0xffce39,7)
 elseif kind=='relay' then
  s:disc(0,0,0,1.2,.5,steel,8);s:disc(0,.51,0,.81,1.82,ink,8);s:disc(0,2.33,0,1,.14,orange,8)
  for i=1,4 do s:disc(0,.52+i*.32,0,.86,.09,0xff4b67,8) end
  s:orb(0,2.8,0,.44,.55,.44,cyan,8)
 else
  local len=kind=='cache' and 1.1 or 2.8
  s:box(0,.56,0,1.56,.87,len,ink);s:box(0,.93,0,1.53,.32,len*.94,silver)
  s:box(0,1.11,0,1.39,.09,len*.57,steel);s:box(0,1.16,0,.76,.09,.38,c)
  for _,x in ipairs({-1,1}) do
   s:box(x*.57,.72,0,.14,.93,len+.05,steel);s:box(x*.57,1.21,0,.12,.05,len,c)
   if kind~='cache' then
    s:box(x*.94,.55,0,.42,.6,2.69,steel);s:box(x*.94,.55,-1.36,.31,.35,.1,c);s:box(0,1,1,1.12,.71,.8,0x256682)
   end
  end
 end
 return s:finish(mat)
end
function A.actor(root,mat,kind,gun,mode,rig)
 local special=EnemyModels.make(root,mat,kind)
 if special then return special end
 if kind=='hive' or kind=='relay' or kind=='convoy' then return {body=A.device(root,mat,kind)} end
 local body=root:CreateChild(kind);local s=M.new(body,'Shell');local legs={};local weapon
 if kind=='hunter' then
  s:orb(0,1.03,0,.399,.44,.30,ink)
  s:box(0,1.13,.068,.62,.53,.55,white);s:box(0,.85,0,.62,.15,.45,steel)
  s:box(0,1.18,-.32,.52,.64,.29,ink);s:box(0,1.23,-.44,.4,.44,.125,silver)
  s:box(0,1.25,-.514,.21,.26,.06,cyan);s:box(0,1.29,-.544,.13,.15,.015,eye)
  s:disc(0,1.35,0,.34,.16,ink)
  s:orb(0,1.71,.057,.407,.407,.42,ink,14);s:orb(0,1.744,.036,.392,.399,.405,white,14)
  s:orb(0,1.72,.245,.369,.309,.315,ink,14);s:orb(0,1.73,.34,.322,.23,.245,0x225372)
  s:orb(-.112,1.865,.482,.117,.045,.054,cyan,7)
  s:loft(0,1.98,.05,4,orange,{{0,.073,.328},{.17,.073,.14}},math.pi/4,true)
  for _,i in ipairs({-1,1}) do
   s:orb(.37*i,1.69,.04,.097,.164,.154,steel);s:orb(.429*i,1.7,.04,.044,.11,.113,orange)
   s:orb(.417*i,1.282,.04,.236,.218,.24,ink);s:orb(.425*i,1.333,.05,.226,.214,.24,white)
   s:orb(.501*i,1.362,.04,.185,.176,.185,orange)
   s:box(i*.415,1.06,.3,.244,.244,.56,ink);s:box(i*.42,1.084,.32,.257,.24,.34,white)
   s:box(i*.26,1.07,.55,.395,.23,.21,ink)
   local l=M.new(body,'Boot');l:box(0,-.26,0,.302,.50,.34,ink);l:box(0,-.18,0,.33,.24,.36,steel)
   l:box(0,-.59,0,.286,.341,.33,white);l:box(0,-.46,.147,.245,.22,.129,orange);l:box(0,-.755,.062,.34,.195,.48,ink)
   local leg=l:finish(mat);leg.position=Vector3(i*.196,.839,.096*i);legs[#legs+1]=leg
  end
  if Kit.armor[rig] then
   local c=Kit.armor[rig][5];local heavy=rig==5 or rig==6
   for d=-1,1,2 do
    s:orb(d*.49,1.39,.02,heavy and .31 or .235,.21,.29,c,7)
    s:box(d*.33,1.04,-.285,.18,.55,.21,steel)
    s:box(d*.33,1.19,-.405,.13,.14,.05,c)
   end
   s:box(0,1.13,.34,.68,.51,.12,steel)
   s:box(0,1.13,.42,.51,.22,.06,c);s:box(0,1.23,-.59,.43,.22,.09,c)
  end
  if gun and gun>=7 then
   local blade=M.new(body,'Melee')
   blade:box(0,0,.31,.12,.12,gun==8 and 2.4 or 1.17,0x523a31)
   if gun==7 then
    for _,d in ipairs({-1,1}) do local u=d*.29-.29
     blade:box(u,0,.53,.4,.11,.1,orange)
     blade:box(u,0,.91,.17,.1,.78,0x75ffbf)
     blade:face(Vector3(u-.09,0,1.25),Vector3(u+.09,0,1.25),Vector3(u,0,1.59),nil,white)
    end
   elseif gun==8 then
    blade:box(0,0,1.53,.36,.15,.24,orange)
    for _,d in ipairs({-1,1}) do
     blade:face(Vector3(0,.13,1.47),Vector3(d*.23,0,1.72),Vector3(0,0,2.64),nil,d==1 and white or 0xffce79)
    end
   else
    blade:box(0,0,1.07,.94,.28,.52,steel)
    for _,d in ipairs({-1,1}) do
     blade:box(d*.48,0,1.07,.19,.23,.75,orange)
     blade:box(d*.62,0,1.07,.12,.14,.88,white)
    end
   end
   weapon=blade:finish(mat);weapon.position=Vector3(.296,1.16,.28)
  elseif gun==4 then
   s:box(.296,1.16,.75,.36,.34,1.25,ink)
   for j=0,3 do s:box(.296,1.16,.65+j*.2,.42,.42,.09,0xaf6eff) end
   for _,d in ipairs({-1,1}) do
    s:box(.296+d*.19,1.19,1.48,.11,.15,.68,silver)
    s:orb(.296+d*.19,1.19,1.84,.093,.096,.11,0xe4aaff,6)
   end
  elseif gun==5 then
   s:box(.296,1.16,1,.27,.25,1.68,ink)
   s:box(.296,1.31,1.27,.1,.08,1.05,cyan)
   for d=-1,1,2 do for j=1,4 do
    s:box(.296+d*.19,1.18,.65+j*.2,.11,.19,.14,j%2==0 and cyan or silver)
   end end
  elseif gun==6 then
   s:box(.296,1.15,.9,.52,.48,1.37,steel)
   for j=0,3 do s:box(.296,1.16,.64+j*.23,.57,.54,.13,j%2==0 and orange or ink) end
   s:box(.296,1.15,1.56,.66,.63,.39,ink)
   s:box(.296,1.15,1.77,.44,.42,.065,0xff631b)
   s:box(.296,1.15,1.82,.27,.26,.06,0xffcb66)
  else
  s:box(.296,1.156,.691,.287,.269,1.37,ink);s:box(.296,1.226,.708,.32,.192,.798,steel)
  s:box(.296,1.34,.843,.189,.064,.557,cyan);s:box(.296,1.35,.49,.12,.15,.33,ink)
  s:box(.296,1.162,1.34,.22,.21,.33,silver);s:box(.296,1.165,1.51,.218,.196,.091,cyan)
  if gun==2 then for d=-1,1,2 do s:box(.296+d*.19,1.17,1.27,.14,.19,.6,orange) end
  elseif gun==3 then s:box(.296,1.17,1.74,.17,.16,.77,steel);s:box(.296,1.17,2.09,.19,.19,.12,0xff5062) end
  end
 else
  local titan=kind=='titan';local big=titan or kind=='gunner';local trim=big and 0xff4927 or cyan
  local armor=big and 0xcd9456 or 0xc6bbb0
  s:orb(0,1.15,0,.551,.54,.45,ink,10);s:orb(0,1.236,-.068,.53,.512,.42,armor)
  s:orb(0,1.21,.301,.412,.397,.286,steel);s:orb(0,1.215,.415,.331,.33,.24,ink)
  s:orb(0,1.24,.507,.225,.247,.205,trim);s:orb(0,1.27,.596,.135,.143,.154,0xfff6d3)
  s:disc(0,.58,0,.314,.19,steel);s:loft(0,.30,0,8,trim,{{0,.03},{.31,.217}})
  s:box(0,1.645,0,.137,.158,.572,ink);s:box(0,1.735,.01,.08,.052,.418,trim)
  for _,i in ipairs({-1,1}) do
   s:box(i*.371,1.59,-.12,.065,big and .64 or .32,.13,steel)
   s:orb(i*.58,1.235,-.011,.234,.243,.254,ink);s:orb(i*.61,1.307,-.011,.228,.236,.262,armor)
   s:box(i*.751,1.02,.053,.184,.41,.181,steel)
   s:box(i*.768,.87,.277,.268,.263,big and .922 or .58,ink);s:box(i*.768,.929,.211,.316,.281,.466,armor)
   s:box(i*.768,.917,big and .745 or .57,.176,.155,.099,trim)
   if big then
    s:box(i*.288,.555,0,.296,.595,.326,ink);s:box(i*.33,.408,.124,.328,.36,.34,armor)
    s:box(i*.33,.163,.02,.378,.19,.501,steel);s:box(i*.33,.317,.28,.13,.068,.079,trim)
   end
  end
  if titan then EnemyModels.crown(s,mode);body.scale=Vector3(2.14,2.14,2.14) elseif not big then body.scale=Vector3(.82,.82,.82) end
 end
 return {body=body,mesh=s:finish(mat),legs=legs,weapon=weapon}
end
function A.key(root,mat,loot)
 local s=M.new(root,'Cipher');local edge=loot and 0x6f398d or 0x99511e;local tint=loot and 0xdf83ff or 0xffc33e
 s:box(0,0,0,.84,.84,.84,edge);s:box(0,0,0,.88,.718,.715,tint);s:box(0,0,0,.71,.89,.71,tint);s:box(0,0,0,.71,.71,.894,tint)
 s:box(0,0,0,.92,.424,.424,0xfffcd3);s:box(0,0,0,.417,.928,.417,0xfffcd3);s:box(0,0,0,.415,.414,.928,0xfffcd3)
 return s:finish(mat)
end
return A
