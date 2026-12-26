local Rules=require('game.RunRules')
local Arcade=require('game.Arcade')
local Kit=require('game.FieldKit')
local Threats=require('ui.Threats')
local elevations={titan=2.52,mite=.4,brute=2.14,shell=1.73,ward=1.89,splitter=1.56}
local Cargo=require('ui.Cargo')
local Treasure=require('game.Treasure')
local D=require('ui.Draw')
local E=require('game.Expedition')
local W=require('game.World')
local Explore=require('game.Exploration')
local Locks=require('game.Locks')
local Scenery=require('game.Scenery')
local Chart=require('ui.Survey')
local H={};local T=D.text
local gold,ice,white,gray,ink,red=D.gold,D.ice,D.white,D.gray,D.ink,D.red
local sin,cos,pi=math.sin,math.cos,math.pi
function H.point(x,z,y)
 local q=W.camera:WorldToScreenPoint(Vector3(x,y or .07,z));return q.x*D.w,q.y*D.h
end
local point=H.point
local function ring(x,z,r,c,a,b)
 local px,py=point(x,z);local rx,ry=point(x+r,z);local rad=math.abs(rx-px)
 D.circle(px,py,rad,c,b or 25,nil,rad*.74);D.circle(px,py,rad,c,a,2.5,rad*.74)
end
local function ray(x,y,u,v,c,r)
 D.line(x,y,u,v,c,66,r*5);D.line(x,y,u,v,c,215,r*2);D.line(x,y,u,v,white,252,r);D.glow(u,v,21,c,205)
end
local function effects(g)
 local t=g.elapsed
 for _,o in ipairs(g.incidents) do
  if not o.done and (o.x-g.p.x)^2+(o.z-g.p.z)^2<22^2 then
   local x,y=point(o.x,o.z,2.6)
   local c=o.def.color
   ring(o.x,o.z,o.stage and 5 or 3.8,c,196,24)
   if x>0 and x<D.w and y>35 and y<D.h-66 then
    x=math.max(59,math.min(D.w-59,x))
    D.box(x-54,y-30,108,24,ink,c,229,6);T(o.order..' '..o.def.name,x,y-18,14,c,nil,true)
    if o.def.hold and o.stage then D.bar(x-43,y,86,7,o.progress/o.def.hold,c) end
   end
  end
 end
 for _,m in ipairs(g.machines) do
  if m.seen and not m.done and (m.x-g.p.x)^2+(m.z-g.p.z)^2<19^2 then
   local x,y=point(m.x,m.z,3.47);local c=Arcade.colors[m.kind]
   ring(m.x,m.z,2.08+.1*sin(t*3),c,177,24)
   if x>0 and x<D.w and y>48 and y<D.h-93 then
    x=math.max(56,math.min(D.w-56,x))
    D.glow(x,y,23,c,161);D.diamond(x,y,6,c,254,ink)
    D.box(x-53,y-34,106,24,ink,c,234,6);T(Arcade.names[m.kind],x,y-22,14,c,nil,true)
   end
  end
 end
 local function close(x,z) return (x-g.p.x)^2+(z-g.p.z)^2<30^2 end
 do
  local mote=Scenery.colors[g.id][6]
  for j=1,54 do
   local x=(j*17.23+.17*t-g.p.x+21)%42-21+g.p.x
   local z=(j*j*3.629+.12*t-g.p.z+16)%32-16+g.p.z
   local u,v=point(x,z,1.6+1.3*sin(j+t*.61))
   local b=112+91*sin(j+t*1.9)
   D.glow(u,v,6,mote,b);D.circle(u,v,1.12,mote,b)
  end
  if g.id==5 and close(-78,125) then
   for j=1,42 do
    local k=(j*.223+t*.92)%1;local dx=sin(j*2.4)*5.6
    local u,v=point(-78+dx,125.7-math.abs(dx)*.27-k,5.36-6.8*k*k)
    D.line(u,v,u-1,v+3+k*8,0xd5faff,181,1.7)
   end
  end
  for _,o in ipairs(g.stations) do if close(o.x,o.z) then
   local u,v=point(o.x,o.z,1.03);D.glow(u,v,44,ice,o.active and 139 or 42)
   for _,dx in ipairs({-2,2}) do local xx,yy=point(o.x+dx,o.z+1.36,2.6);D.glow(xx,yy,21,ice,o.active and 224 or 60) end
  end end
 end
 Threats.floor(g,point)
 for _,v in ipairs(g.foes) do if close(v.x,v.z) then
  local boss=v.kind=='titan';local x,y=point(v.x,v.z,elevations[v.kind] or 1.18)
  Threats.draw(g,v,x,y,point)
  if v.burn then D.glow(x,y,27,0xff6f19,209);D.diamond(x,y-20,4,0xffb54b) end
  if v.chill then
   D.glow(x,y,29,ice,136);D.circle(x,y,17,ice,197,1.8,11)
   if v.stun>0 then for j=-1,1 do D.diamond(x+j*10,y-10,5,ice,233,white) end end
  end
  if v.flash>0 then D.glow(x,y,29,0xff8236,141) end
  if v.kind=='shell' or v.kind=='brute' or v.kind=='ward' then
   D.bar(x-29,y-26,58,6,v.hp/v.max,red)
  elseif not boss and v.hp<v.max then D.bar(x-19,y-27,38,6,v.hp/v.max,red) end
  if v==g.target then D.circle(x,y,boss and 40 or 21,0xffebbb,178,1.3) end
 end end
 for _,b in ipairs(g.bolts) do local x,y=point(b.x,b.z,.94);local u,v=point(b.x-b.vx*.094,b.z-b.vz*.094,.94);ray(u,v,x,y,b.color or 0xff361a,3.7) end
 for _,f in ipairs(g.fx) do
  local k=f.t/f.life;local x,y=point(f.x,f.z,f.y or 1.22)
  if f.kind=='laser' then
   local u,w=point(f.tx,f.tz,.84);ray(x,y,u,w,0xff2066,4.3*k)
  elseif f.kind=='repair' or f.kind=='impact' or f.kind=='shatter' then
   ring(f.x,f.z,f.size*(1-k),f.kind=='repair' and 0x4dff9b or f.kind=='shatter' and ice or gold,230*k,63*k)
  elseif f.kind=='swing' then
   local reach=f.size;local angle=math.atan(f.dx,f.dz);local c=g.stats.tint
   if f.gun==8 then
    local u,v=point(f.x+f.dx*reach,f.z+f.dz*reach,1)
    ray(x,y,u,v,c,2.2*k)
   else
    local sweep=f.gun==9 and 2*pi or 1.5
    local ox,oy
    for j=0,24 do
     local a=angle+sweep*(j/24-.5)+(1-k)*.7
     local u,v=point(f.x+reach*sin(a),f.z+reach*cos(a),.94)
     if ox then D.line(ox,oy,u,v,c,197*k,5);D.line(ox,oy,u,v,white,222*k,1.5) end
     ox,oy=u,v
    end
   end
  elseif f.kind=='shot' then
   local u,v=point(f.tx,f.tz,f.ty);ray(x,y,u,v,f.color or g.stats.tint,2*k+.75);D.glow(x,y,21,f.color or g.stats.tint,221);D.circle(x,y,4,white,228)
  elseif f.kind=='arc' then
   local u,v=point(f.tx,f.tz,f.ty);local ox,oy=x,y
   for j=1,5 do
    local xx=x+(u-x)*j/5;local yy=y+(v-y)*j/5
    if j<5 then xx=xx+6*sin(t*80+j*7);yy=yy+7*cos(t*60+j*4) end
    ray(ox,oy,xx,yy,0xb469ff,1.8*k);ox,oy=xx,yy
   end
  elseif f.kind=='flare' or f.kind=='ice' then
   local col=f.kind=='ice' and ice or 0xff7721
   ring(f.x,f.z,f.size*(1-k*k),col,255*k,82*k)
   D.glow(x,y,f.size*23,col,236*k)
   for j=1,10 do
    local a=j*pi/5;local r=f.size*18*(1-k)
    D.line(x+r*cos(a),y+r*.65*sin(a),x+1.28*r*cos(a),y+r*.84*sin(a),white,k*220,2)
   end
  elseif f.kind=='ring' then ring(f.x,f.z,f.size*(1-k),ice,255*k,62*k)
  elseif f.kind=='trail' then D.glow(x,y,35,ice,204*k)
  elseif f.kind=='blast' then local u,v=point(f.sx,f.sz,2.14);local a,b=point(f.x,f.z);ray(u,v,a,b,0xff422b,5*k);D.glow(a,b,78,0xff601f,255*k)
  else
   local r=(f.size or .52)*43;D.glow(x,y,r,0xff9726,254*k)
   for i=1,12 do local a=i*2.4;local u,v=cos(a)*r*(1-k),sin(a)*r*(1-k);D.line(x+u,y+v,x+u*1.38,y+v*1.38,gold,255*k,2) end
  end
 end
 local function beacon(o,c)
  if not close(o.x,o.z) then return end
  local x,y=point(o.x,o.z,1.07);D.glow(x,y,39,c,120+42*sin(t*4));D.fade(x-4,y-70,8,65,c,0,160,true);D.fade(x-1,y-87,2,78,c,0,249,true)
  D.diamond(x,y-42+3*sin(t*5),6,ink,224,c);D.diamond(x,y-42+3*sin(t*5),3,c)
 end
 for _,v in ipairs(g.crates) do if v.seen and not v.got and close(v.x,v.z) then
  local u,j=point(v.x,v.z,1.38);local d=Kit.crates[v.kind]
  D.glow(u,j,16,d[2],132);D.diamond(u,j,5,d[2],245,ink)
  if v==g.supplying then D.bar(u-32,j-17,64,8,g.supplyTime/.65,d[2])
  elseif (v.x-g.p.x)^2+(v.z-g.p.z)^2<9^2 then
   if u>=0 and u<=D.w and j>=36 and j<D.h-64 then
    local labelX=math.max(39,math.min(D.w-39,u))
    D.box(labelX-36,j-34,72,22,ink,d[2],216,4);T(d[1],labelX,j-23,13,d[2],nil,true)
   end
  end
 end end
 for _,v in ipairs(g.stashes) do if v.seen and not v.got and close(v.x,v.z) then
  local u,j=point(v.x,v.z,1.32);D.glow(u,j,17,gold,114);D.diamond(u,j,4.8,ink,225,gold)
  if v==g.searching then D.bar(u-32,j-18,64,8,v.progress/.85,gold)
  elseif (v.x-g.p.x)^2+(v.z-g.p.z)^2<26 then T('靠近搜刮',u,j-16,14,white,nil,true) end
 end end
 for _,v in ipairs(g.chests) do
  if v.found and not v.got then
   beacon(v,0xe693ff)
   if v.lock and not v.lock.solved and close(v.x,v.z) then
    local q=v.lock
    for i,p in ipairs(q.plates) do
     local on=Locks.lit(q,i)
     local c=on and 0x73ffc6 or q.retry and t<q.retry and red or 0xe891ff
     local u,j=point(p.x,p.z,.33)
     local tx,ty=point(v.x,v.z,.97)
     D.line(tx,ty,u,j,c,on and 213 or 78,on and 3 or 1.5)
     D.glow(u,j,on and 44 or 24,c,on and 220 or 115)
     D.circle(u,j,14,ink,230);D.circle(u,j,14,c,255,2)
     T(tostring(i),u,j-1,17,c,nil,true)
     if on then D.diamond(u,j-19,4,c) end
    end
   end
  end
 end
 if g.pin then beacon(g.pin,0xf497ff) end
 for _,v in ipairs(g.map.hazards) do if close(v[1],v[2]) then
  if g.mode=='cold' then
   ring(v[1],v[2],v[3],0x5bcaff,153,49)
   for i=1,20 do
    local a=t*.64+i*2.4;local r=v[3]*(.3+i*.034)
    local x,y=point(v[1]+r*sin(a),v[2]+r*cos(a),.79+.63*sin(a*3))
    D.glow(x,y,21,0xbbeaff,137);D.line(x-6,y+2,x+6,y-2,white,195,1.6)
   end
  else ring(v[1],v[2],v[3],g.map.region==3 and 0xafff43 or red,178,22) end
 end end
 if g.phase=='keys' then
  if g.mode=='escort' and close(g.car.x,g.car.z) then ring(g.car.x,g.car.z,4,ice,225,38) end
  if g.car or g.mode=='hive' or g.mode=='final' then beacon(E.goal(g),gold) end
  for i,v in ipairs(g.keys) do if E.visible(g,i) and close(v.x,v.z) then beacon(v,gold)
   if g.mode=='cold' or g.mode=='link' or g.mode=='vent' then ring(v.x,v.z,3,gold,226) end
  end end
 elseif g.phase=='loot' and close(g.loot.x,g.loot.z) then beacon(g.loot,0xef9aff);ring(g.loot.x,g.loot.z,1.36,gold,233)
 elseif g.phase=='evac' and close(g.escape.x,g.escape.z) then
  ring(g.escape.x,g.escape.z,2.25,ice,245,68);ring(g.escape.x,g.escape.z,2.1*((t*.9)%1),ice,165);beacon(g.escape,ice)
 end
 local px,py=point(g.p.x,g.p.z,2.46)
 D.poly({px-7,py-6,px,py-3,px+7,py-6,px,py+3},ice,252,ink,1.2)
 local goal=g.pin or E.goal(g);local w,h=D.w,D.h;local x,y=point(goal.x,goal.z,.74)
 if not g.puzzle then
  g.nextTurn=Explore.guide(g,goal)
  if not close(goal.x,goal.z) or not g.terrain.clear(g.p,goal,.35) then
   local u,v=g.nextTurn.x-g.p.x,g.nextTurn.z-g.p.z
   local a=W.yaw*pi/180
   x=w/2+(u*cos(a)-v*sin(a))*1000;y=h/2-(u*sin(a)+v*cos(a))*800
  end
 end
 if g.puzzle then g.nextTurn=nil;return end
 if x<30 or x>w-30 or y<102 or y>h-103 then
  local dx,dy=x-w/2,y-h/2
  local inset=114
  do
   if dy<0 then inset=D.tall and (g.phase=='boss' and 228 or 184) or 178
   elseif D.tall then inset=214 end
  end
  local k=math.min((w/2-29)/math.max(1,math.abs(dx)),(h/2-inset)/math.max(1,math.abs(dy)))
  x=w/2+dx*k;y=h/2+dy*k
  local a=math.atan(dy,dx);local c=g.pin and 0xf497ff or g.phase=='evac' and ice or gold;D.circle(x,y,17,ink,201)
  D.poly({x+12*cos(a),y+12*sin(a),x+10*cos(a+2.32),y+10*sin(a+2.32),x+10*cos(a-2.32),y+10*sin(a-2.32)},c)
 end
end
function H.enemyAt(g,x,y)
 local id,nearest=nil,math.huge
 for _,v in ipairs(g.foes) do
  if v.hp>0 and not v.locked and (v.x-g.p.x)^2+(v.z-g.p.z)^2<18^2 then
   local u,w=point(v.x,v.z,elevations[v.kind] or 1.18)
   local d=(u-x)^2+(w-y)^2
   if d<nearest and d<(v.kind=='titan' and 52 or 28)^2 then id=v.id;nearest=d end
  end
 end
 return id
end
function H.draw(a)
 local g=a.run;local p=g.p;local v,w,h=D.tall,D.w,D.h;local t=g.elapsed
 effects(g);a.pool:Render(D.vg)
 if g.hurt>0 then D.fade(0,0,w,70,red,g.hurt*500,0,true);D.fade(0,h-70,w,70,red,0,g.hurt*500,true) end
 local goal=g.timer and string.format('撤离  %.1f 秒',g.timer) or E.label(g)
 D.box(14,14,v and 178 or 208,70);D.line(24,14,86,14,gold,255,2.7);D.diamond(33,36,6,gold)
 T(goal,48,35,17,gold,'left',true)
 T(g.area..'    密藏 '..g.opened..'/8',28,59,14,white,'left')
 local heatCol=g.heat>=4 and red or g.heat>=3 and gold or ice
 local span=(v and 152 or 196)/Rules.maxHeat
 for i=1,Rules.maxHeat do
  D.rect(27+(i-1)*span,74,span-3,4,i<=g.heat and heatCol or gray,i<=g.heat and 250 or 60)
 end
 Chart.radar(g,w-(v and 56 or 78),v and 56 or 76,v and 41 or 58)
 local px=w-(v and 154 or 192);D.hit('pause',px,14,44,44);D.box(px,14,44,44);D.rect(px+15,27,5,17,white);D.rect(px+24,27,5,17,white)
 local bossNear=g.phase=='boss' and (g.boss.x-p.x)^2+(g.boss.z-p.z)^2<25^2
 if bossNear then
  local y=v and 145 or 36;local bw=v and 252 or 340;D.box(w/2-bw/2,y-18,bw,49);T(g.map.boss,w/2,y-4,16,white,nil,true);D.bar(w/2-bw/2+13,y+10,bw-26,12,g.boss.hp/g.boss.max,red)
 end
 local yy=v and (bossNear and 183 or 125) or bossNear and 90 or 21
 local msg=g.prompt or g.message>0 and g.notice or g.phase=='evac' and (g.exitTime>0 and '正在撤离' or '进入蓝圈，守住撤离点') or t<5.5 and (g.id==1 and ((v or a.touch) and '拖动左侧移动，自动开火' or 'WASD 移动    自动开火    靠近金色秘钥') or g.map.hint)
 if g.prompt then msg=g.prompt
 elseif g.slow>0 then msg='冰面减速，冲刺离开'
 elseif g.focus and g.focus~=g.target and not g.timer then msg='锁定目标不在射程或被遮挡'
 elseif g.timer and g.timer<12 then msg='核心即将熔毁，尽快撤离'
 elseif g.jammed then msg='信号干扰，消灭圈内敌人'
 elseif g.progress>0 then msg='正在连接   '..math.floor(g.progress*100)..'%'
 elseif g.cold>1 then msg=g.cold>5 and '低温损伤，离开蓝雾' or '积寒 '..math.floor(g.cold*20)..'%    离开蓝雾回暖'
 elseif g.phase=='keys' and g.mode=='vent' and g.pulse>0 and g.message<=0 and (p.x-E.goal(g).x)^2+(p.z-E.goal(g).z)^2<64 then msg='等待脉冲冷却，在金圈内释放'
 elseif g.phase=='keys' and g.mode=='escort' and g.message<=0 and (p.x-g.car.x)^2+(p.z-g.car.z)^2>=16 and (p.x-g.car.x)^2+(p.z-g.car.z)^2<196 then msg='靠近勘探车，继续护送' end
 D.hit('bag',14,88,164,37);D.box(14,89,164,34,ink,gold,214)
 T((v or a.touch) and '背包' or 'B 背包',24,106,14,gold,'left',true)
 local k=g.kit
 T(g.used..'/'..g.capacity..' 格  ·  '..g.value,170,106,13,white,'right')
 if not v then
  local q=Rules.contracts[g.contract];local n,ok=Rules.progress(g)
  local s=q and (q.name..(ok and ' 完成' or q.noMed and g.usedMed and ' 失效' or ' '..n..'/'..q.goal)) or 'M 查看事件'
  D.box(14,129,206,29,ink,heatCol,219,5);T('警戒 '..g.heat..'    '..s,25,143,14,ok and gold or heatCol,'left')
 end
 if g.liveIncident and not g.timer then
  local o=g.liveIncident
  msg=o.def.hold and ('守住信标  '..math.floor(o.progress)..' / '..o.def.hold..' 秒') or
   o.remaining>0 and (o.def.name..'  ·  剩余 '..o.remaining) or '返回事件圈领取奖励'
 elseif g.nearIncident then msg=g.nearIncident.def.detail
 elseif g.warning then msg='警戒 '..g.heat..'  ·  追兵即将抵达'
 elseif not msg and not g.timer and t>5.5 and t<10 and not g.prompt then msg='打开地图查看现场事件与警戒等级' end
 if g.boarding then
  msg=string.format('带货撤离  %.1f 秒  ·  离开石台取消',3-g.boarding)
  ring(g.departure.x,g.departure.z,4,ice,241,51)
  D.bar(w/2-94,yy+36,188,10,g.boarding/3,ice)
 elseif g.supplying then msg='搜寻'..Kit.crates[g.supplying.kind][1]..'，请稍候'
 elseif g.searching then msg='正在搜刮，留在箱子附近'
 elseif k.last and k.lastUntil>t and not g.prompt and not g.timer and not g.puzzle then msg=k.last..'  ·  背包查看' end
 if not g.boarding and g.find and g.findUntil>g.elapsed and not g.puzzle and not g.searching and not g.supplying and not g.timer then
  local f=g.find;local y=yy
  D.box(w/2-138,y,276,48,ink,f.color,240);Cargo.icon(f,w/2-112,y+24,41)
  T(Treasure.grade[f.grade]..' · '..f.name,w/2-82,y+15,16,f.color,'left',true)
  T('估价 '..f.price..' 信用点  ·  已装入背包',w/2-82,y+34,13,white,'left')
  msg=nil
 end
 if msg then local bw=math.min(w-34,utf8.len(msg)*15+36);D.box(w/2-bw/2,yy,bw,33,ink,0x6b7e87,193);T(msg,w/2,yy+16,math.min(15,(bw-12)/utf8.len(msg)),white) end
 if g.exitTime>0 then D.bar(w/2-94,yy+37,188,10,g.exitTime/g.stats.wait,ice) end
 local y=h-80;local bw=v and 205 or 234;D.box(13,y,bw,66);D.img('pilot.jpg',19,y+6,54,54);D.line(24,y,80,y,gold,255,2.5)
 local bar=bw-77
 local function status(text,value,limit,color,dy,height)
  D.bar(80,y+dy,bar,height,value/limit,color)
  T(text..'  '..math.ceil(value),87,y+dy+height/2,13,white,'left',true)
 end
 if k.rig>0 then
  status('护盾',p.shield,p.maxShield,0x239fc5,6,17)
  status(k.dur[k.rig]>0 and '护甲' or '破损',k.dur[k.rig],Kit.armor[k.rig][2],0xb27c2f,25,17)
  status('生命',p.hp,g.stats.hp,0xe15038,44,17)
 else
  status('护盾',p.shield,p.maxShield,0x23b8da,12,19);status('生命',p.hp,g.stats.hp,0xe15038,35,19)
 end
 local ww=v and 135 or 185;D.box(w-ww-13,y,ww,66)
 local special=Kit.stock[k.ammo]
 local name=g.stats.weapon..(g.stats.melee and '' or special and ' · '..special[1] or ' · '..g.stats.ammo)
 T(name,w-ww-2,y+16,math.min(v and 12 or 15,(ww-14)/utf8.len(name)),Kit.color[g.stats.tier],'left',true)
 T(g.stats.melee and '近战' or g.reload>0 and '换弹中' or (g.ammo..' / '..g.stats.mag),w-ww-2,y+42,v and 17 or 20,gold,'left',true)
 if special then T('余 '..k.stock[k.ammo],w-23,y+42,14,special[4],'right',true)
 else D.bar(w-ww/2+12,y+37,ww/2-36,12,g.stats.melee and math.max(0,1-g.fire/g.stats.delay) or g.reload>0 and 1-g.reload/g.stats.reload or g.ammo/g.stats.mag,ice) end
 local function skill(id,tx,label,x,y,cd,c)
  D.hit(id,x-36,y-34,72,68);D.box(x-34,y-31,68,62,ink,cd>0 and 0x798798 or c,234,12)
  if cd>0 then T(string.format('%.1f',cd),x,y-10,18,gray) elseif id=='dash' then
   for j=-1,1 do local u=x+j*9;D.line(u-4,y-17,u+3,y-10,c,255,3);D.line(u+3,y-10,u-4,y-3,c,255,3) end
  else D.circle(x,y-10,11,c,225,1.4);D.poly({x+4,y-19,x-6,y-9,x,y-9,x-4,y-1,x+7,y-12,x+1,y-12},c) end
  T((a.touch or v) and label or tx..' '..label,x,y+14,13,white,nil,true)
 end
 if g.nearIncident then
  D.button('incident',(v or a.touch) and '启动事件' or 'F  启动事件',w/2-86,h-((v or a.touch) and 252 or 145),172,47,true)
 elseif g.machine and not g.machine.done and not g.boarding then
  local label=g.machineBlocked or ((v or a.touch) and '操作机台' or 'F  操作机台')
  local by=h-((v or a.touch) and 252 or 145)
  if g.machineBlocked then
   D.box(w/2-95,by,190,41,ink,gray,221);T(label,w/2,by+20,15,gray)
  else D.button('machine',label,w/2-86,by,172,47,true) end
 end
 local sx,sy=w*.5,h-49;if v or a.touch then sx=w-94;sy=h-132 end
 skill('dash','空格','冲刺',sx-39,sy,g.dash,ice);skill('pulse','E','脉冲',sx+39,sy,g.pulse,gold)
 if a.joy or a.touch or v then
  local j=a.joy or {x=80,y=h-161,dx=0,dy=0};D.circle(j.x,j.y,49,ink,96);D.circle(j.x,j.y,49,white,159,1.6);D.circle(j.x+j.dx,j.y+j.dy,18,white,165)
 end
end
return H
