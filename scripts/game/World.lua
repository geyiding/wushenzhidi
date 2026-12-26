local E=require('game.Expedition')
local Packs=require('game.Encounters')
local M=require('game.Mesh')
local A=require('game.Models')
local F=require('game.Landscape')
local W={yaw=-12}
local cos,sin,pi=math.cos,math.sin,math.pi
-- Reuse only the mesh. Cooldowns, guard ownership and combat state stay on
-- the freshly spawned simulation actor, never on a recycled node.
local function acquire(v,mode)
 local m=v.kind=='mite' and table.remove(W.mites)
 if m then m.body.enabled=true;return m end
 return A.actor(W.scene,W.mat,v.kind,nil,mode)
end
local function release(v,m)
 if v.kind=='mite' and #W.mites<26 then
  m.body.enabled=false;W.mites[#W.mites+1]=m
 else m.body:Remove() end
 W.actors[v]=nil
end
function W.open(g)
 local scene=Scene();W.scene=scene;scene:CreateComponent('Octree')
 local cam=scene:CreateChild('PilotCamera');W.cam=cam;W.camera=cam:CreateComponent('Camera');W.camera.fov=43;W.camera.farClip=95;W.camera.nearClip=.15
 renderer:SetViewport(0,Viewport:new(scene,W.camera));renderer.shadowMapSize=2048;renderer.hdrRendering=false
 local bound=300
 local zone=scene:CreateComponent('Zone');zone.boundingBox=BoundingBox(Vector3(-bound,-40,-bound),Vector3(bound,90,bound));zone.ambientColor=({Color(.68,.60,.59),Color(.57,.67,.82),Color(.46,.66,.7),Color(.76,.47,.42),Color(.56,.57,.78)})[g.map.region]
 local sun=scene:CreateChild('Sun');sun.direction=Vector3(.56,-1,-.48):Normalized();local lamp=sun:CreateComponent('Light');lamp.lightType=LIGHT_DIRECTIONAL
 lamp.color=Color(1,.90,.76);lamp.brightness=.81;lamp.castShadows=true;lamp.shadowIntensity=.15;lamp.shadowCascade=CascadeParameters(28,48,72,90,.8);lamp.shadowBias=BiasParameters(.00035,.55)
 local mat=M.material();W.mat=mat;W.actors={};W.keys={};W.mites={}
 coroutine.yield(.08)
 F.open(W,g)
 coroutine.yield(.74)
 W.gun=g.stats.gun;W.rig=g.stats.rig;W.p=A.actor(scene,mat,'hunter',W.gun,nil,W.rig)
 if g.mode=='escort' then W.car=A.device(scene,mat,'escort') end
 W.loot=A.key(scene,mat,true);coroutine.yield(.82)
 local n=Packs.size(g)
 for i=1,n do
  local m=A.actor(scene,mat,'mite')
  m.body.enabled=false;W.mites[i]=m
  if i%4==0 then coroutine.yield(.82+.1*i/n) end
 end
 for i,v in ipairs(g.foes) do
  W.actors[v]=acquire(v,g.mode)
  if i%2==0 then coroutine.yield(.92+.07*i/#g.foes) end
 end
 W.update(g)
end
function W.update(g)
 local t=g.elapsed;local p=g.p;local shake=math.min(.085,g.shake*.44)
 local target=Vector3(p.x+shake*cos(t*148),.72,p.z+shake*sin(t*196))
 local rot=Quaternion(0,W.yaw,0)*Quaternion(51,0,0)
 local aspect=graphics:GetWidth()/math.max(1,graphics:GetHeight());local distance=21.6*math.max(1,math.min(1.66,1.18/aspect))
 if g.puzzle then
  -- Pull the camera back and frame all three plates, including on narrow screens.
  local v=g.puzzle
  local d=math.sqrt((p.x-v.x)^2+(p.z-v.z)^2)
  local k=math.max(0,math.min(1,(14-d)/7))
  target=target+Vector3(v.x-p.x,0,v.z-p.z)*(.56*k)
  distance=distance*(1+k*(aspect<.75 and .36 or .16))
 end
 W.cam.position=target-rot*Vector3(0,0,1)*distance;W.cam.rotation=rot
 if W.gun~=g.stats.gun or W.rig~=g.stats.rig then
  W.p.body:Remove();W.gun=g.stats.gun;W.rig=g.stats.rig
  W.p=A.actor(W.scene,W.mat,'hunter',W.gun,nil,W.rig)
 end
 W.p.body.position=Vector3(p.x,.033*math.abs(sin(p.step)),p.z);W.p.body.rotation=Quaternion(0,p.face*180/pi,0)
 if W.p.weapon then
  local j=math.min(1,(t-(g.swing or -2))/math.min(.3,g.stats.delay))
  local thrust=g.stats.gun==8 and math.sin(j*pi) or 0
  W.p.weapon.position=Vector3(.296,1.16,.28+thrust*1.1)
  local yaw=g.stats.gun==8 and 0 or (g.stats.gun==9 and 118 or 54)*math.sin(j*2*pi)
  W.p.weapon.rotation=Quaternion(0,yaw,0)
 end
 for i,l in ipairs(W.p.legs) do l.rotation=Quaternion((i==1 and 1 or -1)*sin(p.step)*35,0,0) end
 for i,v in ipairs(g.keys) do
  local node=W.keys[i];node.enabled=E.visible(g,i);node.position=Vector3(v.x,1.04+.11*sin(t*3+i),v.z);node.rotation=Quaternion(19,t*55,g.id==5 and 0 or 24)
 end
 F.update(W,g)
 if W.car then W.car.position=Vector3(g.car.x,.12+.08*sin(3*t),g.car.z);W.car.rotation=Quaternion(0,(g.car.face or 0)*180/pi,0) end
 W.loot.enabled=g.phase=='loot';if g.loot then W.loot.position=Vector3(g.loot.x,1.36+.12*sin(4*t),g.loot.z);W.loot.rotation=Quaternion(26,t*71,28) end
 for _,v in ipairs(g.foes) do
  if (v.x-p.x)^2+(v.z-p.z)^2<32^2 then
   if not W.actors[v] then W.actors[v]=acquire(v,g.mode) end
   local model=W.actors[v]
   if v.elite and not model.elite then
    local sc=v.wild and 1.36 or 1.13;model.body.scale=Vector3(sc,sc,sc)
    model.elite=true
   end
   if model.armor then model.armor.enabled=v.plating>0 end
   local tracked=v.kind=='ram' or v.kind=='mortar' or v.kind=='brute' or v.kind=='ward' or v.kind=='shell'
   local height=tracked and .01 or .13+.09*sin(t*4+v.id)
   local wind=v.warn and 1-v.warn/v.windup or 0
   local lean=v.rushing and 12 or v.exposed and 16 or v.cast=='rush' and -12*wind or 0
   local bank=v.stun>0 and 24 or tracked and 0 or sin(t*4+v.id)*3.5
   if v.kind=='mite' then
    height=.025+.045*math.abs(sin(t*15+v.id));lean=v.bite and -21 or 0
   elseif v.kind=='brute' then lean=v.cast=='slam' and -21*wind or v.exposed and 19 or 0
   elseif v.kind=='volatile' then bank=sin(t*32)*wind*13
   elseif v.kind=='ward' then bank=0 end
   model.body.position=Vector3(v.x,height,v.z)
   model.body.rotation=Quaternion(v.flash*72+lean,v.face*180/pi,bank)
  end
 end
 for v,m in pairs(W.actors) do if v.hp<=0 or (v.x-p.x)^2+(v.z-p.z)^2>36^2 then release(v,m) end end
end
function W.warp(g)
 F.stream(W,g,true)
 W.update(g)
end
function W.close()
 if W.scene then renderer:SetViewport(0,nil);W.scene:Clear();W.scene=nil;W.car=nil;W.salvage=nil;W.cages=nil;W.boxes=nil;W.chunks=nil;W.pending=nil;W.ground=nil;W.actors=nil;W.mites=nil;W.p=nil;W.keys=nil;W.loot=nil;W.camera=nil;W.cam=nil end
end
return W
