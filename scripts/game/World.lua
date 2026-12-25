local M=require('game.Mesh')
local A=require('game.Models')
local W={yaw=-12}
local cos,sin,pi=math.cos,math.sin,math.pi
local function environment(root,g,mat)
 local ice=g.id==2
 local dark,rock,cap,trim,light=0x723d36,0xb86245,0xe99b61,0x59413a,0x67fff3
 if ice then dark,rock,cap,trim,light=0x263e67,0x506d96,0xb2dcff,0x302c53,0xf58cff end
 local seed=4431;local function rnd() seed=(16807*seed)%2147483647;return seed/2147483647 end
 local s=M.new(root,'Sanctuary')
 local function gem(x,z,b)
  for i=-1,1 do
   local h=b*(i==0 and 1.5 or .76+rnd()*.4);local r=b*(i==0 and .34 or .21)
   local k=ice and 0x926eff or 0x169f9c
   s:loft(x+i*.34*b,0,z+rnd()*.44,5,k,{{0,r},{h*.28,r*1.07,r,i*.14*b,0,k},{h*.82,r*.72,r*.85,i*.31*b,0,light},{h,.006,.006,i*.39*b,0,0xe0ffff}},rnd())
  end
 end
 local function pillar(x,z,h,b)
  for j,t in ipairs({{0,1.78,.28,dark},{.25,1.61,.25,cap},{.47,1.34,.19,trim},{.64,1.17,h-.85,rock},{h-.28,1.31,.16,trim},{h-.11,1.58,.24,cap}}) do
   s:box(x,(t[1]+t[3]/2)*b,z,t[2]*b,t[3]*b,t[2]*b,t[4])
  end
  s:box(x,h*b*.52,z-.592*b,.53*b,(h-.97)*b,.053*b,trim)
  for j=1,4 do
   local y=(.59+(h-.86)*j/5)*b
   s:box(x,y,z-.633*b,.287*b,.047*b,.043*b,light)
   s:box(x+(j%2-.5)*.217*b,y+.082*b,z-.633*b,.051*b,.2*b,.052*b,light)
  end
  s:box(x,(h+.132)*b,z,.92*b,.029,.93*b,trim);s:box(x,(h+.15)*b,z,.67*b,.034,.66*b,cap)
 end
 for i,v in ipairs(g.map.pillars) do
  local x,z=v[1],v[2];pillar(x,z,2.41+rnd()*.82,1);gem(x+.72,z+.45,.51+rnd()*.5)
 end
 coroutine.yield(.29)
 for i=-5,5 do
  if i%3==0 then coroutine.yield(.30+(i+5)*.024) end
  for _,dir in ipairs({-1,1}) do
   local x=i*2.55;local z=dir*13.15
   if i~=0 then
    for j=1,dir==1 and 4 or 2 do s:box(x+(j%2)*.14,j*.58-.28,z,2.51,.57,1.66,j==4 and cap or rock) end
   end
   for j=1,3 do s:box(dir*13.36,j*.52-.23,x,1.7,.518,2.52,rock) end
   if i%2==0 then pillar(dir*13.31,x,4.25,1.16);gem(dir*12.1,x-.93,1.14) end
   if i%3==1 then gem(x,dir*12,1.23) end
  end
 end
 for _,x in ipairs({-2.38,2.38}) do pillar(x,13.27,5.3,1.34) end
 s:box(0,7.42,13.25,7.5,.64,2.2,rock);s:box(0,7.84,13.25,8.1,.25,2.5,cap);s:box(0,7.42,12.12,5.8,.15,.08,light)
 for i=1,6 do s:box(0,i*.09,11.47+i*.5,4,.18*i,.54,cap) end
 coroutine.yield(.59)
 for i=1,118 do
  local x,z=rnd()*42-21,rnd()*42-21
  if math.max(math.abs(x),math.abs(z))>14 then
   local r,h=1+rnd()*2,.4+rnd()*4.7
   s:loft(x,0,z,7,rock,{{0,r},{h*.71,r*.93,r*.88,0,.38,dark},{h*.8,r*.93},{h,r*.73,r*.84,0,.24,cap}},rnd())
  end
 end
 s:finish(mat)
 coroutine.yield(.65)
 s=M.new(root,'Boulders')
 for i=1,155 do
  local x,z=rnd()*25-12.5,rnd()*24-12
  if math.abs(x)>2 and math.abs(z)>1.3 then
   local r=.031+rnd()^3*.28
   s:loft(x,0,z,5,rock,{{-.02,r},{r*.5,r*.83},{r,r*.53,r*.42,0,0,cap}},rnd())
   if i%6==0 then for k=1,8 do
    local a=rnd()*pi*2;local b=.14+rnd()*.27
    s:face(Vector3(x-.045,.01,z),Vector3(x+.045,.01,z),Vector3(x+b*cos(a),b*.77,z+b*sin(a)),nil,ice and 0xa7ccff or 0xae7538)
   end end
  end
 end
 for k=0,15 do
  local a=k*pi/8;local x,z=2.17*cos(a),-7+2.17*sin(a)
  s:disc(x,.01,z,.135,.08,trim,6);s:disc(x,.094,z,.079,.03,light,6)
 end
 s:finish(mat)
end
function W.open(g)
 local scene=Scene();W.scene=scene;scene:CreateComponent('Octree')
 local cam=scene:CreateChild('PilotCamera');W.cam=cam;W.camera=cam:CreateComponent('Camera');W.camera.fov=43;W.camera.farClip=95;W.camera.nearClip=.15
 renderer:SetViewport(0,Viewport:new(scene,W.camera));renderer.shadowMapSize=2048;renderer.hdrRendering=false
 local zone=scene:CreateComponent('Zone');zone.boundingBox=BoundingBox(Vector3(-80,-40,-80),Vector3(80,90,80));zone.ambientColor=Color(.68,.60,.59)
 local sun=scene:CreateChild('Sun');sun.direction=Vector3(.56,-1,-.48):Normalized();local lamp=sun:CreateComponent('Light');lamp.lightType=LIGHT_DIRECTIONAL
 lamp.color=Color(1,.90,.76);lamp.brightness=.81;lamp.castShadows=true;lamp.shadowIntensity=.15;lamp.shadowCascade=CascadeParameters(28,48,72,90,.8);lamp.shadowBias=BiasParameters(.00035,.55)
 local mat=M.material();W.mat=mat;W.actors={};W.keys={}
 coroutine.yield(.08)
 M.floor(scene,g.map.floor);coroutine.yield(.21)
 environment(scene,g,mat);coroutine.yield(.74)
 W.p=A.actor(scene,mat,'hunter');for i=1,3 do W.keys[i]=A.key(scene,mat,false) end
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
 local aspect=graphics:GetWidth()/math.max(1,graphics:GetHeight());local distance=17.8*math.max(1,math.min(1.66,1.18/aspect))
 W.cam.position=target-rot*Vector3(0,0,1)*distance;W.cam.rotation=rot
 W.p.body.position=Vector3(p.x,.033*math.abs(sin(p.step)),p.z);W.p.body.rotation=Quaternion(0,p.face*180/pi,0)
 for i,l in ipairs(W.p.legs) do l.rotation=Quaternion((i==1 and 1 or -1)*sin(p.step)*35,0,0) end
 for i,v in ipairs(g.keys) do
  local node=W.keys[i];node.enabled=not v.got;node.position=Vector3(v.x,1.04+.11*sin(t*3+i),v.z);node.rotation=Quaternion(19,t*55,24)
 end
 W.loot.enabled=g.phase=='loot';if g.loot then W.loot.position=Vector3(g.loot.x,1.36+.12*sin(4*t),g.loot.z);W.loot.rotation=Quaternion(26,t*71,28) end
 for _,v in ipairs(g.foes) do
  if not W.actors[v] then W.actors[v]=A.actor(W.scene,W.mat,v.kind) end
  local model=W.actors[v];model.body.position=Vector3(v.x,.13+.09*sin(t*4+v.id),v.z)
  model.body.rotation=Quaternion(v.flash*72,v.face*180/pi,v.stun>0 and 28 or sin(t*4+v.id)*3.5)
 end
 for v,m in pairs(W.actors) do if v.hp<=0 then m.body:Remove();W.actors[v]=nil end end
end
function W.close()
 if W.scene then renderer:SetViewport(0,nil);W.scene:Clear();W.scene=nil;W.actors=nil;W.p=nil;W.keys=nil;W.loot=nil;W.camera=nil;W.cam=nil end
end
return W
