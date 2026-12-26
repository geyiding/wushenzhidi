-- Hand-laid clearings and trails in metres. A single signed field is shared by
-- the shoreline mesh, movement, projectiles, route planner and survey map.
local F={}
local floor,abs,sqrt,min,max,sin,cos=math.floor,math.abs,math.sqrt,math.min,math.max,math.sin,math.cos
---@type table[]
local rooms={
 -- southern landing and the two banks of the estuary
 {0,-124,12,'落星渡口'}, {-31,-95,15}, {36,-103,17}, {-65,-121,12}, {72,-127,13},
 {-76,-68,21,'蓝萤洼地'}, {-119,-91,14}, {-136,-48,16}, {-88,-19,15},
 {-43,-39,12}, {3,-61,21,'苔石营地'}, {51,-52,15}, {98,-76,23,'赤伞台地'},
 {133,-103,13}, {146,-42,15}, {99,-18,17}, {51,0,12},
 -- the lagoon and northern ridges
 {0,8,24,'回声湖心'}, {-50,17,17}, {-129,14,19,'沉船沼泽'}, {-99,52,14},
 {-136,93,14}, {-78,101,21,'月瀑幽谷'}, {-40,69,12}, {-13,115,16},
 {35,91,15}, {81,118,21,'琥珀花海'}, {128,80,15}, {106,41,19,'孢雾高地'},
 {55,46,15}, {3,59,12}, {151,10,12}
}
-- Each stroke starts at a room. Intermediate coordinates bend around water,
-- join other paths, or form a hidden cul-de-sac. Width is the half width.
---@type table[]
local trails={
 {8,1,{-11,-108},2,{-51,-87},6,{-87,-48},9,{-77,0},19},
 {6,2,{-47,-114},4,{-87,-113},7,{-124,-68},8,{-121,-21},20},
 {9,6,{-101,-78},7}, {5,8,{-105,-51},9,{-110,2},20},
 {6,2,{-27,-71},11,{28,-68},12,{77,-48},13,14},
 {9,1,{19,-117},3,{59,-92},13,{119,-58},15,{126,-29},16},
 {5,3,{40,-124},5,{96,-119},14}, {7,3,{30,-77},12,{46,-21},17},
 {7,6,{-60,-47},10,{-20,-53},11}, {5,10,{-55,-14},19},
 {8,13,{90,-52},16,{73,-6},17,30}, {5,15,{141,-13},32,{131,32},29},
 {6,11,{-10,-35},{-6,-16},18}, {5,19,{-24,8},18,17},
 {5,18,{10,31},31}, {7,19,{-68,45},24,{-18,61},31,{26,60},30,{77,36},29},
 {8,20,{-113,29},21,{-92,75},23,{-58,86},24},
 {5,20,{-143,48},22,{-110,107},23}, {4.5,21,{-119,70},22},
 {6,23,{-51,118},25,{16,111},26,27},
 {5,24,{-29,94},25}, {6,31,{6,79},26,{43,64},30},
 {8,30,{77,72},27,{111,105},28,{131,53},29},
 {6,16,{111,12},29,{90,65},{96,89},27},
 -- box trails, ordered to match the survey log
 {4,20,{-153,25},{-164,50},{-157,65}},
 {4,4,{-83,-139},{-111,-143}},
 {4.5,5,{73,-150},{48,-155}},
 {4,15,{164,-48},{174,-24}},
 {4,23,{-99,126},{-121,143}},
 {4.5,25,{-6,141},{22,150}},
 {4,28,{154,100},{166,125}},
 {4,9,{-75,-37},{-57,-29}}
}
-- Stable order also defines the saved discovery bits.
local secrets={
 {-157,65,'沉船航志','archive'}, {-111,-143,'蓝萤行囊','supply'},
 {48,-155,'渡口封匣','seal'}, {174,-24,'赤伞矿脉','guard'},
 {-121,143,'月瀑封匣','seal'}, {22,150,'花粉样本','supply'},
 {166,125,'蜂王宝库','guard'}, {-57,-29,'树洞遗物','supply'}
}
local pillars={
 {-6,-119,2.2},{9,-127,2.4},{-28,-88,3},{-36,-100,2.4},{32,-111,3.2},{43,-100,2.7},
 {-68,-61,3.3},{-87,-70,4},{-72,-80,2.5},{-117,-84,2.8},{-144,-47,3.5},{-89,-27,2.7},
 {-49,-37,2.6},{-5,-66,4},{9,-52,3.2},{53,-60,3.6},{85,-77,3},{108,-69,4.4},{95,-89,2.6},
 {133,-96,2.6},{151,-39,3},{103,-26,3},{93,-11,3.5},{55,6,2.4},
 {-12,13,4.2},{10,17,4.8},{7,-5,3},{-54,25,3.5},{-43,13,2.8},{-139,12,3.7},{-122,21,3},
 {-106,49,3.1},{-133,100,2.8},{-68,104,3.5},{-89,96,3.2},{-78,88,2.4},
 {-18,120,2.8},{42,89,2.7},{76,108,3.2},{91,121,4.1},{126,87,2.6},{112,49,3.1},
 {96,40,3.8},{58,39,2.8},{0,65,2.2},{152,4,2.4},{-65,-128,2.4},{74,-120,2.7}
}
local pools={
 {-46,-112,2.6},{-83,-59,3.1},{-63,-72,3.5},{-126,-50,3.1},{-47,-45,2.6},
 {8,-69,3.4},{-5,-53,2.8},{-129,5,3.8},{-121,12,2.7},{-104,59,3.2},
 {-82,109,3.1},{-38,75,2.9},{-9,0,3.2},{-3,21,3.3},{16,5,2.9},
 {47,-45,3.4},{101,-84,3},{90,-68,4.1},{106,-16,2.9},{148,-50,2.7},
 {110,32,4.1},{99,49,3.9},{116,43,3.1},{60,51,3.2},{71,121,3.8},{86,111,2.6}
}
function F.describe(m)
 m.forest=true;m.X=190;m.Z=170;m.start=rooms[1];m.exit=rooms[11];m.cache=secrets[1]
 m.keys={rooms[6],rooms[13],rooms[18],rooms[23],rooms[27]}
 m.pillars=pillars;m.hazards=pools;m.guards={};m.rooms=rooms;m.secrets=secrets
 m.stations={{0,-124,'渡口'},{-126,14,'沉船'},{104,38,'高地'},{-12,112,'北岭'},{1,3,'湖心'}}
end
local stride=256
local function index(i,j) return (j+100)*stride+i+110 end
local function coords(k) return k%stride-110,k//stride-100 end
F.index=index
F.coords=coords
local field
local function carve(x,z,u,v,r)
 local dx,dz=u-x,v-z;local d=max(.01,dx*dx+dz*dz)
 for j=floor((min(z,v)-r-8)/2),floor((max(z,v)+r+8)/2) do
  for i=floor((min(x,u)-r-8)/2),floor((max(x,u)+r+8)/2) do
   local a,b=2*i-x,2*j-z;local f=min(1,max(0,(a*dx+b*dz)/d))
   local k=index(i,j);field[k]=max(field[k] or -9,r-sqrt((a-dx*f)^2+(b-dz*f)^2))
  end
 end
end
local nav={}
local function prepare()
 if field then return end
 field={}
 for _,v in ipairs(rooms) do carve(v[1],v[2],v[1],v[2],v[3]) end
 for _,v in ipairs(secrets) do carve(v[1],v[2],v[1],v[2],9) end
 for _,t in ipairs(trails) do
  local p=rooms[t[2]]
  for i=3,#t do local q=type(t[i])=='table' and t[i] or rooms[t[i]];carve(p[1],p[2],q[1],q[2],t[1]);p=q end
 end
 for k,d in pairs(field) do
  local i,j=coords(k)
  local ripple=sin(i*.51+j*.24)+.76*sin(j*.73-i*.17)+.49*cos(i*1.33+j*1.55)
  field[k]=d+ripple*min(.91,max(.48,(5-d)*.13))
 end
 for _,v in ipairs(pillars) do
  for i=floor(v[1]/2)-5,floor(v[1]/2)+5 do for j=floor(v[2]/2)-5,floor(v[2]/2)+5 do
   local k=index(i,j);field[k]=min(field[k] or -9,sqrt((2*i-v[1])^2+(2*j-v[2])^2)-v[3])
  end end
 end
 for k,d in pairs(field) do if d>1.12 then nav[k]=d<2.1 and 1.6 or 1 end end
 for _,v in ipairs(pools) do
  for i=floor(v[1]/2)-3,floor(v[1]/2)+3 do for j=floor(v[2]/2)-3,floor(v[2]/2)+3 do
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
-- A* is run when a route changes, never once per enemy or per frame.
function F.route(a,b)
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
local function near(a,b,r) return (a.x-b.x)^2+(a.z-b.z)^2<r*r end
local function survey(g)
 local p=g.p;local u,v=floor(p.x/2+.5),floor(p.z/2+.5);local k=index(u,v)
 if k==g.cell then return end
 g.cell=k
 for i=u-10,u+10 do for j=v-10,v+10 do
  if (i-u)^2+(j-v)^2<=100 and F.sample(i,j)>0 then g.seen[index(i,j)]=true end
 end end
 local nearest,dd=nil,math.huge
 for _,room in ipairs(rooms) do if room[4] then
  local d=(p.x-room[1])^2+(p.z-room[2])^2
  if d<dd then nearest=room[4];dd=d end
 end end
 g.area=nearest
end
function F.begin(g,s)
 prepare()
 g.seen={};g.stations={};g.chests={};g.packs={};g.opened=0;g.mask=0;g.earned=0;g.alloy=0
 g.known=s.forestMask or 0
 for i,v in ipairs(g.map.stations) do g.stations[i]={x=v[1],z=v[2],name=v[3],active=i==1} end
 for i,v in ipairs(secrets) do
  local box={x=v[1],z=v[2],name=v[3],kind=v[4],known=g.known&(1<<(i-1))~=0}
  local mouth=rooms[trails[#trails-#secrets+i][2]]
  box.mouth={x=mouth[1],z=mouth[2]}
  g.chests[i]=box
 end
 g.cache=g.chests[1]
 for i,v in ipairs(rooms) do if i~=1 and i~=11 and i~=25 then
  g.packs[#g.packs+1]={x=v[1],z=v[2],size=v[3]>=19 and 4 or i%2+2}
 end end
 for _,box in ipairs(g.chests) do
  if box.kind=='guard' then g.packs[#g.packs+1]={x=box.x,z=box.z,size=3,box=box} end
 end
 survey(g)
end
function F.encounters(g,spawn)
 local p=g.p
 for _,pack in ipairs(g.packs) do
  if not pack.awake and near(p,pack,25) then
   pack.awake=true
   for i=1,pack.size do
    local a=i*2.4+pack.z;local x,z=pack.x+cos(a)*4,pack.z+sin(a)*4
    if F.depth(x,z)<1.3 then x,z=pack.x,pack.z end
    local v=spawn(g,x,z,i==1 and 'gunner' or 'drone')
    if pack.box then v.guard=pack.box;v.hp=math.ceil(v.hp*1.6);v.max=v.hp end
   end
  end
 end
end
function F.explore(g,fired,notice,sound,emit)
 survey(g)
 local p=g.p;g.prompt=nil
 if g.pin and near(p,g.pin,2.3) then g.pin=nil;g.path=nil;notice(g,'已到达标记位置') end
 for _,v in ipairs(g.stations) do
  if not v.active and near(p,v,4) then
   v.active=true;sound(g,'objective');notice(g,v.name..'已点亮，打开地图可传送')
   emit(g,'ring',v.x,v.z,.58,{size=4})
  end
 end
 for i,b in ipairs(g.chests) do if not b.got then
  if not b.found and near(p,b,13) and F.clear(p,b) then b.found=true;sound(g,'pickup') end
  if b.found and near(p,b,3.6) then
   local locked=false
   if b.kind=='guard' then
    for _,e in ipairs(g.foes) do if e.guard==b then locked=true;break end end
   end
   if locked then g.prompt='击败守卫，解除封锁'
   elseif b.kind=='seal' and not fired then g.prompt=g.pulse>0 and '等待脉冲冷却' or '施放脉冲，震开封匣'
   elseif not near(p,b,1.9) and b.kind~='seal' then g.prompt='靠近打开'..b.name
   else
    b.got=true;g.mask=g.mask|(1<<(i-1));g.opened=g.opened+1
    local coins,metal=35,1
    if b.kind=='guard' then coins,metal=90,3 elseif b.kind=='seal' then coins,metal=60,2 elseif i==1 then coins,metal=70,2 end
    g.earned=g.earned+coins;g.alloy=g.alloy+metal
    p.hp=min(g.stats.hp,p.hp+30);p.shield=p.maxShield
    sound(g,'crate_open');emit(g,'ring',b.x,b.z,.6,{size=4.5})
    notice(g,b.name..'  +'..coins..'信用点  +'..metal..'合金')
   end
  end
 end end
end
function F.travel(g,i)
 local v=g.stations[i];if not v or not v.active then return false,'尚未点亮' end
 if near(g.p,v,4) then return false,'已在此处' end
 for _,e in ipairs(g.foes) do if near(e,g.p,13) then return false,'附近有敌人，暂时无法传送' end end
 g.p.x,g.p.z=v.x,v.z;g.p.immune=1.5;g.burst=0;g.bolts={};g.fx={};g.exitTime=0;g.target=nil
 g.path=nil;g.prompt=nil;g.message=0;survey(g)
 return true
end
function F.guide(g,goal)
 if not g.path or goal~=g.destination or g.replan<g.elapsed or
    (g.path[#g.path] and not near(g.p,g.path[#g.path],24)) then
  g.path=F.route(g.p,goal);g.destination=goal;g.replan=g.elapsed+1.2
 end
 return F.waypoint(g.p,g.path) or goal
end
return F
