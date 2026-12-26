local Packs=require('game.Encounters')
local T=require('game.Treasure')
local Terrain=require('game.Terrain')
local Lock=require('game.Locks')
local F={}
local floor,min,sin,cos=math.floor,math.min,math.sin,math.cos
local function near(a,b,r) return (a.x-b.x)^2+(a.z-b.z)^2<r*r end
local function survey(g)
 local index=g.terrain.index
 local p=g.p;local u,v=floor(p.x/2+.5),floor(p.z/2+.5);local k=index(u,v)
 if k==g.cell then return end
 g.cell=k
 for i=u-10,u+10 do for j=v-10,v+10 do
  if (i-u)^2+(j-v)^2<=100 and g.terrain.sample(i,j)>0 then g.seen[index(i,j)]=true end
 end end
 local nearest,dd=nil,math.huge
 for _,room in ipairs(g.map.rooms) do if room[4] then
  local d=(p.x-room[1])^2+(p.z-room[2])^2
  if d<dd then nearest=room[4];dd=d end
 end end
 g.area=nearest
end
function F.begin(g,s)
 local rooms,trails,secrets=g.map.rooms,g.map.trails,g.map.secrets
 g.terrain=Terrain(g.map)
 g.seen={};g.stations={};g.chests={};g.packs={};g.opened=0;g.mask=0;g.earned=0;g.alloy=0
 g.known=s[g.map.maskKey] or 0
 T.begin(g)
 for i,v in ipairs(g.map.stations) do g.stations[i]={x=v[1],z=v[2],name=v[3],active=i==1} end
 for i,v in ipairs(secrets) do
  local box={x=v[1],z=v[2],name=v[3],kind=v[4],known=g.known&(1<<(i-1))~=0}
  local mouth=rooms[trails[#trails-#secrets+i][2]]
  box.mouth={x=mouth[1],z=mouth[2]}
  Lock.init(box,g.id)
  g.chests[i]=box
 end
 g.cache=g.chests[1]
 for i,v in ipairs(rooms) do if i~=1 and v~=g.map.exit and v~=g.map.center and not (g.id==5 and i==25) then
  g.packs[#g.packs+1]={x=v[1],z=v[2]}
 end end
 for _,box in ipairs(g.chests) do
  if box.kind=='guard' then g.packs[#g.packs+1]={x=box.x,z=box.z,box=box} end
 end
 Packs.assign(g)
 survey(g)
end
function F.encounters(g,spawn)
 local p=g.p
 for _,pack in ipairs(g.packs) do
  if not pack.awake and near(p,pack,25) then
   Packs.wake(g,pack,spawn)
  end
 end
end
function F.explore(g,fired,notice,sound,emit)
 survey(g)
 local p=g.p;g.prompt=nil;g.puzzle=nil
 if g.pin and near(p,g.pin,2.3) then g.pin=nil;g.path=nil;notice(g,'已到达标记位置') end
 for _,v in ipairs(g.stations) do
  if not v.active and near(p,v,4) then
   v.active=true;sound(g,'signal');notice(g,v.name..'已点亮，打开地图可传送')
   emit(g,'ring',v.x,v.z,.58,{size=4})
  end
 end
 for i,b in ipairs(g.chests) do if not b.got then
  if not b.found and near(p,b,13) and g.terrain.clear(p,b) then b.found=true;sound(g,'ui') end
  if b.found and b.lock and not b.lock.solved then
   Lock.step(g,b,notice,sound,emit)
  elseif b.found and near(p,b,3.6) then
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
    if b.lock then coins,metal=75,2 end
    if b.kind=='guard' then coins,metal=90,3 elseif b.kind=='seal' then coins,metal=60,2 elseif i==1 then coins,metal=70,2 end
    g.earned=g.earned+coins;g.alloy=g.alloy+metal
    p.hp=min(g.stats.hp,p.hp+30);p.shield=p.maxShield
    sound(g,'chest');emit(g,'ring',b.x,b.z,.6,{size=4.5})
    if b.kind=='guard' then
     require('game.Supplies').open(g,{kind='elite'})
     g.kit.lastUntil=g.elapsed+5.5
    end
    require('game.Director').raise(g,b.kind=='guard' and 3 or 2)
    T.take(g,b.lock and 'puzzle' or b.kind=='guard' and 'guard' or 'cache')
    notice(g,b.name..'  +'..coins..'信用点  +'..metal..'合金')
   end
  end
 end end
end
function F.travel(g,i)
 if g.boarding then return false,'撤离中，离开石台后可传送' end
 if g.timer then return false,'核心过热，无法传送' end
 local v=g.stations[i];if not v or not v.active then return false,'尚未点亮' end
 if near(g.p,v,4) then return false,'已在此处' end
 for _,e in ipairs(g.foes) do if e.kind~='courier' and near(e,g.p,13) then return false,'附近有敌人，暂时无法传送' end end
 g.p.x,g.p.z=v.x,v.z;g.p.immune=1.5;g.burst=0;g.bolts={};g.fx={};g.focus=nil;g.slow=0;g.fields={};g.bombs={};g.exitTime=0;g.target=nil
 g.path=nil;g.prompt=nil;g.puzzle=nil;g.searching=nil;g.supplying=nil;g.lastCrate=nil;g.message=0;g.cold=0;survey(g)
 return true
end
function F.guide(g,goal)
 if near(g.p,goal,12) and g.terrain.clear(g.p,goal,.42,true) then g.path=nil;return goal end
 if not g.path or goal~=g.destination or g.replan<g.elapsed or
    (g.path[#g.path] and not near(g.p,g.path[#g.path],24)) then
  g.path=g.terrain.route(g.p,goal);g.destination=goal;g.replan=g.elapsed+1.2
 end
 return g.terrain.waypoint(g.p,g.path) or goal
end
return F
