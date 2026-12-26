-- Shared scenic layers and sheet metal fittings for the camp facilities.
local D=require('ui.Draw')
local K=require('ui.Chrome')
local A=require('game.Atlas')
local U={gold=0xffda88,cyan=0x93e4f2,ivory=0xffedc3,white=0xf5f6ee,gray=0xb0c6d0,ink=0x0c1926}
local min,max,cos,sin,pi=math.min,math.max,math.cos,math.sin,math.pi
local T=D.text
local titles={camp='暮沙营地',map='远征星图',board='悬赏任务',vault='任务图鉴',ship='逐光号',gear='装备工坊',skills='猎人技能',shop='黑市商店'}
local field={{'map','远征星图'},{'board','悬赏任务'},{'vault','任务图鉴'},{'stash','仓库'}}
local base={{'gear','装备工坊'},{'shop','黑市商店'},{'ship','逐光号'},{'skills','猎人技能'}}
local camp={{'map','远征星图'},{'stash','营地仓库'},{'board','悬赏任务'},{'vault','任务图鉴'}}
local facilities={gear=true,shop=true,skills=true,ship=true}
U.titles=titles
function U.bar(a)
 local home=a.screen=='camp'
 local section=home and '暮沙营地' or facilities[a.screen] and '出击整备' or '远征中心'
 K.header(a,D.w,D.h,D.w<750,false,section,home and camp or facilities[a.screen] and base or field,
  home and 'home' or 'camp',home and '返回标题' or '返回营地')
end
function U.layout()
 local mobile=D.w<750
 local top=mobile and 97 or min(76,D.h*.122)
 return D.w,D.h,mobile,top,D.h-top
end
function U.cover(file,ratio,x,y,w,h,ax,ay,alpha)
 local iw=max(w,h*ratio);local ih=iw/ratio
 nvgSave(D.vg);nvgScissor(D.vg,x,y,w,h)
 D.img(file,x+(w-iw)*(ax or .5),y+(h-ih)*(ay or .5),iw,ih,alpha)
 nvgRestore(D.vg)
 return x+(w-iw)*(ax or .5),y+(h-ih)*(ay or .5),iw,ih
end
function U.scene(file,ratio,ax,ay)
 local w,h=D.w,D.h
 D.rect(0,0,w,h,U.ink)
 U.cover(file,ratio,0,0,w,h,ax,ay)
 D.fade(0,0,w,h*.32,0x071421,166,0,true)
 D.fade(0,h*.52,w,h*.48,0x05111c,0,230,true)
end
function U.dust(time,w,h,col)
 for i=1,32 do
  local x=(i*162.71+time*3)%w;local y=(i*i*81.36-time*5)%h
  local k=sin(i*1.87+time)
  D.glow(x,y,3.6+k,col,65+50*k);D.circle(x,y,.85+k*.35,col,126+k*88)
 end
end
function U.panel(x,y,w,h,accent,alpha)
 local c=accent or U.cyan
 D.box(x-2,y-2,w+4,h+5,0x07101b,0x1e3443,155,13)
 D.box(x,y,w,h,0x102334,accent or 0x65889b,alpha or 237,11)
 D.fade(x+3,y+3,w-6,min(103,h*.64),0x517992,66,0,true)
 D.line(x+10,y,x+min(55,w*.4),y,c,235,2.2)
 D.line(x,y+10,x+10,y,c,220,1.7)
 D.line(x+w-10,y+h,x+w-min(55,w*.4),y+h,c,208,1.8)
 D.line(x+w,y+h-10,x+w-10,y+h,c,198,1.7)
end
function U.rule(x,y,w,c)
 D.line(x,y,x+w,y,c or U.cyan,75,1)
end
function U.label(text,x,y,col,size,align)
 T(text,x+1,y+2,size,0x050b13,align,true,215)
 T(text,x,y,size,col,align,true)
end
function U.action(id,label,x,y,w,h,enabled)
 if enabled==false then K.button(nil,label,x,y,w,h);return end
 D.hit(id,x,y,w,h)
 D.glow(x+w*.5,y+h*.55,w*.52,0xf4b347,40)
 D.box(x,y,w,h,0xbc7824,0xffe2a2,255,8)
 D.fade(x+3,y+2,w-6,h-4,0xffd987,255,93,true)
 D.line(x+7,y+3,x+w-7,y+3,0xfff7d4,236,1.6)
 D.line(x+8,y+h-3,x+w-8,y+h-3,0x67350e,150)
 if w>=176 then
  for i=1,2 do
   local u=x+w-38+i*7
   D.line(u,y+h*.35,u+6,y+h*.5,0x654019,225,2)
   D.line(u+6,y+h*.5,u,y+h*.65,0x654019,225,2)
  end
 end
 T(label,x+w/2,y+h*.49,min(20,h*.43,(w-14)/utf8.len(label)),0x35210d,nil,true)
end
function U.pips(x,y,w,n,cap,color)
 local len=(w-4*(cap-1))/cap
 for i=1,cap do
  local u=x+(i-1)*(len+4)
  D.rect(u,y,len,6,0x06101c)
  D.rect(u+1,y+1,len-2,4,i<=n and color or 0x345062)
  if i<=n then D.rect(u+1,y+1,len-2,1,U.white,140) end
 end
end
function U.orbit(x,y,r,t,c)
 D.circle(x,y,r,c,112,1);D.circle(x,y,r+5,c,64,1)
 for j=1,32 do
  local b=pi*j/16+t*.08;local l=j%4==0 and 6 or 2
  D.line(x+cos(b)*r,y+sin(b)*r,x+cos(b)*(r+l),y+sin(b)*(r+l),c,177,1.25)
  if j%8==0 then D.diamond(x+cos(b)*(r+5),y+sin(b)*(r+5),4,c) end
 end
end
function U.planet(i,x,y,r,t,accent)
 local c=accent or U.cyan
 D.glow(x,y,r*1.57,c,100)
 D.img(A.images[i]..'.png',x-r,y-r,2*r,2*r,1,true)
 U.orbit(x,y,r+1,t,c)
end
-- Pan a native 1478 × 672 illustration to put a painted feature at a
-- screen-space anchor without stretching. Return its transform for hit tests.
function U.stage(name,x,y,w,h,fx,fy,tx,ty,zoom)
 local iw=max(w,h*1478/672)*(zoom or 1);local ih=iw*672/1478
 local u=x+max(w-iw,min(0,w*tx-iw*fx))
 local v=y+max(h-ih,min(0,h*ty-ih*fy))
 nvgSave(D.vg);nvgScissor(D.vg,x,y,w,h)
 D.img('scenes/'..name..'.jpg',u,v,iw,ih)
 nvgRestore(D.vg)
 return u,v,iw,ih
end
function U.stars(t,w,h)
 U.stage('bridge',0,0,w,h,.5,.5,.5,.5)
 D.rect(0,0,w,h,0x031122,85)
 U.dust(t,w,h,0x90dfff)
end
function U.sites(a,x,y,w,h)
 local tw=w/5
 for i=1,5 do
  local active=i==a.region;local u=x+(i-.5)*tw
  D.hit('region'..i,u-tw*.5,y,tw,h)
  if active then
   D.fade(u-tw*.45,y,tw*.9,h,U.gold,0,69,true)
   D.line(u-tw*.42,y+h,u+tw*.42,y+h,U.gold,255,2)
  end
  local r=min(tw*.34,(h-23)/2)
  D.img(A.images[i]..'.png',u-r,y+h-r*2-23,2*r,2*r,active and 1 or .76,true)
  T(A.worlds[i],u,y+h-11,min(15,tw/4.2),active and U.gold or U.white,nil,active)
 end
end
return U
