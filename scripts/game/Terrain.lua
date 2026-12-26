-- Hand-laid clearings and trails in metres. A single signed field is shared by
-- the shoreline mesh, movement, projectiles, route planner and survey map.
local floor,abs,sqrt,min,max,sin,cos=math.floor,math.abs,math.sqrt,math.min,math.max,math.sin,math.cos
-- Each expedition keeps its own field. Unloading the run releases the grid.
return function(map)
local rooms,trails,secrets,pillars,pools=map.rooms,map.trails,map.secrets,map.pillars,map.hazards
local F={}
local stride=256
local function index(i,j) return (j+100)*stride+i+110 end
local function coords(k) return k%stride-110,k//stride-100 end
F.index=index
F.coords=coords
local field
local function carve(x,z,u,v,r)
 local dx,dz=u-x,v-z;local d=max(.01,dx*dx+dz*dz)
 local lo,hi=floor((min(x,u)-r-8)/2),floor((max(x,u)+r+8)/2)
 -- Rooms are circles. Keep their hot loop free of segment projection,
 -- exponentiation, per-cell hash calculations and min/max calls.
 for j=floor((min(z,v)-r-8)/2),floor((max(z,v)+r+8)/2) do
  local k=index(lo,j);local b=2*j-z
  if dx==0 and dz==0 then
   local bb=b*b
   for i=lo,hi do
    local a=2*i-x;local h=r-sqrt(a*a+bb)
    if h>(field[k] or -9) then field[k]=h elseif not field[k] then field[k]=-9 end
    k=k+1
   end
  else
   local dot=b*dz
   for i=lo,hi do
    local a=2*i-x;local t=(a*dx+dot)/d
    if t<0 then t=0 elseif t>1 then t=1 end
    local ax,az=a-dx*t,b-dz*t;local h=r-sqrt(ax*ax+az*az)
    if h>(field[k] or -9) then field[k]=h elseif not field[k] then field[k]=-9 end
    k=k+1
   end
  end
 end
end
local nav={}
local function prepare()
 field={}
 for _,v in ipairs(rooms) do carve(v[1],v[2],v[1],v[2],v[3]) end
 for _,v in ipairs(secrets) do carve(v[1],v[2],v[1],v[2],10) end
 for _,t in ipairs(trails) do
  local p=rooms[t[2]]
  for i=3,#t do local q=type(t[i])=='table' and t[i] or rooms[t[i]];carve(p[1],p[2],q[1],q[2],t[1]);p=q end
 end
 for k,d in pairs(field) do
  local i,j=coords(k)
  local ripple=sin(i*.51+j*.24)+.76*sin(j*.73-i*.17)+.49*cos(i*1.33+j*1.55)
  local roughness=map.region>=4 and .12 or map.id==6 and .28 or min(.91,max(.48,(5-d)*.13))
  field[k]=d+ripple*roughness
 end
 for _,v in ipairs(pillars) do
  for i=floor(v[1]/2)-5,floor(v[1]/2)+5 do for j=floor(v[2]/2)-5,floor(v[2]/2)+5 do
   local k=index(i,j);field[k]=min(field[k] or -9,sqrt((2*i-v[1])^2+(2*j-v[2])^2)-v[3])
  end end
 end
 for k,d in pairs(field) do if d>1.12 then nav[k]=d<2.1 and 1.6 or 1 end end
 for _,v in ipairs(pools) do
  local span=math.ceil(v[3]/2)+1
  for i=floor(v[1]/2)-span,floor(v[1]/2)+span do for j=floor(v[2]/2)-span,floor(v[2]/2)+span do
   local k=index(i,j);if nav[k] and (2*i-v[1])^2+(2*j-v[2])^2<(v[3]+1.4)^2 then nav[k]=12 end
  end end
 end
end
function F.sample(i,j) return field[index(i,j)] or -9 end
function F.depth(x,z)
 local i,j=floor(x/2),floor(z/2);local a,b=x/2-i,z/2-j;local k=index(i,j)
 local h=field[k] or -9;local t=field[k+stride+1] or -9
 if a>b then return h*(1-a)+(field[k+1] or -9)*(a-b)+t*b end
 return h*(1-b)+(field[k+stride] or -9)*(b-a)+t*a
end
function F.move(p,dx,dz,r)
 local n=max(1,math.ceil(sqrt(dx*dx+dz*dz)/.32))
 dx,dz=dx/n,dz/n
 for _=1,n do
  local x,z=p.x+dx,p.z+dz
  if F.depth(x,z)<r then
   local a=F.depth(x+.16,z)-F.depth(x-.16,z);local b=F.depth(x,z+.16)-F.depth(x,z-.16)
   local dot=min(0,dx*a+dz*b)/max(.00001,a*a+b*b)
   x,z=x-a*dot+a*.025,z-b*dot+b*.025
  end
  if F.depth(x,z)>=r then p.x,p.z=x,z end
 end
end
function F.clear(a,b,r,safe)
 local x,z=b.x-a.x,b.z-a.z;local n=math.ceil(sqrt(x*x+z*z)*1.6)
 for i=1,n do
  local u,v=a.x+x*i/n,a.z+z*i/n
  if F.depth(u,v)<(r or .05) then return false end
  if safe and (nav[index(floor(u/2+.5),floor(v/2+.5))] or 0)>5 then return false end
 end
 return true
end
local function snap(p)
 local i,j=floor(p.x/2+.5),floor(p.z/2+.5)
 local best,dd=nil,math.huge
 for u=i-2,i+2 do for v=j-2,j+2 do
  local k=index(u,v);local d=(p.x-2*u)^2+(p.z-2*v)^2
  if nav[k] and d<dd and F.clear(p,{x=u*2,z=v*2},.28) then best=k;dd=d end
 end end
 return best
end
local dirs={1,-1,stride,-stride,stride+1,stride-1,1-stride,-stride-1}
-- Optional expansion limit bounds local enemy detours. Player routes use the full map.
function F.route(a,b,limit)
 local start,goal=snap(a),snap(b);if not start or not goal then return end
 local gx,gz=coords(goal);local cost,prev,done={[start]=0},{},{}
 local heap={}
 local function push(k,rank)
  local i=#heap+1
  while i>1 and heap[i//2][2]>rank do heap[i]=heap[i//2];i=i//2 end
  heap[i]={k,rank}
 end
 push(start,0)
 while #heap>0 do
  local k=heap[1][1];local last=table.remove(heap)
  if #heap>0 then
   local i=1
   while i*2<=#heap do
    local j=i*2;if heap[j+1] and heap[j+1][2]<heap[j][2] then j=j+1 end
    if heap[j][2]>=last[2] then break end
    heap[i]=heap[j];i=j
   end
   heap[i]=last
  end
  if k==goal then
   local path={{x=b.x,z=b.z}}
   while k and k~=start do local u,v=coords(k);path[#path+1]={x=u*2,z=v*2};k=prev[k] end
   return path
  end
  if not done[k] then
   if limit then limit=limit-1;if limit<0 then return end end
   done[k]=true
   for i,step in ipairs(dirs) do
    local n=k+step
    if nav[n] and not done[n] then
     local d=cost[k]+nav[n]*(i>4 and 1.4143 or 1)
     if not cost[n] or cost[n]>d then
      local x,z=coords(n);local dx,dz=abs(x-gx),abs(z-gz)
      if i<=4 or F.depth(2*x-(step%stride==1 and 1 or -1),2*z-(step>0 and 1 or -1))>.65 then
       prev[n]=k;cost[n]=d;push(n,d+max(dx,dz)+.4142*min(dx,dz))
      end
     end
    end
   end
  end
 end
end
function F.waypoint(p,path)
 if not path then return end
 local n=#path
 for i=max(1,n-9),n-1 do
  local v=path[i]
  if F.clear(p,v,.62,true) or (i==n-1 and (p.x-path[n].x)^2+(p.z-path[n].z)^2<1.4) then
   for j=n,i+1,-1 do path[j]=nil end
   break
  end
 end
 return path[#path]
end
prepare()
return F
end
