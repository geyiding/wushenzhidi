local E=require('game.Expedition')
local M=require('game.Mesh')
local A=require('game.Models')
local F=require('game.ForestView')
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
local function expedition(root,g,mat)
 local m=g.map;local r=m.region;local X,Z=m.X,m.Z
 local color=({{0x72382a,0xae623a,0xefba72,0x58efff},{0x213351,0x477eaa,0xb3ecff,0x8deaff},{0x142543,0x2b6784,0x36dbb1,0xb8ff83},{0x302937,0x71515a,0xce6c3f,0xffad33},{0x1a2144,0x535d88,0x93b3dc,0x86fcff}})[r]
 local dark,rock,cap,light=table.unpack(color);local s=M.new(root,'Frontier');local seed=g.id*479
 local function roll() seed=seed*16807%2147483647;return seed/2147483647 end
 local function landmark(x,z,h)
  if r==2 then
   for i=-1,1 do local b=i==0 and h*1.45 or h*.8
    s:loft(x+i*.46,0,z+.24*math.abs(i),5,rock,{{0,.65},{b*.38,.55},{b*.85,.32,.4,i*.4,0,cap},{b,.012,.012,i*.66,0,0xeaffff}},roll())
   end
  elseif r==3 then
   s:loft(x,0,z,8,dark,{{0,.91},{h*.32,.45},{h*.86,.31,.3,.21,0,rock},{h,.6}})
   for j=0,2 do
    local u=x+(j==0 and .17 or j==1 and -.56 or .69);local v=h*(1-j*.27);local b=1.17-.24*j
    s:loft(u,v,z,9,light,{{-.22,b*.42},{-.05,b},{0,b*1.04,b*1.04,0,0,light},{b*.32,b*.83,b*.83,0,0,g.id==5 and 0x31c4b7 or 0xbd70e8},{b*.5,b*.45,b*.45,0,0,rock}})
    s:disc(u,v+b*.51,z,b*.22,.045,light,7)
   end
  elseif r==4 then
   s:disc(x,0,z,.94,h,dark,8)
   for j=1,4 do s:disc(x,h*j/5,z,1,.11,j==4 and light or rock,8) end
   s:disc(x,h,z,.98,.22,rock,8);s:disc(x,h+.22,z,.7,.03,dark,8);s:disc(x,h+.26,z,.48,.05,light,8)
  elseif r==1 then
   s:box(x,h*.42,z,1.95,h*.84,1.8,rock);s:box(x,h*.82,z,1.96,.16,1.89,cap)
   for j=-1,1 do s:box(x+j*.65,h*.43,z-.91,.1,h*.8,.12,dark) end
   s:box(x,h*.66,z-.94,1.3,.17,.09,light)
  else
   s:loft(x,0,z,6,dark,{{0,.96},{h*.36,.87},{h*.45,.72,.72,0,0,rock},{h,.64,.64,.14,0,cap}})
   s:disc(x,h+.05,z,.64,.16,light,6);s:disc(x,h+.27,z,.5,.25,dark,6)
   s:box(x,h*.68,z-.73,.18,h*.45,.085,light)
  end
 end
 for i,v in ipairs(m.pillars) do
  landmark(v[1],v[2],1.45+roll()*1.12)
  if i%5==0 then coroutine.yield(.22+i/#m.pillars*.18) end
 end
 for j=1,4 do
  local b=j<=2 and X or Z;local sign=j%2==0 and 1 or -1
  for i=-b,b,2 do
   local x,z=i,sign*(Z+1.24);if j>2 then x,z=sign*(X+1.24),i end
   local h=.6+roll()*.55
   s:box(x,h*.5,z,2.04,h,2.04,dark);s:box(x,h,z,2,.11,2,rock)
   if (i+b)%4==0 then s:box(x,h+.08,z,1.64,.08,.19,light) end
   if (i+b)%6==0 then
    local dx,dz=j>2 and sign or 0,j<=2 and sign or 0
    landmark(x+dx*2,z+dz*2,2+roll()*3.6)
    if r<4 then s:loft(x+dx*4.8,0,z+dz*4.8,6,rock,{{0,3.7},{2,3},{3.4+roll()*2,1.73,2,0,0,cap}},roll()) end
   end
   if (i+b)%20==0 then coroutine.yield(.41+j*.05) end
  end
 end
 s:finish(mat);coroutine.yield(.63);s=M.new(root,'Waystations')
 for i,o in ipairs(g.keys) do
  if g.mode=='cold' or g.mode=='link' or g.mode=='vent' then
   local c=g.mode=='vent' and 0xff9232 or g.mode=='cold' and 0xffbf54 or light
   for k=0,11 do local a=k*pi/6;s:disc(o.x+cos(a)*2.86,.01,o.z+sin(a)*2.86,.17,.14,c,6) end
   s:disc(o.x,0,o.z,1.27,.11,dark);s:disc(o.x,.12,o.z,1.12,.08,c);s:disc(o.x,.21,o.z,.9,.12,rock)
   if g.mode=='link' then s:loft(o.x,.3,o.z,10,cap,{{0,.2},{.48,.28},{.84,1.08},{.89,.92,.92,0,0,dark}}) end
  end
 end
 for _,p in ipairs(m.hazards) do
  local u,v,b=p[1],p[2],p[3];local c=r==3 and 0x74eb42 or 0xff6126
  s:disc(u,.01,v,b,.035,c,24);s:disc(u,.05,v,b*.89,.012,r==3 and 0x267341 or 0xba3620,22)
  for j=1,16 do local a=roll()*6.28;local q=b*.81*roll();s:disc(u+cos(a)*q,.07,v+sin(a)*q,.08+roll()*.2,.046,c,5) end
 end
 for k=0,15 do local a=k*pi/8;s:disc(g.escape.x+2.17*cos(a),.01,g.escape.z+2.17*sin(a),.13,.09,light,6) end
 s:finish(mat)
end
function W.open(g)
 local scene=Scene();W.scene=scene;scene:CreateComponent('Octree')
 local cam=scene:CreateChild('PilotCamera');W.cam=cam;W.camera=cam:CreateComponent('Camera');W.camera.fov=43;W.camera.farClip=95;W.camera.nearClip=.15
 renderer:SetViewport(0,Viewport:new(scene,W.camera));renderer.shadowMapSize=2048;renderer.hdrRendering=false
 local bound=g.map.forest and 300 or 80
 local zone=scene:CreateComponent('Zone');zone.boundingBox=BoundingBox(Vector3(-bound,-40,-bound),Vector3(bound,90,bound));zone.ambientColor=({Color(.68,.60,.59),Color(.57,.67,.82),Color(.46,.66,.7),Color(.76,.47,.42),Color(.56,.57,.78)})[g.map.region]
 local sun=scene:CreateChild('Sun');sun.direction=Vector3(.56,-1,-.48):Normalized();local lamp=sun:CreateComponent('Light');lamp.lightType=LIGHT_DIRECTIONAL
 lamp.color=Color(1,.90,.76);lamp.brightness=.81;lamp.castShadows=true;lamp.shadowIntensity=.15;lamp.shadowCascade=CascadeParameters(28,48,72,90,.8);lamp.shadowBias=BiasParameters(.00035,.55)
 local mat=M.material();W.mat=mat;W.actors={};W.keys={}
 coroutine.yield(.08)
 if g.map.forest then
  F.open(W,g)
 else
  M.floor(scene,g.map.floor);coroutine.yield(.21)
  if g.id==1 then environment(scene,g,mat) else expedition(scene,g,mat) end
  for i=1,#g.keys do W.keys[i]=A.key(scene,mat,false) end
  W.cache=A.device(scene,mat,'cache');W.cache.position=Vector3(g.cache.x,0,g.cache.z)
 end
 coroutine.yield(.74)
 W.p=A.actor(scene,mat,'hunter')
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
 local aspect=graphics:GetWidth()/math.max(1,graphics:GetHeight());local distance=(g.map.forest and 21.6 or 17.8)*math.max(1,math.min(1.66,1.18/aspect))
 W.cam.position=target-rot*Vector3(0,0,1)*distance;W.cam.rotation=rot
 W.p.body.position=Vector3(p.x,.033*math.abs(sin(p.step)),p.z);W.p.body.rotation=Quaternion(0,p.face*180/pi,0)
 for i,l in ipairs(W.p.legs) do l.rotation=Quaternion((i==1 and 1 or -1)*sin(p.step)*35,0,0) end
 for i,v in ipairs(g.keys) do
  local node=W.keys[i];node.enabled=E.visible(g,i);node.position=Vector3(v.x,1.04+.11*sin(t*3+i),v.z);node.rotation=Quaternion(19,t*55,g.map.forest and 0 or 24)
 end
 if g.map.forest then F.update(W,g) else W.cache.enabled=not g.cache.got end
 if W.car then W.car.position=Vector3(g.car.x,.12+.08*sin(3*t),g.car.z);W.car.rotation=Quaternion(0,(g.car.face or 0)*180/pi,0) end
 W.loot.enabled=g.phase=='loot';if g.loot then W.loot.position=Vector3(g.loot.x,1.36+.12*sin(4*t),g.loot.z);W.loot.rotation=Quaternion(26,t*71,28) end
 for _,v in ipairs(g.foes) do
  if not g.map.forest or (v.x-p.x)^2+(v.z-p.z)^2<32^2 then
   if not W.actors[v] then W.actors[v]=A.actor(W.scene,W.mat,v.kind) end
   local model=W.actors[v];model.body.position=Vector3(v.x,.13+.09*sin(t*4+v.id),v.z)
   model.body.rotation=Quaternion(v.flash*72,v.face*180/pi,v.stun>0 and 28 or sin(t*4+v.id)*3.5)
  end
 end
 for v,m in pairs(W.actors) do if v.hp<=0 or g.map.forest and (v.x-p.x)^2+(v.z-p.z)^2>36^2 then m.body:Remove();W.actors[v]=nil end end
end
function W.warp(g)
 F.stream(W,g,true)
 W.update(g)
end
function W.close()
 if W.scene then renderer:SetViewport(0,nil);W.scene:Clear();W.scene=nil;W.car=nil;W.cache=nil;W.boxes=nil;W.chunks=nil;W.pending=nil;W.ground=nil;W.actors=nil;W.p=nil;W.keys=nil;W.loot=nil;W.camera=nil;W.cam=nil end
end
return W
