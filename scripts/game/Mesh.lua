-- Faceted, vertex-painted geometry. Models are assembled in local coordinates,
-- then committed together so a complete rigid part uses one drawable.
local M={}; M.__index=M
local pi,sin,cos=math.pi,math.sin,math.cos
local paint={}
local function rgb(hex,factor)
 local k=hex*256+math.floor(factor*100);if paint[k] then return paint[k] end
 local c=Color(math.min(1,math.floor(hex/65536)%256/255*factor),math.min(1,math.floor(hex/256)%256/255*factor),math.min(1,hex%256/255*factor),1)
 paint[k]=c;return c
end
function M.new(root,name)
 local n=root:CreateChild(name);local geo=n:CreateComponent('CustomGeometry');geo:BeginGeometry(0,TRIANGLE_LIST)
 return setmetatable({node=n,g=geo},M)
end
function M:face(a,b,c,d,col,shade)
 local g=self.g;local tint=rgb(col,shade or 1)
 local normal=(c-a):CrossProduct(b-a):Normalized()
 if not d or normal:Length()<.1 then normal=Vector3(0,1,0) end
 local function v(p) g:DefineVertex(p);g:DefineColor(tint);g:DefineNormal(normal);g:DefineTexCoord(Vector2(0,0)) end
 v(a);v(b);v(c);if d then v(a);v(c);v(d) end
end
-- Loft sections: height, half-width, half-depth, centre shift X/Z, paint, optional light.
function M:loft(x,y,z,n,col,sections,turn,box)
 local last
 for j,s in ipairs(sections) do
  local ring={};local u=s[2];local v=s[3] or u
  for i=1,n do
   local a=2*pi*(i-1)/n+(turn or 0);local dx,dz=sin(a),cos(a)
   if box then local k=math.max(math.abs(dx),math.abs(dz));dx=dx/k;dz=dz/k end
   ring[i]=Vector3(x+(s[4] or 0)+u*dx,y+s[1],z+(s[5] or 0)+v*dz)
  end
  if last then
   for i=1,n do
    local t=i%n+1;local a=2*pi*(i-.5)/n+(turn or 0)
    local k=s[7] or (.80-.16*sin(a)+.10*cos(a))
    self:face(last[i],ring[i],ring[t],last[t],s[6] or col,k)
   end
  end
  if j==1 or j==#sections then
   for i=2,n-1 do self:face(ring[1],ring[i],ring[i+1],nil,s[6] or col,j==1 and .52 or 1.13) end
  end
  last=ring
 end
end
function M:box(x,y,z,w,h,d,c,bevel)
 local u,v=w/2,d/2;local b=bevel or math.min(w,h,d)*.13
 self:loft(x,y-h/2,z,4,c,{{0,u,v},{h-b,u,v},{h,u-b,v-b,0,0,c,1.05}},pi/4,true)
end
function M:orb(x,y,z,w,h,d,col,n)
 local s={};for i=0,6 do local t=pi*(i/6-.5);s[i+1]={sin(t)*h,w*cos(t),d*cos(t),0,0,col,i==6 and 1.2 or i==5 and 1.07 or i<3 and .56 or nil} end
 self:loft(x,y,z,n or 10,col,s)
end
function M:disc(x,y,z,r,h,c,n)
 self:loft(x,y,z,n or 12,c,{{0,r},{h,r}})
end
function M:finish(mat,shadows)
 self.g:Commit();self.g:SetMaterial(0,mat);self.g.castShadows=shadows~=false;return self.node
end
function M.material()
 local m=Material:new();m:SetTechnique(0,cache:GetResource('Technique','Techniques/DiffVCol.xml'))
 m:SetShaderParameter('MatDiffColor',Variant(Color(1,1,1,1)));m.cullMode=CULL_NONE;m.shadowCullMode=CULL_NONE;m:SetTexture(TU_DIFFUSE,cache:GetResource('Texture2D','art/white.png'));m:SetShaderParameter('MatDiffColor',Variant(Color(1.27,1.23,1.25,1)));return m
end
function M.floor(root,file)
 local m=Material:new();m:SetTechnique(0,cache:GetResource('Technique','Techniques/Diff.xml'));m.cullMode=CULL_NONE
 m:SetTexture(TU_DIFFUSE,cache:GetResource('Texture2D','art/'..file..'.jpg'));m:SetShaderParameter('MatDiffColor',Variant(file=='amber' and Color(1.24,.91,.72,1) or Color(1.14,1.21,1.31,1)))
 local size=file=='amber' and 56 or 86;local repeatSize=size/(file=='amber' and 48 or 64)
 local obj=M.new(root,'Ground');local g=obj.g
 for _,q in ipairs({{0,0},{1,1},{0,1},{0,0},{1,0},{1,1}}) do
  g:DefineVertex(Vector3((q[1]-.5)*size,0,(.5-q[2])*size));g:DefineNormal(Vector3(0,1,0));g:DefineTexCoord(Vector2(q[1]*repeatSize-(repeatSize-1)/2,q[2]*repeatSize-(repeatSize-1)/2))
 end
 obj:finish(m,false)
end
return M
