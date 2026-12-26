-- A small, textured relief, not a reconstruction of the unseen reverse.
-- Only this view owns the active viewport while inspecting an item.
local D=require('ui.Draw')
local World=require('game.World')
local T=require('game.Treasure')
local I={}
local values={}
local alphabet='0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_'
for i=1,#alphabet do values[alphabet:byte(i)]=i-1 end
local function mesh(scene,item)
 local data=require('game.ReliefData')[item.id]
 local width,height,shape=data[1],data[2],data[3]
 local k=1/math.max(width,height)
 local body=scene:CreateChild('Specimen')
 local geo=body:CreateComponent('CustomGeometry')
 local mat=Material:new()
 mat:SetTechnique(0,cache:GetResource('Technique','Techniques/DiffVColAlphaMask.xml'))
 mat.cullMode=CULL_NONE
 mat:SetTexture(TU_DIFFUSE,cache:GetResource('Texture2D',string.format('art/relics/%03d.png',item.id)))
 mat:SetShaderParameter('MatDiffColor',Variant(Color(1,1,1,1)))
 geo:BeginGeometry(0,TRIANGLE_LIST)
 local n=32;local stride=n+1;local z={}
 for i=1,#shape do z[i]=values[shape:byte(i)]/180 end
 local vertices={}
 local function depth(i,ref)
  return z[i] and z[i]>0 and z[i] or ref
 end
 for row=0,n do for col=0,n do
  local idx=row*stride+col+1;local d=z[idx]
  local u,v=col/n,row/n
  local a=col>0 and idx-1 or idx;local b=col<n and idx+1 or idx
  local dx=(depth(a,d)-depth(b,d))*n*.34
  local dy=(depth(idx+stride,d)-depth(idx-stride,d))*n*.34
  local normal=Vector3(dx,dy,-1):Normalized()
  vertices[idx]={pos=Vector3((u-.5)*width*k,(.5-v)*height*k,.065-d),uv=Vector2(u,v),n=normal}
 end end
 local white=Color(1,1,1,1)
 local function put(i)
  local p=vertices[i]
  geo:DefineVertex(p.pos);geo:DefineTexCoord(p.uv);geo:DefineNormal(p.n);geo:DefineColor(white)
 end
 for row=0,n-1 do for col=0,n-1 do
  local a=row*stride+col+1;local b=a+stride
  put(a);put(a+1);put(b);put(b);put(a+1);put(b+1)
 end end
 geo:Commit();geo:SetMaterial(0,mat)
 return body
end
function I.open(a)
 if a.inspect or not a.pick then return end
 local scene=Scene();scene:CreateComponent('Octree')
 local zone=scene:CreateComponent('Zone');zone.boundingBox=BoundingBox(Vector3(-8,-8,-8),Vector3(8,8,8))
 zone.ambientColor=Color(.97,.97,.98);zone.fogColor=Color(.029,.065,.1)
 local sun=scene:CreateChild('DisplayLight');sun.direction=Vector3(.55,-.56,1):Normalized()
 local key=sun:CreateComponent('Light');key.lightType=LIGHT_DIRECTIONAL;key.brightness=.39;key.color=Color(1,.96,.9)
 local cam=scene:CreateChild('InspectCamera');local camera=cam:CreateComponent('Camera')
 camera.orthographic=true;camera.nearClip=.1;camera.farClip=7;cam.position=Vector3(0,0,-2)
 local body=mesh(scene,T.items[a.pick])
 a.inspect={scene=scene,body=body,camera=camera,angle=0,tilt=0,zoom=1}
 renderer:SetViewport(0,Viewport:new(scene,camera))
 D.buttons={};a.lock=.15
end
function I.close(a)
 if not a.inspect then return end
 renderer:SetViewport(0,World.scene and Viewport:new(World.scene,World.camera) or nil)
 a.inspect.scene:Clear();a.inspect=nil;D.buttons={};a.lock=.16
end
function I.action(a,key)
 local v=a.inspect
 if key=='back' or key=='primary' or key=='close' then I.close(a)
 elseif key=='resetView' then v.zoom=1;v.angle=0;v.tilt=0
 elseif key=='inView' then v.zoom=math.min(2.5,v.zoom+.25)
 elseif key=='outView' then v.zoom=math.max(.75,v.zoom-.25) end
end
function I.pointer(a,id,x,y,press)
 local v=a.inspect
 if press then
  local key=D.pick(x,y)
  if key then if a.lock<=0 then I.action(a,key) end;return end
  v.drag={id=id,x=x,y=y,a=v.angle,b=v.tilt}
 end
 local j=v.drag
 if j and j.id==id then
  v.angle=math.min(38,math.max(-38,j.a+(x-j.x)*.22))
  v.tilt=math.min(23,math.max(-23,j.b+(y-j.y)*.18))
 end
end
function I.update(a)
 local v=a.inspect
 v.camera.orthoSize=D.h/(math.min(D.w*.82,D.h-194)*v.zoom)
 v.body.rotation=Quaternion(v.tilt,v.angle,0)
end
function I.draw(a)
 local v=a.inspect;local p=T.items[a.pick];local w,h=D.w,D.h
 D.fade(0,0,w,84,0x081520,255,0,true)
 D.fade(0,h-115,w,115,0x091822,0,255,true)
 D.text(p.name,18,29,22,D.gold,'left',true)
 D.text(T.grade[p.grade]..'  ·  估价 '..p.price,19,57,15,p.color,'left')
 D.button('close','返回',w-100,17,82,42)
 D.text('拖动查看不同角度',w/2,h-81,15,D.gray)
 D.button('outView','-',w/2-134,h-61,52,43)
 D.button('resetView','复位  '..math.floor(v.zoom*100)..'%',w/2-73,h-61,146,43)
 D.button('inView','+',w/2+82,h-61,52,43)
end
return I
