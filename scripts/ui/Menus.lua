local D=require('ui.Draw')
local E=require('game.Expedition')
local M={};local T,B=D.text,D.button
local gold,ice,white,gray,ink=D.gold,D.ice,D.white,D.gray,D.ink
local function sky(t)
 local w,h=D.w,D.h;D.rect(0,0,w,h,0x060f20);D.glow(w*.34,h*.48,w*.55,0x194582,122);D.glow(w*.64,h*.92,w*.46,0x542270,80)
 for i=1,215 do local x=(i*149.72)%w;local y=(i*i*38.43)%h;D.circle(x,y,.45+i%4*.23,0xc9efff,100+72*math.sin(t+i)) end
end
local function art()
 local w,h=D.w,D.h;local ih=math.max(h,w*9/16);local iw=ih*16/9
 if D.tall then
  D.rect(0,0,w,h,ink);ih=math.max(w/1.1,h*.62);iw=ih*16/9;D.img('horizon.jpg',w-iw,0,iw,ih);D.fade(0,ih*.52,w,ih*.48,ink,0,255,true)
 else D.img('horizon.jpg',(w-iw)*.63,(h-ih)*.5,iw,ih);D.fade(0,0,w*.4,h,0x071120,202,0) end
end
local function title(a)
 local w,h,v=D.w,D.h,D.tall;art();local x=v and w*.5 or w*.189;local y=v and h*.535 or h*.338
 local k=v and 272 or math.min(w*.327,360);local lw=k*.46
 D.glow(x,y,k*.66,0xe0803a,33)
 for _,i in ipairs({-1,1}) do
  D.line(x+i*24,y-64,x+i*lw*.86,y-64,gold,211,1.6);D.line(x+i*39,y-69,x+i*lw*.73,y-69,ice,170,1.5)
 end
 D.diamond(x,y-64,15,0x152e41,255,gold);D.diamond(x,y-64,8,ice)
 D.img('logo.png',x-k*.5,y-48,k,96,1,true)
 T('星 际 秘 藏 猎 人',x,y+66,17,gold,nil,true)
 local start=v and y+97 or y+121;local width=v and 234 or 249
 B('map','前往星图',x-width*.5,start,width,52,true);B('guide','猎人手册',x-width*.5,start+65,width,46)
 B('sound',a.save.sound and '音效开' or '音效关',w-103,20,85,41)
 if a.save.sun+a.save.void>0 then T('已带回 '..(a.save.sun+a.save.void)..' 件秘宝',x,start+143,15,gray) end
end
local function map(a)
 local w,h,v=D.w,D.h,D.tall;sky(a.time);local idx=a.id;local m=E.planets[idx];local unlocked=a.save.sun>0
 B('home','返回',18,16,80,43);T('远征星图',w/2,38,25,white,nil,true)
 local pw=v and math.min(388,w-28) or 310;local ph=v and 302 or 418;local x=v and (w-pw)/2 or w-pw-45;local y=v and h-20-ph or h/2-ph/2+20
 local sw=v and w or x;local sy=v and (y+30)/2 or h*.48
 for i=1,4 do D.circle(sw*.49,sy,sw*(.18+.091*i),0x5496bc,60,1,sw*(.058+.039*i)) end
 local r=math.min(sw*.174,v and 85 or 137);local a1=sw*.28;local a2=sw*.744;local dy=v and 19 or 51
 for j=0,26 do local f=j/26;D.circle(a1+(a2-a1)*f,sy+dy-2*dy*f,2,unlocked and ice or gray,154) end
 for i=1,2 do
  local active=idx==i;local cx,cy=i==1 and a1 or a2,i==1 and sy+dy or sy-dy;local radius=r*(active and 1 or .79)
  D.glow(cx,cy,radius*1.46,i==1 and gold or ice,84);D.img(i==1 and 'sand.png' or 'ice.png',cx-radius,cy-radius,radius*2,radius*2,i==2 and not unlocked and .57 or 1,true)
  if active then
   D.circle(cx,cy,radius+5,gold,205,1.5);D.circle(cx,cy,radius+10,gold,78,1)
   for j=0,3 do local t=a.time*.22+j*1.571;D.diamond(cx+math.cos(t)*(radius+6),cy+math.sin(t)*(radius+6),5,gold) end
  end
  D.hit('planet'..i,cx-radius,cy-radius,radius*2,2*radius+37)
  T(E.planets[i].name,cx,cy+radius+29,18,active and gold or gray,nil,true)
  if i==2 and not unlocked then T('撤离后开放',cx,cy+radius+51,13,gray) end
 end
 D.box(x,y,pw,ph,0x0d1e30,0x537b96,240,16);D.line(x+21,y,x+103,y,ice,255,3)
 T(m.name,x+24,y+34,25,gold,'left',true);T(m.world,x+pw-24,y+34,15,gray,'right')
 if not v then
  if idx==1 then D.img('desert.jpg',x+23,y+62,pw-46,127) else D.glow(x+pw/2,y+122,97,ice,92);D.img('ice.png',x+pw/2-66,y+54,132,132,1,true) end
 end
 local by=y+(v and 67 or 204)
 T('回收三枚秘钥，击败'..m.boss,x+23,by+10,16,white,'left');T('拾取秘宝，返回降落点',x+23,by+36,16,white,'left')
 D.line(x+23,by+59,x+pw-23,by+59,gray,74)
 D.img(m.icon..'.png',x+23,by+68,56,63,1,true);T(m.loot..'  × '..a.save[m.icon],x+93,by+83,17,gold,'left',true)
 T(idx==1 and '首次带回  步枪伤害 +4' or '首次带回  护盾上限 +20',x+93,by+108,14,ice,'left')
 if idx==1 or unlocked then B('launch','降落出击',x+21,y+ph-66,pw-42,46,true) else T('先从金沙遗迹撤离',x+pw/2,y+ph-42,18,gold) end
end
function M.render(a)
 local s=a.screen;local w,h=D.w,D.h;local cx,cy=w/2,h/2
 if s=='title' then title(a);return elseif s=='map' then map(a);return end
 if s=='landing' then
  sky(a.time);local sz=math.min(292,h*.42,w*.65)
  D.glow(cx,cy-44,sz*.76,ice,95);D.img(a.id==1 and 'sand.png' or 'ice.png',cx-sz/2,cy-44-sz/2,sz,sz,1,true)
  T('正在降落  ·  '..a.run.map.name,cx,cy+sz/2,21,white,nil,true);D.bar(cx-118,cy+sz/2+32,236,9,a.progress,ice);return
 end
 if s=='guide' then art() end
 if s=='play' then return end
 D.rect(0,0,w,h,0x050c16,169);local pw=math.min(418,w-28);local x=cx-pw/2;local g=a.run
 local function panel(head,ph)
  D.box(x,cy-ph/2,pw,ph,0x102033,0x7197ac,245,16);D.line(cx-51,cy-ph/2,cx+51,cy-ph/2,ice,255,3);T(head,cx,cy-ph/2+43,26,gold,nil,true)
 end
 if s=='guide' or s=='pause' then
  panel(s=='guide' and '猎人手册' or '远征暂停',426)
  for i,line in ipairs({'WASD / 方向键移动，自动射击','触屏拖动左侧，右侧释放技能','空格冲刺避险，E 释放脉冲','收齐三枚秘钥，躲开巨像红圈','拾取秘宝，在降落点守住两秒'}) do
   D.diamond(x+32,cy-117+34*(i-1),4,ice);T(line,x+50,cy-117+34*(i-1),16,white,'left')
  end
  B('sound',a.save.sound and '音效开' or '音效关',x+24,cy+57,pw-48,41)
  B(s=='pause' and 'resume' or 'home',s=='pause' and '继续作战' or '返回',x+24,cy+110,pw-48,46,true)
  if s=='pause' then D.hit('ask',cx-90,cy+162,180,46);T('放弃本次远征',cx,cy+185,15,gray) end
 elseif s=='confirm' then
  panel('放弃远征？',242);T('本局未撤离的秘宝将丢失',cx,cy-20,17,white);B('pause','取消',x+21,cy+36,pw/2-30,48);B('map','确认放弃',cx+6,cy+36,pw/2-30,48)
 elseif s=='win' or s=='lost' then
  local won=s=='win';panel(won and '撤离成功' or '远征失败',440)
  if won then
   D.glow(cx,cy-72,103,gold,130);D.img(g.map.icon..'.png',cx-70,cy-134,140,118,1,true)
   T(g.map.loot..'  +1',cx,cy+10,21,gold,nil,true)
   T(a.bonus,cx,cy+43,16,ice)
  else
   D.img('pilot.jpg',cx-47,cy-130,94,94);T('信号中断，秘宝未带回',cx,cy+6,19,white);T('用石柱挡住射击，冲刺躲开红圈',cx,cy+42,15,gray)
  end
  T(string.format('用时 %02d:%02d     击毁 %d     秘钥 %d/3',g.elapsed//60,math.floor(g.elapsed%60),g.kills,g.count),cx,cy+85,16,gray)
  B(won and 'next' or 'launch',won and '返回星图' or '再次降落',x+24,cy+117,pw-48,48,true)
  D.hit('home',cx-88,cy+172,176,43);T('返回标题',cx,cy+192,15,gray)
 end
end
return M
