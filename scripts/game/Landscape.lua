local Cabinets=require('game.Cabinets')
-- A shoreline is clipped against exactly the triangles sampled in Terrain.depth.
-- Only chunks around the camera own drawables. Re-entry uses the same seed.
local S=require('game.Scenery')
local M=require('game.Mesh')
local A=require('game.Models')
local V={}
local sin,cos,pi,abs,min,max,floor=math.sin,math.cos,math.pi,math.abs,math.min,math.max,math.floor
local size=20
local palettes={
 -- gills, cap, rim, leaf, fleck, moss
 {0x6ffff1,0x188995,0x32d4c0,0x41a78c,0xb4fff5,0x296e61},
 {0xffca71,0xab314c,0xf6644c,0x66993e,0xffefa1,0x717434},
 {0xd697ff,0x6443b0,0xaa67ed,0x3873a2,0xf2d3ff,0x265379},
 {0xffea77,0xb9741b,0xffb435,0xb7b73f,0xfffbc3,0x82883a},
 {0x7cf9ff,0x2446a5,0x25a1ec,0x2088a5,0xb2ffe6,0x246e75}
}
local function biome(x,z)
 if x>40+sin(z*.07)*14 then return z>46 and 4 or 2 end
 if z>61+sin(x*.07)*10 then return 3 end
 if x< -57 or z> -19 then return 5 end
 return 1
end
local function rng(x,z)
 local seed=(7153+x*95873+z*2549)%2147483646+1
 return function() seed=seed*16807%2147483647;return seed/2147483647 end
end
local function mushroom(s,x,y,z,h,r,c,roll,spots)
 local dx,dz=(roll()-.5)*r*.58,(roll()-.5)*r*.45
 local u,v=x+dx,z+dz
 s:loft(x,y,z,7,0x243550,{{0,r*.42},{h*.21,r*.25,r*.28,0,0,0x355468},{h*.8,r*.145,r*.17,dx,dz,0xb0d2bf},{h,r*.37,r*.37,dx,dz,c[1]}},.4)
 s:loft(u,y+h,z+dz,10,c[1],{{-r*.21,r*.36},{-.05*r,r*.96,r*.94,0,0,c[1],1.18},{.045*r,r,r,0,0,c[3]},{r*.35,r*.81,r*.81,dx*.26,0,c[2]},{r*.57,r*.44,r*.43,dx*.46,0,c[3]}},.33)
 if spots then
  for i=1,6 do
   local a=i*pi/3+.2;local b=(.07+roll()*.069)*r
   s:disc(u+r*.61*cos(a)+dx*.33,y+h+.39*r,v+r*.61*sin(a),b,.091*r,c[5],6)
  end
  s:disc(u+dx*.5,y+h+.574*r,v,r*.19,.026*r,c[5],7)
 end
end
local function leaves(s,x,y,z,r,c,roll)
 for i=1,7 do
  local a=i*2.4;local b=r*(.33+roll()*.7);local h=r*(.55+roll()*.8)
  local tip=Vector3(x+b*cos(a),y+h*.73,z+b*sin(a))
  local base=Vector3(x,y,z);local k=.19*r
  local mid=Vector3(x+b*.5*cos(a),y+h*.68,z+b*.5*sin(a))
  for _,d in ipairs({-k,k}) do
   local side=Vector3(mid.x+d*sin(a),mid.y-.19*r,mid.z-d*cos(a))
   s:face(base,side,tip,mid,i%3==0 and c[3] or c[4],d<0 and 1.14 or .8)
  end
 end
end
-- Northern growths hold translucent-looking mineral spines, the eastern
-- pollen fields carry large open flowers. Their silhouettes guide navigation.
local function bloom(s,x,y,z,r,c)
 s:loft(x,y,z,7,0x305748,{{0,r*.32},{r*.85,r*.15},{r*1.14,r*.34}})
 for i=1,11 do
  local a=i*pi*2/11;local u,v=cos(a)*r,sin(a)*r;local h=r*(i%2==0 and 1.57 or 1.38)
  s:loft(x,y,z,5,c[2],{{r*.77,.09,.09,u*.18,v*.18},{r*1.15,r*.39,r*.39,u*.53,v*.53,c[3]},{h,r*.16,r*.16,u*.97,v*.97,c[5]},{h+r*.14,.02,.02,u*1.1,v*1.1,c[1]}})
 end
 s:loft(x,y,z,10,0xb94524,{{r*1.02,r*.61},{r*1.41,r*.54,r*.54,0,0,0xf37724},{r*1.54,r*.35,r*.35,0,0,0xffce42}})
 for n=1,8 do local a=pi*n*.25
  s:disc(x+cos(a)*r*.34,y+r*1.53,z+sin(a)*r*.34,.065*r,.123*r,0xfff382,5)
 end
end
local function geode(s,x,y,z,r,c,roll)
 for i=0,6 do
  local a=i*2.4;local u,v=cos(a)*r,sin(a)*r;local h=r*(i==0 and 2.1 or .6+roll()*.91)
  if i==0 then u,v=0,0 end
  local b=i==0 and r*.44 or r*.24
  s:loft(x+u*.55,y,z+v*.55,5,0x423980,{{0,b},{h*.32,b*1.1,b*1.1,u*.09,v*.09,c[2]},{h*.79,b*.83,b*.83,u*.32,v*.32,c[3]},{h,.01,.01,u*.44,v*.44,c[5]}},a)
 end
end
local function pillar(s,x,z,r,c,roll)
 local h=1+r*.39
 s:loft(x,-1.65,z,8,0x172a40,{{0,r*1.28},{1.82,r*1.04,r*.95,0,0,0x284558},{1.65+h*.71,r*.88,r*.83,-.18,.07,0x416269},{1.65+h*.82,r*.86,r*.81,-.18,.07,c[6]},{1.65+h,r*.65,r*.62,-.25,.11,c[4]}},roll())
 if c==palettes[4] then bloom(s,x-.32,h-.25,z+.23,r*.84,c)
 elseif c==palettes[3] then geode(s,x-.32,h-.25,z+.23,r*.89,c,roll)
 else mushroom(s,x-.32,h-.25,z+.23,r*.88,r*.81,c,roll,true) end
 mushroom(s,x+.54*r,h*.59,z-.29*r,r*.49,r*.48,c,roll,true)
 mushroom(s,x-.57*r,h*.34,z-.52*r,r*.52,r*.32,c,roll,false)
 leaves(s,x-.29*r,h*.9,z-.43*r,r*.38,c,roll)
end
local function texture(map)
 local mat=M.material();mat:SetTexture(TU_DIFFUSE,cache:GetResource('Texture2D','art/'..(map.id==2 and 'amber' or map.id==4 and 'ground3' or map.floor)..'.jpg'))
 mat:SetShaderParameter('MatDiffColor',Variant(map.region==1 and Color(1.58,1.22,1.08,1) or map.region==2 and Color(1.31,1.37,1.56,1) or Color(1.75,1.55,1.75,1)))
 return mat
end
local function terrain(root,mat,ground,x0,z0,map,F)
 local style=S.colors[map.id]
 local s=M.new(root,'Basalt');local top=M.new(root,'Mycelium')
 local grid={};local hasLand,hasRim=false,false
 -- Mirrored tiles keep the painted edges continuous across the whole map.
 local function uv(v)
  local k=math.abs((v/48+.5)%2-1)
  if map.region>=4 then return .096+k*.81 end
  return .035+k*.93
 end
 local function vertex(x,z,d)
  local t=max(.24,min(1,d*.147+.44))*(.92+.13*sin(.46*x+.28*z)+.08*cos(.63*z-.23*x))
  local b=biome(x,z)
  local r=b==2 and 1.44 or b==4 and 1.51 or b==3 and 1.14 or .88
  local g=b==3 and .65 or b==2 and .86 or 1
  local blue=b==4 and .59 or b==3 and 1.42 or b==2 and .78 or 1
  if map.id~=5 then
   local band=.5+.5*sin(.033*x+.027*z+map.id)
   r,g,blue=1,1,1
   if map.region==1 then g=.72+.26*band;blue=.62+.3*band
   elseif map.region==2 then r=.62+.3*band;g=.81+.18*band
   elseif map.id==6 then r=1.5;g=.72+.2*band;blue=.53+.24*band
   elseif map.region==4 then r=1.18;g=.8+.15*band;blue=.72+.28*band
   else r=.66+.33*band;g=.75+.2*band end
  end
  return {x=x,z=z,d=d,pt=Vector3(x,0,z),uv=Vector2(uv(-x),uv(z)),color=Color(min(1,r*t),min(1,g*t),min(1,blue*t),1)}
 end
 local normal=Vector3(0,1,0)
 local function put(p)
  top.g:DefineVertex(p.pt);top.g:DefineNormal(normal);top.g:DefineColor(p.color);top.g:DefineTexCoord(p.uv)
 end
 local function cut(a,b,c)
  if a.d<=0 and b.d<=0 and c.d<=0 then return end
  hasLand=true
  if a.d>0 and b.d>0 and c.d>0 then put(a);put(b);put(c);return end
  hasRim=true
  local out,rim={},{}
  local function edge(p,q)
   if p.d>0 then out[#out+1]=p end
   if (p.d>0)~=(q.d>0) then
    local k=p.d/(p.d-q.d);local v=vertex(p.x+k*(q.x-p.x),p.z+k*(q.z-p.z),0)
    out[#out+1]=v;rim[#rim+1]=v
   end
  end
  edge(a,b);edge(b,c);edge(c,a)
  put(out[1]);put(out[2]);put(out[3]);if out[4] then put(out[1]);put(out[3]);put(out[4]) end
  local p,q=rim[1],rim[2];local cap=map.id==5 and palettes[biome(p.x,p.z)][4] or style[1]
  local function point(v,h) return Vector3(v.x,h,v.z) end
  s:face(p.pt,q.pt,point(q,-.18),point(p,-.18),cap)
  s:face(point(p,-.18),point(q,-.18),point(q,-1.43),point(p,-1.43),style[2],.85+.19*sin(q.x))
  s:face(point(p,-1.43),point(q,-1.43),point(q,-1.7),point(p,-1.7),style[3])
 end
 for i=0,size,2 do for j=0,size,2 do
  local x,z=x0+i,z0+j;local d=F.sample(x/2,z/2)
  local k=i*32+j;local p=vertex(x,z,d);grid[k]=p
  if i>0 and j>0 then
   local a,b,c=grid[k-66],grid[k-2],grid[k-64]
   cut(a,c,p);cut(a,p,b)
  end
 end end
 if hasLand then top:finish(ground,false) else top.node:Remove() end
 if hasRim then s:finish(mat,false) else s.node:Remove() end
end
local function water(s,x0,z0,map,F)
 local style=S.colors[map.id]
 for i=0,4 do for j=0,4 do
  local x,z=x0+i*4,z0+j*4
  if F.depth(x+2,z+2)<4 then
   local a,b,c,d=Vector3(x,-1.61,z),Vector3(x+4,-1.61,z),Vector3(x+4,-1.61,z+4),Vector3(x,-1.61,z+4)
   local tone=.78+.18*cos(z*.25+x*.16)+.13*sin(x*.35-z*.26)
   local shade=(math.floor(x*.25)*7+math.floor(z*.25)*3)%5==0 and style[5] or style[4]
   s:face(a,b,c,nil,shade,tone);s:face(c,d,a,nil,style[4],tone*.96)
  end
 end end
end
local function buildChunk(parent,mat,ground,g,i,j)
 local map,F=g.map,g.terrain
 local x0,z0=i*size,j*size
 local root=parent:CreateChild('Grove')
 terrain(root,mat,ground,x0,z0,map,F)
 local s=M.new(root,'Understory');local roll=rng(i,j)
 water(s,x0,z0,map,F)
 S.track(s,map,x0,z0)
 for _,o in ipairs(map.pillars) do
  local x,z=o[1],o[2]
  if floor(x/size)==i and floor(z/size)==j then
   if map.id==5 then pillar(s,x,z,o[3],palettes[biome(x,z)],roll)
   else S.cover(s,map,x,z,o[3],roll) end
  end
 end
 for a=0,5 do for b=0,5 do
  local x,z=x0+(a+roll())*size/6,z0+(b+roll())*size/6
  local d=F.depth(x,z);local c=palettes[biome(x,z)]
  if map.id~=5 then S.scatter(s,map,x,z,d,roll)
  elseif d< -2.4 and d> -8 and roll()<.54 then
   local h=1.4+roll()*3.9;local r=1+roll()*1.4
   s:loft(x,-1.68,z,6,0x172637,{{0,r*1.21},{h*.67,r*.91,r*.82,0,0,0x263e55},{h,r*.58,r*.65,.21,0,c[6]}},roll())
   if roll()<.57 then mushroom(s,x,h-1.82,z,h*.62,r*.83,c,roll,true) end
  elseif d<=-1 then
   if roll()<.25 then
    local r=.25+roll()*.77
    s:disc(x,-1.59,z,r,.04,c[6],8);s:disc(x+.12,-1.55,z,r*.34,.1,c[1],6)
   else
    local l=roll()*1.4+.2
    s:face(Vector3(x,-1.585,z),Vector3(x+l,-1.585,z+.14),Vector3(x+l*.55,-1.585,z+.18),nil,0x268399)
   end
  elseif d<2 then
   if d>.03 then
    leaves(s,x,-.04,z,.66+roll()*1.17,c,roll)
    if roll()<.6 then leaves(s,x+.3,-.04,z+.4,.64,c,roll) end
    if roll()<.54 then mushroom(s,x,0,z,.48+roll()*.78,.43+roll()*.39,c,roll,false) end
   end
  elseif roll()<.54 then
   local r=.085+roll()*.25
   s:loft(x,-.035,z,5,c[6],{{0,r*1.64,r},{r*.65,r,r*.73,0,0,0x638883}},roll())
   if roll()<.67 then leaves(s,x-.18,0,z,r*2.17,c,roll) end
   if c==palettes[4] and roll()<.46 then bloom(s,x+.4,-.02,z,.32,c) end
  else
   for n=1,4 do
    local u,v=x+roll()*1.4,z+roll()*.8
    s:face(Vector3(u,.02,v),Vector3(u+.09,.02,v+.16),Vector3(u+.19,.025,v+.04),nil,n==1 and c[1] or c[4])
   end
  end
 end end
 s:finish(mat)
 return root
end
local function stations(root,g,mat)
 local s=M.new(root,'Waystones')
 for i,o in ipairs(g.stations) do
  local x,z=o.x,o.z
  local edge=S.colors[g.id][2]
  s:disc(x,0,z,2.54,.09,edge,12);s:disc(x,.1,z,2.27,.035,0x45dad4,12)
  s:disc(x,.14,z,2.1,.04,0x315163,12);s:disc(x,.19,z,1.52,.05,0x518480,8)
  for n=1,8 do
   local a=n*pi/4;s:disc(x+1.76*cos(a),.2,z+1.76*sin(a),.1,.07,0xb6fff1,6)
  end
  for _,d in ipairs({-1,1}) do
   local u,v=x+2*d,z+1.36
   s:loft(u,0,v,5,edge,{{0,.58},{.55,.45},{2.5,.29,.36,-.2*d,0,0x3f7474},{2.65,.35,.42,-.2*d,0,0x4efff2},{3.5,.08,.1,-.55*d,0,0x356070}})
  end
 end
 for _,v in ipairs(g.map.hazards) do
  local x,z,r=v[1],v[2],v[3]
  local hot=g.map.region==4;local cold=g.mode=='cold'
  local rim=hot and 0xff8423 or cold and 0x85dfff or 0x96df37
  if not cold then
   s:disc(x,.005,z,r,.03,rim,20);s:disc(x,.04,z,.92*r,.02,hot and 0xba3618 or 0x487623,20)
  end
  local roll=rng(x,z)
  for n=1,12 do
   local a=roll()*pi*2;local b=roll()*r*.78
   s:disc(x+b*cos(a),.06,z+b*sin(a),.08+roll()*.21,.05,cold and 0xc6ffff or hot and 0xffce4e or 0xbaff64,6)
  end
 end
 for i=0,15 do local a=pi*i/8;s:disc(g.escape.x+2.17*cos(a),.01,g.escape.z+2.17*sin(a),.13,.1,0x83ffff,6) end
 s:finish(mat)
end
local function landmarks(root,mat,g)
 local s=M.new(root,'Remnants');local roll=rng(12,17)
 local F=g.terrain
 if g.id==5 then
 -- Split hull lodged in the rock at the west port.
 s:loft(-139,-1.6,12,8,0x1d2c44,{{0,3.1,4.2},{4.1,3.4,3.7},{5.6,2.8,3.4,0,0,0x97432d},{5.9,2.9,3.4,0,0,0xff9955}},.35)
 for n=-2,2 do
  local z=12+n*1.23;local u=-138.2
  s:box(u,6.05,z,3.65,.34,1.15,0x4e6572)
  s:box(u+1.79,5.86,z,.27,1.55,1.19,0xdb834b)
  s:box(u+1.96,5.9,z,.15,.36,.81,0x7eefff)
 end
 s:box(-139,7.23,13,.33,3.8,.32,0x8099ab)
 s:face(Vector3(-139,9,13),Vector3(-142,8,13),Vector3(-139,7.45,13),nil,0xff713e)
 -- Cascades feed the moon pool beyond the northern cliff.
 for n=-3,3 do
  local x,z=-78+n*1.76,128-math.abs(n)*.48
  local h=7+.85*cos(n*2)
  s:loft(x,-1.61,z,7,0x233362,{{0,2.44},{h,1.82,1.76,0,0,0x455593},{h+.3,1.7,1.65,0,0,0x9975d2}},.3)
  for k=-2,2 do
   local u=x+k*.33;local v=z-1.95-.16*roll()
   local t=h-1.27
   s:face(Vector3(u,t,v),Vector3(u+.43,t,v),Vector3(u+.54,-1.58,v-1.08),Vector3(u-.13,-1.58,v-1.08),k%2==0 and 0x4fb9e2 or 0x65e7fe,1.26)
   s:disc(u,-1.55,v-1.21,.46+roll()*.42,roll()*.56,0xbaffff,7)
  end
 end
 -- Two broken tracks fan out from the landing stone.
 for _,sign in ipairs({-1,1}) do
  for i=1,12 do
   local x,z
   if sign==1 then x,z=1.65+i*1.25,-122+.43*i+.55*sin(i*.56)
   else x,z=-.28-.43*i-.049*i*i,-121.88+i*1.15 end
   if F.depth(x,z)>1.1 then
    local r=.43+roll()*.21
    s:loft(x,0,z,6,0x365064,{{0,r,r*.8},{.075,r*.87,r*.68,0,0,i%3==0 and 0x528884 or 0x416872}},roll())
    if i%3==1 then s:disc(x,.078,z,.126,.04,0x7cffe8,5) end
   end
  end
 end
 -- Spires can be seen from the adjoining trails and change with the biome.
 for _,v in ipairs(g.map.rooms) do if v[4] then
  local x,z=v[1],v[2];local c=palettes[biome(x,z)]
  for n=-2,2 do
   local u=x+n*2.8;local w=z+v[3]+2+roll()*3
   if x~=-78 and F.depth(u,w)<-1.8 then
    local h=5+roll()*6
    s:loft(u,-1.6,w,6,0x15243c,{{0,2.3},{h*.69,1.48,1.62,.2,0,0x254c5c},{h,1,1,0,0,c[6]}})
    mushroom(s,u,h-1.76,w,1.8+roll()*2,2+roll()*1.4,c,roll,true)
   end
  end
 end end
 else S.fixtures(s,g) end
 -- Purple crystal trails stop short of each cache.
 for _,b in ipairs(g.chests) do
  local path=F.route(b,b.mouth)
  if path then for n=4,#path-4,2 do
   local v=path[#path-n]
   if v then
    local x,z=v.x+.76*sin(n),v.z+.76*cos(n)
    for j=1,3 do
     local h=.14+roll()*.34
     s:loft(x+roll()*.43,0,z+roll()*.43,5,0x9b66d0,{{0,.095},{h*.63,.12,.12,0,0,0xe68aff},{h,.008,.008,.07,0,0xf4ceff}})
    end
   end
  end end
 end
 s:finish(mat)
end
local function spore(root,mat)
 local s=M.new(root,'Sunspore')
 for i=1,6 do
  local a=i*pi/3;local dx,dz=.42*cos(a),.42*sin(a)
  s:loft(dx*.56,0,dz*.56,5,0xff793b,{{-.49,.06},{-.13,.24,.22,dx*.4,dz*.4,0xffad38},{.18,.12,.13,dx,dz,0xffde62},{.33,.01,.01,dx*1.22,dz*1.22,0xfff58c}})
 end
 s:orb(0,.16,0,.36,.53,.36,0xffec81,8)
 return s:finish(mat)
end
-- Preload a two-chunk margin. A frame of normal movement may create only
-- one new chunk. A warp fills the new neighbourhood behind the travel screen.
function V.stream(w,g,loading)
 local p=g.p;local i,j=floor(p.x/size),floor(p.z/size)
 if w.chunkX~=i or w.chunkZ~=j then
  w.chunkX,w.chunkZ=i,j
  for k,v in pairs(w.chunks) do
   if abs(v.i-i)>3 or abs(v.j-j)>3 then v.node:Remove();w.chunks[k]=nil end
  end
  w.pending={}
  for x=i-2,i+2 do for z=j-2,j+2 do
   local k=x*100+z
   if not w.chunks[k] then
    local d=(p.x-(x+.5)*size)^2+(p.z-(z+.5)*size)^2
    table.insert(w.pending,{i=x,j=z,key=k,d=d})
   end
  end end
  table.sort(w.pending,function(a,b) return a.d>b.d end)
 end
 local n=#w.pending
 while #w.pending>0 do
  local v=table.remove(w.pending)
  v.node=buildChunk(w.scene,w.mat,w.ground,g,v.i,v.j)
  w.chunks[v.key]=v
  if not loading then break end
  if g.id==5 or #w.pending%2==0 then coroutine.yield(.17+.42*(1-#w.pending/n)) end
 end
end
function V.open(w,g)
 local scene,mat=w.scene,w.mat
 w.chunks={};w.chunkX=nil;w.ground=texture(g.map)
 V.stream(w,g,true)
 stations(scene,g,mat);coroutine.yield(.62)
 landmarks(scene,mat,g);coroutine.yield(.68)
 w.salvage={}
 for i,v in ipairs(g.stashes) do
  local node=A.device(scene,mat,'salvage')
  node.position=Vector3(v.x,0,v.z);node.enabled=false;w.salvage[i]=node
  if i%8==0 then coroutine.yield(.69+.03*i/#g.stashes) end
 end
 w.boxes={};w.cages={}
 for i,b in ipairs(g.chests) do
  local box=A.device(scene,mat,'cache');box.position=Vector3(b.x,0,b.z);w.boxes[i]=box
  if b.lock then
   local cage=M.new(box,'Prism')
   for n=1,8 do
    local a=n*pi/4;local u,v=1.42*cos(a),1.42*sin(a)
    cage:loft(u,0,v,5,0x4b315e,{{0,.19},{.38,.16,.16,0,0,0x873eaf},{1.39,.082,.082,0,0,0xea74ff},{2.04,.04,.04,-u*.63,-v*.63,0xffceff}})
   end
   w.cages[i]=cage:finish(mat)
   local plates=M.new(box,'Switches')
   for _,v in ipairs(b.lock.plates) do
    local u,t=v.x-b.x,v.z-b.z
    plates:disc(u,.01,t,1.52,.14,0x172335,8)
    plates:disc(u,.16,t,1.34,.06,0x885598,8)
    plates:disc(u,.23,t,1.15,.03,0x322145,8)
   end
   plates:finish(mat)
  elseif b.kind=='guard' or b.kind=='seal' then
   local lock=M.new(box,'Seal')
   local c=b.kind=='seal' and 0x73ffff or 0xff7341
   for n=1,4 do local a=n*pi/2
    lock:loft(cos(a),0,sin(a),5,0x59346e,{{0,.29},{.85,.22,.22,0,0,c},{1.6,.01,.01,0,0,0xffeed4}})
   end
   lock:finish(mat)
  end
 end
 for i=1,#g.keys do w.keys[i]=g.id==5 and spore(scene,mat) or A.key(scene,mat,false) end
end
function V.update(w,g)
 V.stream(w,g,false)
 Cabinets.update(w,g)
 for _,o in ipairs(g.incidents) do
  if not o.done and (o.x-g.p.x)^2+(o.z-g.p.z)^2<30^2 then
   if not o.node then
    local m=M.new(w.scene,'Signal');local c=o.def.color
    m:disc(0,0,0,1.59,.28,0x263c4d,8);m:disc(0,.28,0,1.38,.15,c,8)
    m:disc(0,.43,0,1.18,.16,0x162431,8)
    for i=1,4 do
     local a=i*pi/2
     m:box(cos(a)*1.26,.71,sin(a)*1.26,.27,1.28,.27,0x475972)
     m:box(cos(a)*1.26,1.42,sin(a)*1.26,.24,.24,.24,c)
    end
    m:loft(0,.78,0,6,c,{{0,.06},{.67,.57},{1.53,.02,.02,0,0,0xfceeff}})
    o.node=m:finish(w.mat);o.node.position=Vector3(o.x,0,o.z)
   end
   o.node.rotation=Quaternion(0,g.elapsed*24,0)
  elseif o.node then o.node:Remove();o.node=nil end
 end
 for _,v in ipairs(g.crates) do
  if v.seen and not v.got and (v.x-g.p.x)^2+(v.z-g.p.z)^2<28^2 then
   if not v.node then v.node=A.device(w.scene,w.mat,v.kind);v.node.position=Vector3(v.x,0,v.z) end
  elseif v.node then v.node:Remove();v.node=nil end
 end
 for i,v in ipairs(g.stashes) do w.salvage[i].enabled=v.seen and not v.got end
 for i,b in ipairs(g.chests) do
  w.boxes[i].enabled=b.found and not b.got
  if b.lock then w.cages[i].enabled=not b.lock.solved end
 end
end
return V
