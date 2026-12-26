local D=require('ui.Draw')
local E=require('game.Expedition')
local W=require('game.World')
local Forest=require('game.Forest')
local Chart=require('ui.ForestMap')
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
 local function close(x,z) return not g.map.forest or (x-g.p.x)^2+(z-g.p.z)^2<30^2 end
 if g.map.forest then
  for j=1,54 do
   local x=(j*17.23+.17*t-g.p.x+21)%42-21+g.p.x
   local z=(j*j*3.629+.12*t-g.p.z+16)%32-16+g.p.z
   local u,v=point(x,z,1.6+1.3*sin(j+t*.61))
   local b=112+91*sin(j+t*1.9)
   D.glow(u,v,6,0x74ffe2,b);D.circle(u,v,1.12,0xe5ff96,b)
  end
  if close(-78,125) then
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
 for _,v in ipairs(g.foes) do if close(v.x,v.z) then
  local boss=v.kind=='titan';local x,y=point(v.x,v.z,boss and 2.52 or 1.18)
  if v.warn then
   D.glow(x,y,38,red,242)
   if v.mark then for _,m in ipairs(v.mark) do
    ring(m[1],m[2],2.02,0xff3126,255,83);ring(m[1],m[2],2.02*(1-v.warn/1.25),0xffdf94,223,21)
    local u,w=point(m[1],m[2]);D.line(x,y,u,w,red,155,1.5)
   end else
    local u,w=point(v.x+v.aimX*12,v.z+v.aimZ*12,.85);D.line(x,y,u,w,red,189,2)
   end
  end
  if v.flash>0 then D.glow(x,y,29,0xff8236,141) end
  if not boss and v.hp<v.max then D.bar(x-19,y-27,38,6,v.hp/v.max,red) end
  if v==g.target then D.circle(x,y,boss and 40 or 21,0xffebbb,178,1.3) end
 end end
 for _,b in ipairs(g.bolts) do local x,y=point(b.x,b.z,.94);local u,v=point(b.x-b.vx*.094,b.z-b.vz*.094,.94);ray(u,v,x,y,0xff361a,3.7) end
 for _,f in ipairs(g.fx) do
  local k=f.t/f.life;local x,y=point(f.x,f.z,f.y or 1.22)
  if f.kind=='shot' then
   local u,v=point(f.tx,f.tz,f.ty);ray(x,y,u,v,0x12dfff,2*k+.75);D.glow(x,y,21,ice,221);D.circle(x,y,4,white,228)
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
 if g.map.forest then
  for _,v in ipairs(g.chests) do if v.found and not v.got then beacon(v,0xe693ff) end end
  if g.pin then beacon(g.pin,0xf497ff) end
 elseif not g.cache.got then beacon(g.cache,0xe693ff) end
 for _,v in ipairs(g.map.hazards) do if close(v[1],v[2]) then ring(v[1],v[2],v[3],g.map.region==3 and 0xafff43 or red,178,22) end end
 if g.phase=='keys' then
  if g.mode=='escort' then ring(g.car.x,g.car.z,4,ice,225,38) end
  if g.car or g.mode=='hive' or g.mode=='final' then beacon(E.goal(g),gold) end
  for i,v in ipairs(g.keys) do if E.visible(g,i) then beacon(v,gold)
   if g.mode=='cold' or g.mode=='link' or g.mode=='vent' then ring(v.x,v.z,3,gold,226) end
  end end
 elseif g.phase=='loot' and close(g.loot.x,g.loot.z) then beacon(g.loot,0xef9aff);ring(g.loot.x,g.loot.z,1.36,gold,233)
 elseif g.phase=='evac' and close(g.escape.x,g.escape.z) then
  ring(g.escape.x,g.escape.z,2.25,ice,245,68);ring(g.escape.x,g.escape.z,2.1*((t*.9)%1),ice,165);beacon(g.escape,ice)
 end
 local px,py=point(g.p.x,g.p.z,2.46)
 D.poly({px-7,py-6,px,py-3,px+7,py-6,px,py+3},ice,252,ink,1.2)
 local goal=g.pin or E.goal(g);local w,h=D.w,D.h;local x,y=point(goal.x,goal.z,.74)
 if g.map.forest then
  g.nextTurn=Forest.guide(g,goal)
  if not close(goal.x,goal.z) or not Forest.clear(g.p,goal,.35) then
   local u,v=g.nextTurn.x-g.p.x,g.nextTurn.z-g.p.z
   local a=W.yaw*pi/180
   x=w/2+(u*cos(a)-v*sin(a))*1000;y=h/2-(u*sin(a)+v*cos(a))*800
  end
 end
 local angle=W.yaw*pi/180;local vx,vz=goal.x-g.p.x,goal.z-g.p.z
 if not g.map.forest and vx*sin(angle)+vz*cos(angle)<-13 then x=w/2+(vx*cos(angle)-vz*sin(angle))*55;y=h/2-(vx*sin(angle)+vz*cos(angle))*44 end
 if x<30 or x>w-30 or y<102 or y>h-103 then
  local dx,dy=x-w/2,y-h/2
  local inset=114
  if g.map.forest then
   if dy<0 then inset=D.tall and 184 or 148
   elseif D.tall then inset=214 end
  end
  local k=math.min((w/2-29)/math.max(1,math.abs(dx)),(h/2-inset)/math.max(1,math.abs(dy)))
  x=w/2+dx*k;y=h/2+dy*k
  local a=math.atan(dy,dx);local c=g.pin and 0xf497ff or g.phase=='evac' and ice or gold;D.circle(x,y,17,ink,201)
  D.poly({x+12*cos(a),y+12*sin(a),x+10*cos(a+2.32),y+10*sin(a+2.32),x+10*cos(a-2.32),y+10*sin(a-2.32)},c)
 end
end
local function radar(g,x,y,r)
 if g.map.forest then Chart.radar(g,x,y,r);return end
 D.circle(x,y,r,ink,206);D.circle(x,y,r,gray,175,1.5);D.circle(x,y,r-4,ice,80,1);D.circle(x,y,r*.54,gray,88,1)
 D.line(x-r,y,x+r,y,gray,75);D.line(x,y-r,x,y+r,gray,75)
 local a=W.yaw*pi/180
 local function mark(v,c,k)
  local dx=(v.x*cos(a)-v.z*sin(a))*r/math.sqrt(g.map.X^2+g.map.Z^2);local dy=-(v.z*cos(a)+v.x*sin(a))*r/math.sqrt(g.map.X^2+g.map.Z^2)
  if k then D.diamond(x+dx,y+dy,k,c) else D.circle(x+dx,y+dy,2.55,c) end
 end
 for _,v in ipairs(g.map.pillars) do mark({x=v[1],z=v[2]},0x668091,1.65) end
 if not g.cache.got then mark(g.cache,0xe18aff,4) end
 for _,v in ipairs(g.foes) do mark(v,red) end
 for i,v in ipairs(g.keys) do if E.visible(g,i) then mark(v,gold,4.3) end end
 mark(E.goal(g),g.phase=='evac' and ice or gold,5)
 mark(g.p,0x6dffae,4.5)
end
function H.draw(a)
 local g=a.run;local p=g.p;local v,w,h=D.tall,D.w,D.h;local t=g.elapsed
 effects(g);a.pool:Render(D.vg)
 if g.hurt>0 then D.fade(0,0,w,70,red,g.hurt*500,0,true);D.fade(0,h-70,w,70,red,0,g.hurt*500,true) end
 local goal=E.label(g)
 D.box(14,14,v and 178 or 208,70);D.line(24,14,86,14,gold,255,2.7);D.diamond(33,36,6,gold)
 T(goal,48,35,17,gold,'left',true)
 T(g.map.forest and g.area..'    密藏 '..g.opened..'/8' or g.map.name..'    击毁 '..g.kills,28,62,14,white,'left')
 radar(g,w-(v and 56 or 78),v and 56 or 76,v and 41 or 58)
 local px=w-(v and 154 or 192);D.hit('pause',px,14,44,44);D.box(px,14,44,44);D.rect(px+15,27,5,17,white);D.rect(px+24,27,5,17,white)
 if g.phase=='boss' then
  local y=v and 117 or 36;local bw=v and 252 or 340;D.box(w/2-bw/2,y-18,bw,49);T(g.map.boss,w/2,y-4,16,white,nil,true);D.bar(w/2-bw/2+13,y+10,bw-26,12,g.boss.hp/g.boss.max,red)
 end
 local yy=g.map.forest and v and 125 or v and 172 or 90
 local msg=g.prompt or g.message>0 and g.notice or g.phase=='evac' and (g.exitTime>0 and '正在撤离' or '进入蓝圈，守住撤离点') or t<5.5 and (g.id==1 and ((v or a.touch) and '拖动左侧移动，自动开火' or 'WASD 移动    自动开火    靠近金色秘钥') or g.map.hint)
 if g.timer then msg=string.format('核心熔毁倒计时   %.1f 秒',g.timer)
 elseif g.jammed then msg='信号干扰，消灭圈内敌人'
 elseif g.progress>0 then msg='正在连接   '..math.floor(g.progress*100)..'%'
 elseif g.cold>6 then msg=g.cold>10 and '低温损伤，返回热井' or '积寒 '..math.floor(g.cold*10)..'%    靠近热井取暖'
 elseif g.phase=='keys' and g.mode=='vent' and g.pulse>0 then msg='等待脉冲冷却，在金圈内释放'
 elseif g.phase=='keys' and g.mode=='escort' and (p.x-g.car.x)^2+(p.z-g.car.z)^2>=16 then msg='靠近勘探车，继续护送' end
 if g.cache.got and not g.map.forest then T('已找到档案',24,100,14,0xf2afff,'left',true) end
 if msg then local bw=math.min(w-34,utf8.len(msg)*15+36);D.box(w/2-bw/2,yy,bw,33,ink,0x6b7e87,193);T(msg,w/2,yy+16,15,white) end
 if g.exitTime>0 then D.bar(w/2-94,yy+37,188,10,g.exitTime/g.stats.wait,ice) end
 local y=h-80;local bw=v and 205 or 234;D.box(13,y,bw,66);D.img('pilot.jpg',19,y+6,54,54);D.line(24,y,80,y,gold,255,2.5)
 local bar=bw-77;D.bar(80,y+12,bar,19,p.shield/p.maxShield,0x23b8da);D.bar(80,y+35,bar,19,p.hp/g.stats.hp,0xe15038)
 T('护盾  '..math.floor(p.shield),88,y+21,13,white,'left',true);T('生命  '..math.ceil(p.hp),88,y+44,13,white,'left',true)
 local ww=v and 135 or 185;D.box(w-ww-13,y,ww,66);T(g.stats.weapon,w-ww+2,y+17,15,gray,'left',true)
 T(g.reload>0 and '换弹中' or (g.ammo..' / '..g.stats.mag),w-ww+2,y+42,20,gold,'left',true)
 D.bar(w-ww/2+12,y+37,ww/2-36,12,g.reload>0 and 1-g.reload/1.25 or g.ammo/g.stats.mag,ice)
 local function skill(id,tx,label,x,y,cd,c)
  D.hit(id,x-36,y-34,72,68);D.box(x-34,y-31,68,62,ink,cd>0 and 0x798798 or c,234,12)
  if cd>0 then T(string.format('%.1f',cd),x,y-10,18,gray) elseif id=='dash' then
   for j=-1,1 do local u=x+j*9;D.line(u-4,y-17,u+3,y-10,c,255,3);D.line(u+3,y-10,u-4,y-3,c,255,3) end
  else D.circle(x,y-10,11,c,225,1.4);D.poly({x+4,y-19,x-6,y-9,x,y-9,x-4,y-1,x+7,y-12,x+1,y-12},c) end
  T((a.touch or v) and label or tx..' '..label,x,y+14,13,white,nil,true)
 end
 local sx,sy=w*.5,h-49;if v or a.touch then sx=w-94;sy=h-132 end
 skill('dash','空格','冲刺',sx-39,sy,g.dash,ice);skill('pulse','E','脉冲',sx+39,sy,g.pulse,gold)
 if a.joy or a.touch or v then
  local j=a.joy or {x=80,y=h-161,dx=0,dy=0};D.circle(j.x,j.y,49,ink,96);D.circle(j.x,j.y,49,white,159,1.6);D.circle(j.x+j.dx,j.y+j.dy,18,white,165)
 end
end
return H
