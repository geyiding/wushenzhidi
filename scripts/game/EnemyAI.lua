-- Enemies commit to a visible plan before impact. The HUD consumes the
-- same clipped segments and impact centres as the damage checks.
local AI={blastRadius=3.85, fuse=.86}
local abs,sqrt,min,max,sin,cos,pi=math.abs,math.sqrt,math.min,math.max,math.sin,math.cos,math.pi
AI.roles={
 mite={name='裂齿虫',hp=18,speed=4.25},
 shell={name='铁壳卫',hp=135,speed=1.78},
 brute={name='撼地兽',hp=680,speed=2.05},
 volatile={name='熔爆虫',hp=74,speed=3.28},
 splitter={name='裂殖囊',hp=174,speed=2.52},
 ward={name='护盾塔',hp=143,speed=0},
 drone={name='猎袭蜂',hp=83,speed=3.65},
 gunner={name='游击枪手',hp=145,speed=2.38},
 ram={name='破阵犀',hp=208,speed=2.28},
 sniper={name='瞭望者',hp=115,speed=1.87},
 mortar={name='投弹蛛',hp=153,speed=1.7},
 medic={name='修复机',hp=102,speed=2.68},
 courier={name='拾荒机',hp=133,speed=3.95},
 titan={name='巨像',hp=1750,speed=1.65},
 convoy={name='押运机',hp=1350},relay={name='屏障机',hp=370},hive={name='巢柱',hp=510}
}
local function unit(x,z)
 local d=sqrt(x*x+z*z)
 if d<.0001 then return 0,0,0 end
 return x/d,z/d,d
end
local function d2(a,b) return (a.x-b.x)^2+(a.z-b.z)^2 end
local function sign(v) return v.id%2==0 and 1 or -1 end
function AI.mobile(v) return v.kind~='titan' and (AI.roles[v.kind].speed or 0)>0 end
function AI.spawn(g,x,z,kind)
 local spec=AI.roles[kind]
 local hp=math.floor(spec.hp*(1+(g.map.region-1)*.25)*(g.difficulty and g.difficulty.hp or 1)*(1+.18*math.min(15,(g.depth or 1)-1)))
 g.serial=g.serial+1
 local v={id=g.serial,kind=kind,x=x,z=z,home={x=x,z=z},hp=hp,max=hp,face=pi,
  flash=0,stun=0,cd=kind=='titan' and .9 or .22+g.serial%4*.16}
 if kind=='mite' then v.hp=16+2*g.map.region;v.max=v.hp end
 if kind=='shell' then v.plating=155+25*g.map.region;v.fullPlate=v.plating end
 g.foes[#g.foes+1]=v
 return v
end
function AI.cancel(v)
 v.bite=nil;v.warn=nil;v.mark=nil;v.lines=nil;v.healing=nil;v.cast=nil;v.rushing=nil;v.salvo=nil
end
function AI.interrupt(v,time)
 AI.cancel(v);v.stun=max(time,v.stun);v.cd=max(v.cd,.54)
end
function AI.armored(v,p)
 if v.kind~='ram' or v.stun>0 or v.exposed or v.rushing then return false end
 local x,z=unit(p.x-v.x,p.z-v.z)
 return x*sin(v.face)+z*cos(v.face)>.48
end

-- A ward never shields another ward, swarm, mission target or boss.
-- Resolve links before gunfire. A dead or stunned source stops protecting immediately.
function AI.links(g)
 local towers=g.towers or {};g.towers=towers
 for i=#towers,1,-1 do towers[i]=nil end
 for _,v in ipairs(g.foes) do
  v.protector=nil
  if v.kind=='ward' and v.hp>0 and v.stun<=0 and d2(g.p,v)<20^2 then towers[#towers+1]=v end
 end
 if #towers==0 then return end
 for _,v in ipairs(g.foes) do
  if v.hp>0 and v.kind~='courier' and v.kind~='mite' and AI.mobile(v) then
   for _,tower in ipairs(towers) do
    if d2(v,tower)<7.5^2 and g.terrain.clear(v,tower) then v.protector=tower;break end
   end
  end
 end
end
function AI.shielded(v)
 local t=v.protector
 return t and t.hp>0 and t.stun<=0 and d2(v,t)<7.5^2
end
local function move(g,v,x,z,amount)
 local a,b=unit(x,z)
 if v.chill then amount=amount*(v.kind=='titan' and .81 or .48) end
 g.terrain.move(v,a*amount,b*amount,v.kind=='titan' and .91 or v.kind=='mite' and .24 or .39)
end
-- Only nearby blocked actors request a detour. At most one short search
-- every 0.12 seconds across the entire encounter.
local function approach(g,v,to,amount)
 local f=g.terrain;local target=to
 if f.clear(v,to,.55) then v.detour=nil
 else
  if g.elapsed>=(v.think or 0) and g.elapsed>=(g.pathBudget or 0) then
   g.pathBudget=g.elapsed+.12;v.think=g.elapsed+.72
   v.detour=f.route(v,to,100)
   if v.detour and #v.detour>16 then v.detour=nil end
  end
  target=f.waypoint(v,v.detour)
  if not target then
   local x,z=unit(to.x-v.x,to.z-v.z)
   move(g,v,x-z*sign(v),z+x*sign(v),amount);return
  end
 end
 move(g,v,target.x-v.x,target.z-v.z,amount)
end
local function trace(g,v,dx,dz,range,radius)
 local length=0
 for i=1,math.ceil(range*5) do
  local k=min(i*.2,range)
  if g.terrain.depth(v.x+dx*k,v.z+dz*k)<radius then break end
  length=k
 end
 return {x=v.x,z=v.z,u=v.x+dx*length,w=v.z+dz*length,length=length}
end
local function crosses(p,line,width)
 local dx,dz=line.u-line.x,line.w-line.z
 local px,pz=p.x-line.x,p.z-line.z
 local t=max(0,min(1,(px*dx+pz*dz)/max(.00001,dx*dx+dz*dz)))
 return (px-t*dx)^2+(pz-t*dz)^2<=width^2
end
local function begin(v,cast,t)
 if cast=='detonate' then v.defused=nil end
 v.cast=cast;v.windup=t;v.warn=t;v.salvo=nil
end
local function lane(g,v,x,z,boss)
 v.aimX,v.aimZ=x,z
 local len=min(14,sqrt(d2(v,g.p))+2.8)
 v.lines={trace(g,v,x,z,len,boss and .91 or .39)}
 v.width=boss and 1.45 or v.kind=='ram' and .99 or .7
 begin(v,'rush',boss and 1.12 or v.kind=='ram' and .87 or .43)
end
local function laser(g,v,x,z,boss)
 local a=math.atan(x,z);v.lines={};v.width=boss and .71 or .49
 local n=boss and (v.split and 5 or 3) or 1
 for i=0,n-1 do
  local b=a+(i-(n-1)*.5)*.42
  v.lines[#v.lines+1]=trace(g,v,sin(b),cos(b),16,.05)
 end
 begin(v,'laser',boss and 1.35 or 1.18)
end
local function mark(g,v,style,x,z)
 local p=g.p
 v.mark={};v.radius=style=='mortar' and 2.28 or 2.02
 local function add(u,w)
  if g.terrain.depth(u,w)>.1 then v.mark[#v.mark+1]={u,w} end
 end
 add(p.x,p.z)
 if style=='sand' or style=='frost' then
  for _,n in ipairs({-3.7,3.7}) do add(p.x-z*n,p.z+x*n) end
 elseif style=='fire' then
  for _,n in ipairs({-4,4}) do add(p.x+x*n,p.z+z*n) end
 elseif style=='cross' then
  for _,n in ipairs({-3.9,3.9}) do add(p.x+n,p.z);add(p.x,p.z+n) end
 end
 begin(v,style,style=='mortar' and 1.16 or 1.29)
end
local function bolt(g,v,angle,speed,dmg,color)
 g.bolts[#g.bolts+1]={x=v.x,z=v.z,vx=sin(angle)*speed,vz=cos(angle)*speed,t=2.1,d=dmg,color=color}
end
local function fan(g,v,n,step,speed,dmg)
 local angle=math.atan(v.aimX,v.aimZ)
 for i=1,n do bolt(g,v,angle+(i-(n+1)*.5)*step,speed,dmg,0xff613f) end
end
local function burst(g,v)
 v.shot=v.shot+1
 local a=math.atan(v.aimX,v.aimZ)+(v.shot-2)*.107
 bolt(g,v,a,9.4,11,0xff7844)
 v.pause=.15
 if v.shot==3 then v.salvo=nil end
end
local function exposed(g,v,wall,act)
 local heavy=v.kind=='ram' or v.kind=='titan'
 AI.cancel(v)
 v.exposed=heavy and (wall and 2.15 or 1.24) or .54
 v.cd=heavy and 1.08 or .83
 act.emit(g,'impact',v.x,v.z,.32,{size=heavy and 1.5 or .76})
 if wall and heavy then g.shake=.13;act.sound(g,'plate',v) end
end
local function charge(g,v,dt,act)
 local speed=(v.kind=='drone' or v.kind=='splitter') and 10 or 14
 local length=min(v.rushing,speed*dt)
 local ox,oz=v.x,v.z
 local u,w=v.x+v.aimX*length,v.z+v.aimZ*length
 local radius=v.kind=='titan' and .91 or .39
 if g.terrain.depth(u,w)<radius then exposed(g,v,true,act);return end
 v.x,v.z=u,w;v.rushing=v.rushing-length
 if not v.ramHit and crosses(g.p,{x=ox,z=oz,u=u,w=w},v.width) then
  v.ramHit=true
  act.damage(g,v.kind=='titan' and 31 or v.kind=='ram' and 23 or 11)
 end
 if v.rushing<=.001 then
  local blocked=g.terrain.depth(u+v.aimX*.4,w+v.aimZ*.4)<radius
  exposed(g,v,blocked,act)
 end
end
local function release(g,v,act)
 local cast=v.cast;local boss=v.kind=='titan'
 v.warn=nil;v.cd=boss and (v.hp<v.max*.5 and .77 or 1.13) or 2.28
 if cast=='slam' then
  if d2(v,g.p)<=v.radius^2 and g.terrain.clear(v,g.p) then act.damage(g,32) end
  act.emit(g,'impact',v.x,v.z,.46,{size=v.radius});act.sound(g,'slam',v)
  if v.wild then
   for i=1,10 do bolt(g,v,v.face+i*pi/5,5.3,14,0xffa53c) end
  end
  v.exposed=1.6;v.cd=1.32;g.shake=.16
 elseif cast=='detonate' then
  v.detonated=true;v.hp=0
  act.explode(g,v)
 elseif cast=='salute' then
  fan(g,v,3,.30,7.6,13);act.sound(g,'enemyshot',v)
 elseif cast=='rush' then
  v.rushing=v.lines[1].length;v.ramHit=false;v.lines=nil
  if v.rushing<.21 then exposed(g,v,true,act) end
  return
 elseif cast=='repair' then
  local ally=v.healing
  if ally and ally.hp>0 and d2(v,ally)<=81 and g.terrain.clear(v,ally) then
   local n=min(ally.max-ally.hp,math.ceil(ally.max*.26))
   ally.hp=ally.hp+n;act.emit(g,'repair',ally.x,ally.z,.42,{size=1.7})
   act.sound(g,'ward',v)
  end
  v.healing=nil;v.cd=3.8
 elseif cast=='laser' then
  for _,l in ipairs(v.lines) do
   act.emit(g,'laser',l.x,l.z,.21,{tx=l.u,tz=l.w})
   if crosses(g.p,l,v.width) and g.terrain.clear(v,g.p) then act.damage(g,boss and 29 or 23) end
  end
  v.lines=nil;act.sound(g,'beam',v)
 elseif v.mark then
  for _,m in ipairs(v.mark) do
   act.emit(g,'blast',m[1],m[2],.37,{sx=v.x,sz=v.z})
   if (g.p.x-m[1])^2+(g.p.z-m[2])^2<v.radius^2 then act.damage(g,boss and 32 or 17) end
   if cast=='fire' or cast=='frost' then
    g.fields[#g.fields+1]={x=m[1],z=m[2],kind=cast,r=v.radius,left=cast=='fire' and 3.2 or 3.6}
   end
  end
  v.mark=nil;g.shake=boss and .15 or .06;act.sound(g,'blast',g.p)
  if not boss then v.cd=3.25 end
 elseif cast=='volley' then
  v.salvo=true;v.shot=0;burst(g,v);act.sound(g,'enemyshot',v)
 elseif cast=='ring' then
  local n=v.hp<v.max*.5 and 16 or 12
  for i=1,n do bolt(g,v,v.face+i*2*pi/n,6.9,20,0x7bcfff) end
  act.sound(g,'enemyshot',v)
 else
  fan(g,v,boss and 5 or 1,.28,boss and 8 or 7.5,boss and 23 or 9)
  act.sound(g,'enemyshot',v)
 end
 v.cast=nil
end

local function titan(g,v,x,z)
 v.turn=(v.turn or 0)+1
 local n=v.turn
 v.aimX,v.aimZ=x,z
 if g.mode=='keys' then
  if n%3==1 then mark(g,v,'sand',x,z)
  elseif n%3==2 then lane(g,v,x,z,true)
  else begin(v,'fan',1.02) end
 elseif g.mode=='cold' then
  if n%2==0 then mark(g,v,'frost',x,z) else begin(v,'ring',1.15) end
 elseif g.mode=='vent' then
  if n%2==1 then mark(g,v,'fire',x,z) else begin(v,'fan',.92) end
 else
  if n%2==1 then laser(g,v,x,z,true) else mark(g,v,'cross',x,z) end
 end
end

local function repairTarget(g,v)
 local best,ratio=nil,1
 for _,u in ipairs(g.foes) do
  if u.hp>0 and u.kind~='medic' and u.kind~='courier' and u.kind~='mite' and AI.mobile(u) and
    u.hp/u.max<ratio and d2(u,v)<11^2 and g.terrain.clear(v,u) then
   best=u;ratio=u.hp/u.max
  end
 end
 return best
end
local function adjust(g,v,x,z,dist,ideal,amount)
 local forward=dist>ideal+.9 and 1 or dist<ideal-1.2 and -.68 or 0
 local side=sign(v)*(forward==1 and .22 or 1)
 if math.floor(g.elapsed*.49+v.id*.39)%2==0 then side=-side end
 move(g,v,x*forward-z*side,z*forward+x*side,amount)
end
local function flee(g,v,x,z,step)
 local best,u,w=-math.huge,0,0
 for _,a in ipairs({0,.76,-.76,1.48,-1.48,2.2,-2.2}) do
  local dx,dz=-x*cos(a)+z*sin(a),-x*sin(a)-z*cos(a)
  local open=g.terrain.depth(v.x+dx*2.3,v.z+dz*2.3)
  local value=min(2.7,open)-abs(a)*.88
  if value>best then best=value;u,w=dx,dz end
 end
 v.face=math.atan(u,w)
 move(g,v,u,w,step)
end
local function canStart(g,v)
 if v.kind=='titan' then return true end
 local warnings=0
 for _,other in ipairs(g.foes) do
  if other.warn and other.cast~='repair' and d2(other,g.p)<18^2 then warnings=warnings+1 end
 end
 return warnings<2 and g.elapsed>=(g.nextCast or 0)
end
local function think(g,v,x,z,l,dt)
 local kind=v.kind;local step=AI.roles[kind].speed*dt*(g.condition.speed or 1)*(v.elite and v.elite.speed or 1)
 v.face=math.atan(x,z)
 local ready=v.cd<=0
 if kind=='medic' and ready then
  local target=repairTarget(g,v)
  if target then
   if d2(v,target)>7.6^2 then approach(g,v,target,step)
   else v.healing=target;v.face=math.atan(target.x-v.x,target.z-v.z);begin(v,'repair',1.15) end
   return
  end
 end
 if not g.terrain.clear(v,g.p) then approach(g,v,g.p,step);return end
 if kind=='mite' then
  if l<.92 and ready then
   v.bite=.18;v.cd=1.12
  elseif l>.72 then
   local side=sign(v)*(.18+.1*sin(g.elapsed*2+v.id))
   move(g,v,x-z*side,z+x*side,step)
  end
  return
 end
 if ready and canStart(g,v) then
  v.aimX,v.aimZ=x,z
  if kind=='shell' and l<9 then begin(v,'salute',.93)
  elseif kind=='brute' and l<3.65 then v.radius=v.wild and 6 or 4.8;begin(v,'slam',1.24)
  elseif kind=='volatile' and l<3.2 then v.radius=AI.blastRadius;begin(v,'detonate',1.06)
  elseif kind=='splitter' and l<2.95 then lane(g,v,x,z,false)
  elseif kind=='drone' and l<3.8 then lane(g,v,x,z,false)
  elseif kind=='ram' and l<11.4 then lane(g,v,x,z,false)
  elseif kind=='gunner' and l<10.6 then begin(v,'volley',.72)
  elseif kind=='sniper' and l<13.8 then laser(g,v,x,z,false)
  elseif kind=='mortar' and l<12.6 then mark(g,v,'mortar',x,z)
  elseif kind=='medic' and l<8.1 then begin(v,'dart',.62)
  elseif kind=='titan' and l<11.1 then titan(g,v,x,z) end
  if v.warn then g.nextCast=g.elapsed+.27;return end
 end
 if kind=='shell' then
  if l>5.8 then approach(g,v,g.p,step) end
 elseif kind=='brute' or kind=='splitter' or kind=='volatile' then
  if l>(v.wild and 3.1 or 1.24) then approach(g,v,g.p,step) end
 elseif kind=='drone' then
  local side=(l>4.6 and .54 or .1)*sign(v)
  move(g,v,x-z*side,z+x*side,step)
 elseif kind=='gunner' then adjust(g,v,x,z,l,7.1,step)
 elseif kind=='sniper' then
  if l<6.2 then flee(g,v,x,z,step)
  elseif l>11 then approach(g,v,g.p,step) end
 elseif kind=='mortar' then
  if l>10.8 then approach(g,v,g.p,step)
  elseif l<4.5 then flee(g,v,x,z,step*.65) end
 elseif kind=='medic' then adjust(g,v,x,z,l,7.6,step)
 elseif kind=='titan' then
  if g.mode=='final' then
   if l>9.5 then approach(g,v,g.p,step) end
  elseif g.mode=='cold' then adjust(g,v,x,z,l,6.6,step)
  elseif l>3.4 then approach(g,v,g.p,step) end
 elseif l>2.2 then approach(g,v,g.p,step) end
end

local function nest(g,v,dt)
 v.cd=v.cd-dt
 if v.cd>0 then return end
 local count=0
 for _,u in ipairs(g.foes) do if d2(u,v)<15^2 then count=count+1 end end
 if count<7 then
  v.brood=(v.brood or 0)+1
  local kind=v.kind=='relay' and 'gunner' or (v.brood%3==0 and 'ram' or 'drone')
  AI.spawn(g,v.x,v.z+1,kind).summoned=true
 end
 v.cd=v.kind=='relay' and 7 or 5.7
end
local hints={mite='虫群来袭，聚拢后用脉冲清场',shell='铁壳卫，靠近后用脉冲击碎装甲',
 brute='撼地兽，离开红圈后趁破绽集火',splitter='裂殖囊，用脉冲收尾可阻止分裂',
 volatile='熔爆虫，击破后远离红圈或用脉冲拆弹',ward='蓝线保护同伴，优先摧毁护盾塔'}
local telegraph={rush='rush',slam='brute',detonate='fuse',laser='lockon',mortar='mortar',
 sand='mortar',cross='mortar',fire='burn',frost='ice',repair='ward',ring='charge'}
function AI.update(g,v,dt,act)
 if v.elite and v.elite.heal and v.alert and v.hp<v.max and not v.chill then
  v.regenTimer=(v.regenTimer or 1)-dt
  if v.regenTimer<=0 then
   v.hp=min(v.max,v.hp+math.ceil(v.max*v.elite.heal));v.regenTimer=1
   act.emit(g,'repair',v.x,v.z,.36,{size=1.4})
  end
 end
 if v.chill then
  v.chill=v.chill-dt
  if v.chill<=0 then v.chill=nil;v.frost=0;v.iceHits=0 end
 end
 v.flash=max(0,v.flash-dt);v.stun=max(0,v.stun-dt)
 if v.exposed then
  v.exposed=v.exposed-dt
  if v.exposed<=0 then v.exposed=nil end
 end
 local x,z,l=unit(g.p.x-v.x,g.p.z-v.z)
 local kind=v.kind
 if hints[kind] and l<11 and not g.hints[kind] and g.message<=0 and not g.timer and not g.puzzle and g.terrain.clear(v,g.p) then
  g.hints[kind]=true;g.contactTip=true;act.notice(g,hints[kind])
 end
 if kind=='convoy' or kind=='ward' or v.locked then return end
 if kind=='relay' or kind=='hive' then
  if l<17 then nest(g,v,dt) end
  return
 end
 if kind=='courier' and v.escapeAt and g.elapsed>=v.escapeAt then v.escaped=true;return end
 if v.stun>0 or v.exposed then return end
 if kind=='courier' then
  if not v.escapeAt and ((l<11.5 and g.terrain.clear(v,g.p)) or v.hp<v.max) then
   v.escapeAt=g.elapsed+9;act.sound(g,'courier',v)
   act.notice(g,'拾荒机带着宝物，点选集火')
  end
  if v.escapeAt then
   flee(g,v,x,z,dt*AI.roles[kind].speed)
  end
  return
 end
 if v.bite then
  v.bite=v.bite-dt
  if v.bite<=0 then
   v.bite=nil
   if l<1.12 and g.terrain.clear(v,g.p) then act.damage(g,6);act.sound(g,'bite',v) end
   move(g,v,-x,-z,.44)
  end
  return
 end
 if v.rushing then charge(g,v,dt,act);return end
 local home=v.home or v.guard
 local leash=v.guard and 10 or kind=='titan' and 20 or 16
 if l>18 or home and d2(v,home)>leash^2 and l>9 then
  AI.cancel(v)
  if home and v.alert and d2(v,home)>1 then
   approach(g,v,home,dt*3.5)
   if d2(v,home)<1 then v.alert=false;v.detour=nil end
  else v.alert=false end
  return
 end
 if not v.alert then
  if v.hp<v.max or (l<15.5 and g.terrain.clear(v,g.p)) then
   v.alert=true
   if kind=='mite' then act.sound(g,'swarm',v)
   elseif kind=='brute' then act.sound(g,'brute',v) end
   if kind~='titan' and not hints[kind] and not g.contactTip and g.elapsed>5.5 and g.message<=0 and not g.timer and not g.puzzle then
    g.contactTip=true;act.notice(g,'点选敌人集火，脉冲打断小怪蓄力')
   end
  else return end
 end
 if v.warn then
  if v.healing and (v.healing.hp<=0 or not g.terrain.clear(v,v.healing)) then AI.cancel(v);v.cd=.28;return end
  v.warn=v.warn-dt
  if v.warn<=0 then release(g,v,act) end
 elseif v.salvo then
  v.pause=v.pause-dt
  if v.pause<=0 then burst(g,v) end
 else
  v.cd=v.cd-dt;think(g,v,x,z,l,dt)
  if v.warn and telegraph[v.cast] then act.sound(g,telegraph[v.cast],v) end
 end
end
function AI.fields(g,dt,damage)
 g.slow=0
 for i=#g.fields,1,-1 do
  local zone=g.fields[i]
  zone.left=zone.left-dt
  if zone.left<=0 then table.remove(g.fields,i)
  elseif d2(zone,g.p)<zone.r^2 then
   if zone.kind=='fire' then damage(g,8)
   else g.slow=.37 end
  end
 end
end
return AI
