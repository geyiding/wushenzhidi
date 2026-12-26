-- Recognisable equipment stays visible from the high camera angle.
local M=require('game.Mesh')
local P={}
local ink,steel,light,white=0x152131,0x435467,0x91adba,0xeaf2e4
local function chassis(s,color)
 s:loft(0,.32,0,8,ink,{{0,.55,.67},{.55,.89,1},{.89,.74,.89,0,0,color}})
 for _,d in ipairs({-1,1}) do
  s:box(d*.83,.41,0,.49,.64,1.88,ink)
  for j=-2,2 do s:box(d*.83,.62,j*.37,.52,.33,.21,steel) end
 end
end
local function ram(s)
 chassis(s,0xb62d20)
 s:box(0,1.24,-.16,1.48,.6,1.61,0xe85427)
 s:box(0,1.57,-.17,.6,.12,1.1,ink)
 for j=-1,1 do s:box(0,1.65,j*.27-.16,.41,.09,.1,0xffbd4b) end
 for _,d in ipairs({-1,1}) do
  s:box(.66*d,1.02,.89,1.02,1.47,.51,0x7f302a)
  s:box(.66*d,1.05,1.03,.97,1.25,.37,0xfa8030)
  s:box(.66*d,1.8,.89,1.09,.22,.55,0xffba4e)
  s:loft(.76*d,1.67,.97,5,white,{{0,.18},{.24,.17,.16,0,.14},{.53,.01,.01,.05*d,.58}})
 end
 s:box(0,1.08,.92,.25,.66,.36,ink)
 s:box(0,1.24,1.135,.17,.16,.12,0xffe56a)
end
local function mortar(s)
 local c=0xbc5be0
 s:loft(0,.35,0,8,ink,{{0,.47},{.46,.83},{.81,.73,.75,0,0,c}})
 for i=1,6 do
  local a=i*math.pi/3;local x,z=math.sin(a),math.cos(a)
  s:loft(0,0,0,5,steel,{{0,.095,.095,x*1.34,z*1.34},{.84,.19,.19,x,z},{1.05,.16,.16,x*.78,z*.78,c}})
 end
 for _,d in ipairs({-1,1}) do
  s:disc(.36*d,1,0,.35,.84,steel,8)
  s:disc(.36*d,1.71,0,.37,.23,c,8)
  s:disc(.36*d,1.95,0,.26,.06,ink,8)
  s:disc(.36*d,2.02,0,.16,.05,0xffad50,8)
 end
 s:box(0,.91,.74,.55,.18,.12,0xff95ee)
end
local function sniper(s)
 s:loft(0,.18,0,6,ink,{{0,.24},{.98,.46,.68},{1.39,.49,.75,0,0,0x4058a9},{1.6,.27,.44,0,0,0x91a9eb}})
 for d=-1,1,2 do
  s:loft(d*.57,.78,0,5,0x385299,{{0,.12,.35},{.58,.22,.65},{1.25,.025,.06,d*.39,-.36,light}})
  s:box(d*.42,1.23,1,.14,.22,2.1,steel)
  s:box(d*.42,1.362,1,.077,.038,2,0xff486b)
 end
 s:box(0,1.34,.66,.47,.42,.25,ink)
 s:orb(0,1.37,.826,.2,.2,.12,0xff356b,7)
 s:box(0,1.78,0,.22,.22,.84,ink)
 s:box(0,1.78,.43,.16,.17,.07,0xff5f72)
end
local function medic(s)
 local green=0x39efa3
 s:orb(0,1.22,0,.64,.52,.67,white,8)
 s:disc(0,1.67,0,.56,.13,0x11504e,8)
 s:box(0,1.83,0,.68,.065,.21,green)
 s:box(0,1.84,0,.21,.075,.68,green)
 s:box(0,1.24,.61,.72,.28,.14,ink)
 s:box(0,1.24,.69,.59,.11,.06,green)
 for _,d in ipairs({-1,1}) do
  s:box(.77*d,1.24,0,.69,.2,.28,steel)
  s:disc(.91*d,.97,0,.29,.56,0x178477,8)
  s:disc(.91*d,1.51,0,.32,.09,white,8)
  s:disc(.91*d,1.61,0,.21,.08,green,8)
  s:loft(.91*d,.5,0,6,green,{{0,.025},{.48,.19}})
 end
end
local function courier(s)
 s:box(0,.97,0,1.28,.94,1.01,0xe39820)
 s:box(0,1.48,0,1.4,.23,1.14,0xffdb67)
 for d=-1,1,2 do
  s:box(.42*d,1.04,0,.15,1.21,1.18,0x663b20)
  s:orb(.64*d,.56,0,.31,.39,.4,steel,7)
 end
 s:box(0,1.74,0,.5,.18,.29,0xfdf9a0)
 s:box(0,.99,.56,.43,.25,.11,ink)
 s:box(0,.99,.63,.28,.12,.05,white)
end
-- A brood can arrive together. Keep each bug to a small rigid shell and
-- two low-poly blades so a full pack doesn't build 18 articulated actors.
local function mite(s)
 s:loft(0,.03,0,6,ink,{{0,.29,.45},{.23,.39,.47},{.45,.26,.29,0,-.08,0xc34429},{.53,.12,.2,0,-.11,0xff9340}})
 for d=-1,1,2 do
  s:loft(.21*d,0,.31,4,white,{{0,.09,.24},{.18,.11,.18,.07*d,0},{.25,.01,.01,.03*d,.31}})
 end
 s:box(0,.32,.35,.35,.105,.13,0xffda49)
end
local function shell(s)
 chassis(s,0x506789)
 s:disc(0,1.13,0,.62,.81,ink,8)
 s:box(0,1.59,.59,.69,.16,.25,0xff6d24)
 for d=-1,1,2 do s:box(d*.74,1.22,.54,.34,.35,1.26,steel) end
end
local function plating(s)
 for j=1,8 do
  local a=j*math.pi/4;local x,z=math.sin(a),math.cos(a)
  local r=j%2==0 and .46 or .37
  s:loft(.84*x,.67,.84*z,6,0x324d77,{{0,r},{.89,r*1.09,r*1.09,.08*x,.08*z,0x587bb0},{1.2,r,r,0,0,0x9bc7ee},{1.35,r*.72,r*.72,0,0,0xd6efff}},a)
 end
 s:disc(0,1.95,0,.6,.16,0x23416a,8);s:disc(0,2.12,0,.46,.13,0x79dbff,8)
end
local function brute(s)
 local rust=0x9c4339
 s:loft(0,.48,0,8,rust,{{0,.71,.64},{.79,1.16,.91,0,0,0x793433},{1.81,1.37,1.15,0,-.21,0xbb5342},{2.25,1.03,.92,0,-.32,rust}})
 s:orb(0,2.29,.57,.69,.64,.66,ink,7)
 s:box(0,2.43,1.17,.81,.18,.18,0xffca47)
 for d=-1,1,2 do
  s:box(.71*d,.41,0,.86,.75,1.21,steel)
  s:loft(.66*d,2.36,.73,5,0xdfb974,{{0,.24},{.52,.16,.15,.25*d,.31},{.94,.01,.01,.33*d,.52}})
  s:orb(1.32*d,2.04,0,.62,.71,.7,0xa93f28,7)
  s:loft(1.59*d,.16,.53,7,ink,{{0,.64},{.39,.78},{.52,.76,.76,0,0,0xf78428},{1.14,.65,.68,0,0,steel},{1.69,.47,.51,0,-.29,rust}})
  for j=0,2 do s:box(d*(1.27+j*.33),.56,1.13,.23,.56,.24,light) end
 end
end
local function volatile(s)
 s:disc(0,.18,0,.57,.43,ink,8)
 s:orb(0,.84,0,.69,.77,.69,0xff4124,8)
 s:disc(0,1.51,0,.35,.19,ink,8);s:disc(0,1.71,0,.21,.16,0xffe473,7)
 for d=-1,1,2 do
  s:box(.62*d,.48,0,.29,.64,.85,steel)
  s:box(.43*d,1.05,0,.13,.76,1.04,0x542638)
 end
 s:box(0,.91,.68,.17,.41,.05,white);s:box(0,.56,.61,.17,.13,.09,white)
end
local function splitter(s)
 s:loft(0,.14,0,8,0x153d36,{{0,.68},{.78,.95},{1.51,.67,.67,0,0,0x66b52b},{1.96,.14,.14,0,0,0xc4ff62}})
 for i=1,6 do
  local a=i*math.pi/3
  s:orb(math.sin(a)*.69,1.03,math.cos(a)*.69,.39,.57,.38,0xb0e44e,6)
  s:disc(math.sin(a)*.81,1.38,math.cos(a)*.81,.16,.13,0xfbff9d,5)
 end
end
local function ward(s)
 s:disc(0,0,0,1.01,.24,steel,6);s:disc(0,.24,0,.81,.15,0x3cf5ff,6)
 s:disc(0,.39,0,.53,.58,ink,6)
 s:loft(0,.93,0,6,0x2868c2,{{0,.08},{.76,.66,.66,0,0,0x188eea},{1.65,.04,.04,0,0,0x83ffff}})
 for i=1,3 do
  local a=2*math.pi*i/3
  s:loft(.79*math.sin(a),.16,.79*math.cos(a),5,steel,{{0,.21},{1.52,.13},{1.83,.08,.08,0,0,0x84faff}})
 end
end
local builders={mite=mite,shell=shell,brute=brute,volatile=volatile,splitter=splitter,ward=ward,
 ram=ram,sniper=sniper,medic=medic,mortar=mortar,courier=courier}
function P.make(root,mat,kind)
 local build=builders[kind];if not build then return end
 local body=root:CreateChild(kind);local s=M.new(body,'Shell')
 build(s)
 local armor
 if kind=='shell' then
  local layer=M.new(body,'BreakablePlates');plating(layer);armor=layer:finish(mat)
 end
 return {body=body,mesh=s:finish(mat),armor=armor}
end
function P.crown(s,mode)
 local c=({keys=0xffb942,cold=0x79ebff,vent=0xff5124,final=0xcd82ff})[mode]
 if not c then return end
 if mode=='final' then
  for i=1,12 do local a=i*math.pi/6;s:disc(math.cos(a)*.84,2.04,math.sin(a)*.84,.102,.18,c,5) end
 elseif mode=='vent' then
  for j=-1,1 do s:disc(.34*j,1.51,-.38,.165,.74,steel,6);s:disc(.34*j,2.25,-.38,.14,.09,c,6) end
 else
  for i=-2,2 do
   local h=mode=='cold' and .95-.19*math.abs(i) or (i%2==0 and .6 or .34)
   s:loft(.25*i,1.51,-.21,5,c,{{0,.21},{h*.68,.14,.14,i*.07,0,c},{h,.02,.02,i*.12,0,white}})
  end
 end
end
return P
