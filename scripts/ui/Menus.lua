local Cargo=require('ui.Cargo')
local Treasure=require('game.Treasure')
local Hub=require('ui.Hub')
local C=require('game.Career')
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
 B('camp','进入营地',x-width*.5,start,width,52,true);B('guide','猎人手册',x-width*.5,start+65,width,46)
 B('sound',a.save.sound and '音效开' or '音效关',w-103,20,85,41)
 local n=C.summary(a.save);if n.sites>0 then T('星印 '..n.stars..'/5     任务图鉴 '..n.found..'/25',x,start+143,15,gray) end
end
function M.render(a)
 local s=a.screen;local w,h=D.w,D.h;local cx,cy=w/2,h/2
 if s=='title' then title(a);return elseif Hub.has(s) then sky(a.time);Hub.draw(a);return end
 if s=='landing' then
  sky(a.time);local sz=math.min(292,h*.42,w*.65)
  D.glow(cx,cy-44,sz*.76,ice,95);D.img(E.planets.images[a.run.map.region]..'.png',cx-sz/2,cy-44-sz/2,sz,sz,1,true)
  T((a.transit and '正在传送  ·  ' or '正在降落  ·  ')..a.run.map.name,cx,cy+sz/2,21,white,nil,true);D.bar(cx-118,cy+sz/2+32,236,9,a.progress,ice);return
 end
 if s=='guide' then art() end
 if s=='play' then return end
 D.rect(0,0,w,h,0x050c16,169);local pw=math.min(418,w-28);local x=cx-pw/2;local g=a.run
 local function panel(head,ph)
  D.box(x,cy-ph/2,pw,ph,0x102033,0x7197ac,245,16);D.line(cx-51,cy-ph/2,cx+51,cy-ph/2,ice,255,3);T(head,cx,cy-ph/2+43,26,gold,nil,true)
 end
 if s=='guide' or s=='pause' then
  panel(s=='guide' and '猎人手册' or '远征暂停',426)
  for i,line in ipairs({'WASD / 方向键移动，自动射击','触屏拖动左侧，右侧释放技能','空格冲刺避险，E 释放脉冲',g and g.map.hint or '点雷达或按 M 标记路线和传送','搜物资箱，按 B 或点背包带货撤离'}) do
   D.diamond(x+32,cy-117+34*(i-1),4,ice);T(line,x+50,cy-117+34*(i-1),16,white,'left')
  end
  B('sound',a.save.sound and '音效开' or '音效关',x+24,cy+57,pw-48,41)
  B(s=='pause' and 'resume' or 'home',s=='pause' and '继续作战' or '返回',x+24,cy+110,pw-48,46,true)
  if s=='pause' then D.hit('ask',cx-90,cy+162,180,46);T('放弃本次远征',cx,cy+185,15,gray) end
 elseif s=='confirm' then
  panel('放弃远征？',242);T('本局背包和未撤离的秘宝将丢失',cx,cy-20,17,white);B('pause','取消',x+21,cy+36,pw/2-30,48);B('camp','确认放弃',cx+6,cy+36,pw/2-30,48)
 elseif s=='win' or s=='lost' then
  local won=s=='win';panel(won and '撤离成功' or '远征失败',506)
  if won then
   local r=a.reward
   if g.cargoOnly then
    local high
    for id in pairs(g.bag) do
     local item=Treasure.items[id]
     if not high or item.price>high.price then high=item end
    end
    Cargo.icon(high,cx,cy-122,110)
    T(high.name..'   ·   '..high.price..' 信用点',cx,cy-46,19,high.color,nil,true)
    T('入库 '..g.lootCount..' 件    总估价 '..g.value,cx,cy-5,19,gold,nil,true)
    T('额外信用点 +'..r.coins..'    合金 +'..r.metal,cx,cy+32,16,ice)
    T('搜刮物已入库，本次未完成关卡任务',cx,cy+71,15,gray)
   else
   D.glow(cx,cy-123,99,gold,123);D.img(g.map.icon..'.png',cx-65,cy-175,130,111,1,true)
   T(g.map.loot..'  +1'..(r.first and '     技能点 +1' or ''),cx,cy-40,20,gold,nil,true)
   T('信用点 +'..r.coins..'     合金 +'..r.metal..'    密藏 '..g.opened..'/8',cx,cy-4,17,ice)
   T('入库 '..g.lootCount..' 件    估价 '..r.treasure..' 信用点',cx,cy+23,16,gold,nil,true)
   T(g.map.story,cx,cy+49,math.min(15,(pw-32)/utf8.len(g.map.story)),white)
   T(r.first and (a.id==1 and '伤害 +4   ·   已开放霜裂冰原' or a.id==3 and '护盾 +20   ·   已开放菌光深林' or '新委托奖励可领取') or '战利品已入库',cx,cy+73,16,gold)
   end
  else
   D.img('pilot.jpg',cx-47,cy-130,94,94);T(g.timeout and '核心熔毁，撤离超时' or '未带回 '..g.lootCount..' 件搜刮物',cx,cy+6,19,white);T(g.map.hint,cx,cy+42,15,gray)
  end
  T(string.format('用时 %02d:%02d     击毁 %d',g.elapsed//60,math.floor(g.elapsed%60),g.kills),cx,cy+111,16,gray)
  B(won and 'next' or 'launch',won and (a.reward.ending and '接收归航信号' or '返回营地') or '再次降落',x+24,cy+143,pw-48,48,true)
  if not won then D.hit('camp',cx-88,cy+193,176,49);T('返回营地',cx,cy+218,15,gray) end
 elseif s=='ending' then
  sky(a.time);panel('五枚星印  ·  归航',466)
  for j=1,5 do D.img(E.planets.images[j]..'.png',cx+(j-3)*59-26,cy-132,52,52,1,true) end
  for i,t in ipairs({'你熄灭了最后一座航标。','沉默七十年的频道里，传来人声。','「逐光号，我们看见营地了。」','航路已重开，未寻回的秘宝仍在等你。'}) do T(t,cx,cy-28+(i-1)*40,16,i==3 and gold or white) end
  B('camp','回营继续探索',x+24,cy+143,pw-48,50,true)
 end
end
return M
