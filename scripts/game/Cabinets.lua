local M=require('game.Mesh')
local A=require('game.Arcade')
local C={}
local ink,steel,trim=0x102334,0x38516a,0x88a6b7
local function make(w,m)
 local s=M.new(w.scene,'SalvageTerminal')
 local c=m.done and 0x617887 or A.colors[m.kind]
 s:disc(0,.03,0,1.54,.16,ink,10)
 s:disc(0,.19,0,1.4,.08,c,10)
 s:box(0,.87,0,2.15,1.28,1.45,steel)
 s:box(0,.84,-.75,1.45,.63,.22,ink)
 s:box(0,.59,-.97,1.66,.17,.6,trim)
 s:box(0,1.31,-.86,2.23,.19,.63,steel)
 s:box(0,2.16,.17,2.38,1.82,1.22,ink)
 s:box(0,2.12,-.47,2.16,1.3,.18,steel)
 s:box(0,2.12,-.59,1.94,1.15,.12,ink)
 s:box(0,3.01,.01,2.6,.29,1.55,c)
 for side=-1,1,2 do
  s:box(1.11*side,2.17,-.55,.19,1.53,.37,c)
  s:box(.73*side,3.22,0,.52,.13,.56,trim)
  for j=0,2 do s:box(.88*side,.68+j*.15,-.754,.21,.06,.06,ink) end
 end
 if m.kind==1 then
  for j=-1,1 do
   s:box(j*.62,2.13,-.7,.53,.92,.29,0xf6d395)
   s:orb(j*.62,2.16,-.89,.18,.2,.08,j==0 and 0xe43b22 or 0x099aa9,5)
  end
  s:box(1.43,1.56,0,.7,.37,.43,trim);s:box(1.68,2.21,0,.16,1.41,.17,steel)
  s:orb(1.68,2.99,0,.32,.32,.32,0xff4827)
  for j=-2,2 do s:disc(j*.4,3.16,-.51,.108,.11,0xfff1ad,6) end
 elseif m.kind==2 then
  for j=1,14 do
   local a=j*math.pi/7
   s:box(math.sin(a)*.62,2.11+math.cos(a)*.46,-.74,.15,.15,.17,j<4 and 0xffce57 or c)
  end
  s:box(.19,2.12,-.81,.54,.095,.12,0xffffff)
  s:disc(0,3.13,0,.67,.19,steel,10);s:disc(0,3.32,0,.47,.14,c,10)
 else
  for i=1,4 do
   local color=({0x66edff,0xffba55,0x96ff95,0xff7fb2})[i]
   s:box(i%2*.81-.41,1.87+((i-1)//2)*.51,-.74,.66,.38,.17,m.done and steel or color)
   s:disc(i*.42-1.05,3.16,0,.14,(i%3)*.23+.25,color,7)
  end
 end
 local body=s:finish(w.mat)
 body.position=Vector3(m.x,0,m.z);body.rotation=Quaternion(0,-12,0)
 return body
end
function C.update(w,g)
 for _,m in ipairs(g.machines) do
  local near=(g.p.x-m.x)^2+(g.p.z-m.z)^2<32^2
  if m.node and (not near or m.spent~=m.done) then m.node:Remove();m.node=nil end
  if near and not m.node then m.node=make(w,m);m.spent=m.done end
 end
end
return C
