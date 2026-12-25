local M=require('game.Mesh')
local A={}
local steel,ink,silver,white,orange,cyan,eye=0x46556a,0x152033,0x889da9,0xeee9d6,0xfa8125,0x42f5ff,0xe0ffff
function A.actor(root,mat,kind)
 local body=root:CreateChild(kind);local s=M.new(body,'Shell');local legs={}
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
  s:box(.296,1.156,.691,.287,.269,1.37,ink);s:box(.296,1.226,.708,.32,.192,.798,steel)
  s:box(.296,1.34,.843,.189,.064,.557,cyan);s:box(.296,1.35,.49,.12,.15,.33,ink)
  s:box(.296,1.162,1.34,.22,.21,.33,silver);s:box(.296,1.165,1.51,.218,.196,.091,cyan)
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
  if titan then body.scale=Vector3(2.14,2.14,2.14) elseif not big then body.scale=Vector3(.82,.82,.82) end
 end
 return {body=body,mesh=s:finish(mat),legs=legs}
end
function A.key(root,mat,loot)
 local s=M.new(root,'Cipher');local edge=loot and 0x6f398d or 0x99511e;local tint=loot and 0xdf83ff or 0xffc33e
 s:box(0,0,0,.84,.84,.84,edge);s:box(0,0,0,.88,.718,.715,tint);s:box(0,0,0,.71,.89,.71,tint);s:box(0,0,0,.71,.71,.894,tint)
 s:box(0,0,0,.92,.424,.424,0xfffcd3);s:box(0,0,0,.417,.928,.417,0xfffcd3);s:box(0,0,0,.415,.414,.928,0xfffcd3)
 return s:finish(mat)
end
return A
