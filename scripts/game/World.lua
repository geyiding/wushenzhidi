local E=require('game.Expedition')
local M=require('game.Mesh')
local A=require('game.Models')
local F=require('game.Landscape')
local W={yaw=-12}
local cos,sin,pi=math.cos,math.sin,math.pi
function W.open(g)
 local scene=Scene();W.scene=scene;scene:CreateComponent('Octree')
 local cam=scene:CreateChild('PilotCamera');W.cam=cam;W.camera=cam:CreateComponent('Camera');W.camera.fov=43;W.camera.farClip=95;W.camera.nearClip=.15
 renderer:SetViewport(0,Viewport:new(scene,W.camera));renderer.shadowMapSize=2048;renderer.hdrRendering=false
 local bound=300
 local zone=scene:CreateComponent('Zone');zone.boundingBox=BoundingBox(Vector3(-bound,-40,-bound),Vector3(bound,90,bound));zone.ambientColor=({Color(.68,.60,.59),Color(.57,.67,.82),Color(.46,.66,.7),Color(.76,.47,.42),Color(.56,.57,.78)})[g.map.region]
 local sun=scene:CreateChild('Sun');sun.direction=Vector3(.56,-1,-.48):Normalized();local lamp=sun:CreateComponent('Light');lamp.lightType=LIGHT_DIRECTIONAL
 lamp.color=Color(1,.90,.76);lamp.brightness=.81;lamp.castShadows=true;lamp.shadowIntensity=.15;lamp.shadowCascade=CascadeParameters(28,48,72,90,.8);lamp.shadowBias=BiasParameters(.00035,.55)
 local mat=M.material();W.mat=mat;W.actors={};W.keys={}
 coroutine.yield(.08)
 F.open(W,g)
 coroutine.yield(.74)
 W.p=A.actor(scene,mat,'hunter',g.stats.gun)
 if g.mode=='escort' then W.car=A.device(scene,mat,'escort') end
 W.loot=A.key(scene,mat,true);coroutine.yield(.82)
 for i,v in ipairs(g.foes) do
  W.actors[v]=A.actor(scene,mat,v.kind)
  if i%2==0 then coroutine.yield(.82+.17*i/#g.foes) end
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
   if not W.actors[v] then W.actors[v]=A.actor(W.scene,W.mat,v.kind) end
   local model=W.actors[v];model.body.position=Vector3(v.x,.13+.09*sin(t*4+v.id),v.z)
   model.body.rotation=Quaternion(v.flash*72,v.face*180/pi,v.stun>0 and 28 or sin(t*4+v.id)*3.5)
  end
 end
 for v,m in pairs(W.actors) do if v.hp<=0 or (v.x-p.x)^2+(v.z-p.z)^2>36^2 then m.body:Remove();W.actors[v]=nil end end
end
function W.warp(g)
 F.stream(W,g,true)
 W.update(g)
end
function W.close()
 if W.scene then renderer:SetViewport(0,nil);W.scene:Clear();W.scene=nil;W.car=nil;W.salvage=nil;W.cages=nil;W.boxes=nil;W.chunks=nil;W.pending=nil;W.ground=nil;W.actors=nil;W.p=nil;W.keys=nil;W.loot=nil;W.camera=nil;W.cam=nil end
end
return W
