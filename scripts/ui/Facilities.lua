local D=require('ui.Draw')
local C=require('game.Career')
local A=require('game.Atlas')
local U=require('ui.Deck')
local K=require('ui.Chrome')
local Weapon=require('ui.Armory')
local gold,ice,white,gray,ink=U.gold,U.cyan,U.white,U.gray,U.ink
local T,B=D.text,K.button
local min,max,sin,cos=math.min,math.max,math.sin,math.cos
local M={}

local function offer(a,act,i,x,y,w,h,caption)
 local q,msg=C.quote(a.save,act,i)
 if not q then
  T(msg,x+w/2,y+h/2,min(15,(w-4)/utf8.len(msg)),gray)
  return
 end
 local label=caption or q.cost
 if q.error then
  B(act..i,label,x,y,w,h)
 else B(act..i,label,x,y,w,h,true) end
end

local function mods(a,x,y,w,h,ship)
 local s=a.save;local stat=C.stats(s)
 local values={26+(s.sun>0 and 4 or 0)+4*s.u1+2*C.summary(s).sets,stat.hp,stat.shield,3+s.u4,stat.regen,stat.wait}
 local cap=ship and 3 or 5
 local step=(h-45)/3
 U.panel(x,y,w,h)
 T(ship and '舰载模块' or '装备强化',x+16,y+23,18,gold,'left',true)
 T('信用点  /  合金',x+w-15,y+23,13,gray,'right')
 for j=1,3 do
  local i=ship and j+3 or j
  local n=s['u'..i];local d=C.mods[i];local v=values[i]
  local q=C.quote(s,'upgrade',i)
  local top=y+45+(j-1)*step
  local function fmt(b) return i==6 and string.format('%.2f 秒',b) or tostring(b) end
  U.rule(x+13,top,w-26)
  T(d[1]..'  '..n..' / '..cap,x+16,top+step*.23,min(17,step*.225),white,'left',true)
  if q then T(q.price..'  /  '..q.metal,x+w-16,top+step*.23,14,gold,'right') end
  T(d[2]..'  '..fmt(v)..(q and ' → '..fmt(v+d[3]) or ''),x+16,top+step*.56,min(15,step*.19),ice,'left')
  U.pips(x+16,top+step*.79,w-138,n,cap,ice)
  local bh=min(43,step*.48)
  offer(a,'upgrade',i,x+w-100,top+step*.66-bh/2,85,bh,'升级')
 end
end
local function roster(a,x,y,w,h)
 local s=a.save;local cols=w>=520 and 9 or 3
 local cw=(w-16)/cols;local ch=(h-16)/(9/cols)
 U.panel(x,y,w,h,nil,240)
 for i,g in ipairs(C.weapons) do
  local u=x+8+((i-1)%cols)*cw;local v=y+8+((i-1)//cols)*ch
  local active=s.gun==i;local owned=i==1 or s['own'..i]>0
  D.box(u+3,v+3,cw-6,ch-6,active and 0x483b27 or 0x0e1b29,active and gold or owned and 0x668698 or 0x364b60,240,6)
  local label=cw>=77
  local mid=v+ch*.5-(label and 8 or 0)
  D.glow(u+cw/2,mid,cw*.43,active and gold or g[8],active and 98 or 47)
  if cols==9 then
   local size=min(cw-12,ch-(label and 24 or 10))
   D.img('objects/weapon'..i..'.png',u+cw/2-size/2,mid-size/2,size,size,1,true)
  else Weapon(i,u+cw/2,mid,cw-17,ch-30) end
  if label then T(g[1],u+cw/2,v+ch-14,min(15,(cw-10)/utf8.len(g[1])),active and gold or owned and white or gray,nil,true) end
  if active then D.diamond(u+12,v+12,4.5,gold)
  else
   D.hit(owned and 'equip'..i or 'shopgun'..i,u+3,v+3,cw-6,ch-6)
   if not owned then
    D.circle(u+cw-14,v+13,6,ink,245);D.circle(u+cw-14,v+11,3,gray,255,1.4);D.rect(u+cw-18,v+11,8,6,gray)
   end
  end
 end
end
local function specs(a,cx,y,width)
 local g=C.weapons[a.save.gun];local st=C.stats(a.save)
 U.label(g[1],cx,y,gold,24)
 U.label(st.ammo..'    ·    '..g[6],cx,y+28,white,15)
 local values={{'单击伤害',st.dmg},{'射程',st.range..' 米'},{'间隔',string.format('%.2f 秒',st.delay)}}
 for j,k in ipairs(values) do
  local u=cx+(j-2)*width/3
  T(k[1],u,y+59,13,gray);T(tostring(k[2]),u,y+81,17,ice,nil,true)
 end
end
function M.gear(a)
 local w,h,t,bar,area=U.layout()
 local gun=a.save.gun
 local tint=C.weapons[gun][8]
 D.rect(0,0,w,h,ink)
 if t then
  local rh=min(225,area*.32);local mh=min(306,area*.43)
  local ah=area-rh-mh-28
  local x,_,iw=U.stage('armory',0,bar,w,ah+18,.358,.667,.5,.69,1.32)
  local cx=x+iw*.358
  D.fade(0,bar+ah*.51,w,ah*.49+18,ink,0,255,true)
  D.glow(cx,bar+ah*.39,ah*.6,tint,84)
  Weapon(gun,cx,bar+ah*.39,min(w*.78,ah*1.8),ah*.67)
  U.label(C.weapons[gun][1]..'   ·   伤害 '..C.damage(a.save,gun),w/2,bar+ah-12,gold,17)
  roster(a,12,bar+ah+4,w-24,rh)
  mods(a,12,h-mh-12,w-24,mh,false)
 else
  local right=min(409,w*.335);local rx=w-right-22
  local x,y,iw,ih=U.stage('armory',0,bar,w,area,.358,.667,.33,.64)
  local cx=x+.358*iw;local pad=y+ih*.666
  local cy=bar+(pad-bar)*.54
  D.fade(rx-105,bar,right+127,area,0x05121d,0,189)
  D.fade(0,h-174,w,174,ink,0,191,true)
  D.glow(cx,cy,area*.43,tint,91)
  D.circle(cx,pad,iw*.099,tint,138,1.25,ih*.038)
  D.circle(cx,pad,iw*.075,tint,155,1.35,ih*.027)
  U.dust(a.time,rx,h,tint)
  Weapon(gun,cx,cy+sin(a.time*1.75)*3,min(rx*.65,iw*.422),(pad-bar)*.76)
  local total=1;for i=2,#C.weapons do total=total+a.save['own'..i] end
  local rh=min(128,max(92,rx*.134))
  local py=h-rh-18
  D.fade(0,py-39,rx,38,ink,0,205,true)
  U.label('武器库   '..total..' / 9',25,py-16,gold,17,'left')
  U.label('地图可搜武器   ·   仓库战备可换甲',rx-24,py-16,white,14,'right')
  roster(a,16,py,rx-33,rh)
  local wh=min(area-42,538);local sy=bar+(area-wh)/2
  U.panel(rx,sy,right,130,tint,231)
  specs(a,rx+right/2,sy+25,right-20)
  mods(a,rx,sy+144,right,wh-144,false)
 end
end

function M.ship(a)
 local w,h,t,bar,area=U.layout()
 local mw=t and w-24 or min(406,w*.36);local mh=t and min(344,area*.56) or min(area-60,460)
 local mx=t and 12 or w-mw-24;local my=t and h-mh-12 or bar+(area-mh)/2
 local sh=t and my-bar or area
 D.rect(0,0,w,h,ink)
 local x,y,iw,ih=U.stage('hangar',0,bar,w,sh,.37,.57,t and .5 or .324,.56)
 local center=x+iw*.37
 D.fade(0,bar,w,sh*.34,ink,158,0,true)
 D.fade(0,bar+sh*.72,w,sh*.28,ink,0,244,true)
 if not t then D.fade(mx-99,bar,mw+125,area,ink,0,191) end
 U.dust(a.time,w,h,gold)
 U.label('逐 光 号',center,bar+(t and 23 or 48),U.ivory,t and 21 or 30)
 local marks={{.235,.566,'前舱',.213},{.361,.588,'货舱',.351},{.532,.565,'引擎',.556}}
 for i,p in ipairs(marks) do
  local px,py=x+iw*p[1],y+ih*p[2];local c=i==3 and gold or ice
  local tx=x+iw*p[4];local ty=bar+sh*.345
  D.line(px,py,tx,ty+10,c,216,1.3)
  D.circle(px,py,6,c,238,1.3);D.circle(px,py,3,c);D.glow(px,py,19+3*sin(a.time*2+i),c,165)
  D.box(tx-28,ty-14,56,27,ink,c,209,5);T(p[3],tx,ty,t and 13 or 15,c,nil,true)
 end
 local stat=C.stats(a.save)
 local line='返航  '..(3+a.save.u4)..' 合金     回盾  '..stat.regen..'/秒     撤离  '..string.format('%.2f 秒',stat.wait)
 U.label(line,center,bar+sh-(t and 21 or 42),ice,t and 14 or 17)
 mods(a,mx,my,mw,mh,true)
end

local function armList(a,x,y,w,h)
 local s=a.save;local melee=a.arms==2
 U.panel(x,y,w,h)
 K.tab('arms1','热武器',x+8,y+3,w/2-8,43,not melee)
 K.tab('arms2','冷兵器',x+w/2,y+3,w/2-8,43,melee)
 local step=(h-55)/5
 for n=1,(melee and 3 or 5) do
  local i=melee and n+6 or n+1;local d=C.weapons[i];local top=y+49+(n-1)*step
  if a.wantGun==i then D.fade(x+5,top,w-10,step,gold,67,0);D.line(x+4,top,x+4,top+step,gold,245,3) end
  local ww=min(77,w*.21)
  D.glow(x+ww/2+9,top+step/2,ww*.68,d[8],72)
  Weapon(i,x+ww/2+8,top+step/2,ww,step-9)
  local lx=x+ww+13
  T(d[1],lx,top+step*.32,16,d[8],'left',true)
  local note=step>67 and d[6] or C.ammo[i]..' · '..C.damage(s,i)..'伤'
  if step>67 and w>=360 then T(C.damage(s,i)..' 伤',x+w-108,top+step*.32,13,gray,'right') end
  T(note,lx,top+step*.70,min(13,(w-ww-124)/utf8.len(note)),gray,'left')
  if s.gun==i then T('已装备',x+w-54,top+step*.5,15,ice)
  elseif s['own'..i]==1 then B('equip'..i,'装备',x+w-94,top+step*.5-20,82,40)
  else offer(a,'buy',i,x+w-94,top+step*.5-20,82,40,tostring(d[7])..' 币') end
  if n<5 then U.rule(x+13,top+step,w-26) end
 end
 if melee then
  T('近身自动挥击   ·   无需换弹',x+w/2,y+h-step*1.24,16,ice)
  T('共享武器组件强化等级',x+w/2,y+h-step*.68,14,gray)
 end
end
local function exchange(a,x,y,w,h,t)
 local r=a.region;local s=a.save
 U.panel(x,y,w,h,gold)
 local center=x+w/2
 local yy=y+(t and 23 or 31)
 B('region'..((r+3)%5+1),'‹',x+10,yy-18,38,36)
 B('region'..(r%5+1),'›',x+w-48,yy-18,38,36)
 T(A.worlds[r]..' · 珍藏',center,yy,17,U.ivory,nil,true)
 local k=t and min(84,h-49) or min(145,h*.37)
 local u=t and x+57 or center;local v=t and y+h*.64 or y+h*.415
 D.glow(u,v,k*.88,gold,145)
 if not t then U.orbit(u,v,k*.514,a.time,gold) end
 D.img('objects/buy'..r..'.png',u-k/2,v-k/2,k,k,1,true)
 if t then
  T(A.items[r]..'   '..C.set(s,r)..'/5',x+102,y+60,16,gold,'left',true)
  offer(a,'collect',r,x+99,y+h-48,w-110,40)
 else
  T(A.items[r],center,y+h*.666,21,gold,nil,true)
  T('本星图鉴   '..C.set(s,r)..' / 5',center,y+h*.77,14,gray)
  offer(a,'collect',r,x+13,y+h-58,w-26,43)
 end
end
function M.shop(a)
 local w,h,t,bar,area=U.layout()
 local width=t and w-24 or min(w*.352,415)
 D.rect(0,0,w,h,ink)
 if t then
  local ah=min(338,area*.492);local eh=min(142,area*.211)
  local bottom=h-ah-eh-81
  U.stage('market',0,bar,w,bottom-bar+20,.498,.353,.54,.45,1.32)
  D.fade(0,bar,w*.61,bottom-bar+20,ink,172,0)
  U.label('黑市 · 洛恩',22,bottom-28,U.ivory,16,'left')
  armList(a,12,bottom,width,ah)
  exchange(a,12,h-eh-71,width,eh,true)
  K.button('supply0','5 合金    ·    100 信用点',12,h-59,width,45)
 else
  local side=min(273,w*.244);local x=w-side-22;local left=width+22
  local center=(left+x)/2;local height=area-54
  U.stage('market',0,bar,w,area,.5,.44,center/w,.456,1.17)
  D.fade(0,bar,left+64,area,ink,214,0);D.fade(x-61,bar,w-x+61,area,ink,0,214)
  D.fade(0,h-142,w,142,ink,0,249,true)
  U.dust(a.time,w,h,gold)
  armList(a,22,bar+27,width,height)
  U.label('夜市掮客 · 洛恩',center,h-75,gold,21)
  U.label('购入武器后自动装备',center,h-43,white,15)
  exchange(a,x,bar+27,side,height-94,false)
  U.panel(x,h-108,side,81)
  D.img('relics/114.png',x+9,h-93,48,48,1,true)
  T('合金 × 5',x+61,h-68,15,ice,'left',true)
  offer(a,'supply',0,x+side-94,h-88,82,41,'100 币')
 end
end

function M.skills(a)
 local w,h,t,bar,area=U.layout()
 local s=a.save;local count=C.summary(s).points
 local gap=t and 8 or 20;local ww=t and (w-32)/2 or min(w*.278,338)
 local py=bar+(t and min(206,area*.31) or 66)
 local step=(h-py-(t and 65 or 75))/3
 D.rect(0,0,w,h,ink)
 if t then
  U.stage('training',0,bar,w,py-bar+20,.5,.353,.5,.45,1.50)
  D.fade(0,py-78,w,98,ink,0,255,true)
 else
  U.stage('training',0,bar,w,area,.5,.353,.5,.353)
  D.fade(0,h-119,w,119,ink,0,215,true)
  D.fade(0,bar,w*.4,area,ink,202,0);D.fade(w*.6,bar,w*.4,area,ink,0,203)
  D.fade(0,bar,w,75,ink,198,0,true)
 end
 U.label('可用技能点  '..count,w/2,py-(t and 24 or 31),gold,21)
 local colors={gold,ice,0xdbacff}
 for i,d in ipairs(C.skills) do
  local col=(i-1)%2;local row=(i-1)//2;local c=colors[row+1]
  local x=col==0 and (t and 12 or 23) or w-ww-(t and 12 or 23)
  local y=py+row*step;local ch=step-gap
  local n=s['s'..i]
  if not t then
   local z=col==0 and x+ww or x
   local u=w*(col==0 and .39 or .61);local cy=y+ch*.5
   D.line(z,cy,u,cy,c,118,1.4)
   D.line(u,cy,w*.5,bar+area*.353,c,80,1.3)
   D.glow(u,cy,16,c,180);D.diamond(u,cy,5,c,222,ink)
  end
  U.panel(x,y,ww,ch,c)
  local sz=t and min(49,ch*.34) or min(ch*.61,68)
  local iy=t and y+ch*.07 or y+(ch-sz)/2
  D.img('talent'..i..'.jpg',x+9,iy,sz,sz)
  local u=x+sz+17
  T(d[1]..'  '..n..'/2',u,y+(t and ch*.21 or ch*.24),t and 15 or 19,c,'left',true)
  T(d[2],t and x+ww/2 or u,y+ch*.49,t and 14 or 15,white,t and 'center' or 'left')
  if t then U.pips(u,y+ch*.33,ww-sz-34,n,2,c) end
  local bh=t and min(36,ch-61) or min(37,ch*.33)
  offer(a,'learn',i,t and x+10 or u,y+ch-bh-(t and 5 or 7),t and ww-20 or ww-sz-32,bh,'学习 · 1 点')
 end
 if not t then
  D.circle(w/2,bar+area*.353,20,ink,220);D.circle(w/2,bar+area*.353,20,ice,204,1.7)
  D.diamond(w/2,bar+area*.353,12,ice);D.diamond(w/2,bar+area*.353,6,ink)
 end
 local resetX=t and w-144 or w/2+45
 U.label('首通一处获得 1 点',t and 18 or w/2-40,h-38,white,15,t and 'left' or 'right')
 offer(a,'reset',0,resetX,h-59,t and 130 or 153,42,'免费重置')
end
return M
