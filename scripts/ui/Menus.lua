local Threats=require('ui.Threats')
local Deck=require('ui.Deck')
local Chrome=require('ui.Chrome')
local Debrief=require('ui.Debrief')
local Hub=require('ui.Hub')
local C=require('game.Career')
local D=require('ui.Draw')
local E=require('game.Expedition')
local M={};local T,B=D.text,Chrome.button
local gold,ice,white,gray,ink=D.gold,D.ice,D.white,D.gray,D.ink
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
 Deck.action('camp','进入营地',x-width*.5,start,width,52);B('guide','猎人手册',x-width*.5,start+65,width,46)
 B('music',a.save.music and '音乐开' or '音乐关',w-196,20,85,41)
 B('sound',a.save.sound and '音效开' or '音效关',w-103,20,85,41)
 local n=C.summary(a.save);if n.sites>0 then T('星印 '..n.stars..'/5     任务图鉴 '..n.found..'/25',x,start+143,15,gray) end
end
function M.render(a)
 local s=a.screen;local w,h=D.w,D.h;local cx,cy=w/2,h/2
 if s=='intel' then Threats.guide(a);return end
 if s=='title' then title(a);return elseif Hub.has(s) then Hub.draw(a);return end
 if s=='win' or s=='lost' then Debrief(a);return end
 if s=='landing' then
  Deck.stars(a.time,w,h);local sz=math.min(315,h*.42,w*.65)
  Deck.planet(a.run.map.region,cx,cy-44,sz*.5,a.time,gold)
  T((a.transit and '正在传送  ·  ' or '正在降落  ·  ')..a.run.map.name,cx,cy+sz/2,21,white,nil,true);D.bar(cx-118,cy+sz/2+32,236,9,a.progress,ice);return
 end
 if s=='guide' then art() end
 if s=='play' then return end
 D.rect(0,0,w,h,0x050c16,169);local pw=math.min(418,w-28);local x=cx-pw/2;local g=a.run
 local function panel(head,ph)
  Deck.panel(x,cy-ph/2,pw,ph,ice,243);D.line(cx-51,cy-ph/2,cx+51,cy-ph/2,ice,255,3);T(head,cx,cy-ph/2+43,26,gold,nil,true)
 end
 if s=='guide' or s=='pause' then
  if not D.tall then
   local u=w*.28
   x=w*.73-pw/2;cx=x+pw/2
   if s=='guide' then
    Deck.scene('workshop.jpg',2.2,.45)
    D.fade(w*.34,0,w*.66,h,ink,0,211)
   else
    Deck.planet(g.map.region,u,cy-48,math.min(w*.151,155),a.time,gold)
    Deck.label(g.map.name,u,cy+144,Deck.ivory,24)
    Deck.label('已搜刮 '..g.lootCount..' 件    估价 '..Chrome.number(g.value),u,cy+179,ice,17)
   end
  end
  panel(s=='guide' and '猎人手册' or '远征暂停',426)
  for i,line in ipairs({'WASD / 方向键移动，自动攻击','触屏拖动左侧，右侧释放技能','空格冲刺避险，E 释放脉冲',g and g.map.hint or '点雷达或按 M 标记路线和传送','开箱会提高警戒，地图可追踪事件'}) do
   D.diamond(x+32,cy-117+34*(i-1),4,ice);T(line,x+50,cy-117+34*(i-1),16,white,'left')
  end
  local bw=(pw-48-(s=='pause' and 16 or 8))/(s=='pause' and 3 or 2)
  B('sound',a.save.sound and '音效开' or '音效关',x+24,cy+57,bw,41)
  B('music',a.save.music and '音乐开' or '音乐关',x+32+bw,cy+57,bw,41)
  if s=='pause' then B('intel','敌情手册',x+40+2*bw,cy+57,bw,41) end
  B(s=='pause' and 'resume' or 'home',s=='pause' and '继续作战' or '返回',x+24,cy+110,pw-48,46,true)
  if s=='pause' then D.hit('ask',cx-90,cy+162,180,46);T('放弃本次远征',cx,cy+185,15,gray) end
 elseif s=='confirm' then
  panel('放弃远征？',242);T(g.secured and '仅保留一件投保秘宝，其余背包物品丢失' or '本局背包和未撤离的秘宝将丢失',cx,cy-20,17,white);B('pause','取消',x+21,cy+36,pw/2-30,48);B('camp','确认放弃',cx+6,cy+36,pw/2-30,48)
 elseif s=='ending' then
  Deck.stars(a.time,w,h);panel('五枚星印  ·  归航',466)
  for j=1,5 do D.img(E.planets.images[j]..'.png',cx+(j-3)*59-26,cy-132,52,52,1,true) end
  for i,t in ipairs({'你熄灭了最后一座航标。','沉默七十年的频道里，传来人声。','「逐光号，我们看见营地了。」','航路已重开，未寻回的秘宝仍在等你。'}) do T(t,cx,cy-28+(i-1)*40,16,i==3 and gold or white) end
  B('camp','回营继续探索',x+24,cy+143,pw-48,50,true)
 end
end
return M
