local D=require('ui.Draw')
local A=require('game.Atlas')
local C=require('game.Career')
local H={}
local Treasure=require('game.Treasure')
local T,B=D.text,D.button
local gold,ice,white,gray,ink=D.gold,D.ice,D.white,D.gray,D.ink
local names={ship='逐光号',shop='黑市商店',skills='猎人技能',gear='装备工坊',board='悬赏任务',vault='任务图鉴',map='远征星图'}
local nav={'ship','gear','shop','skills','board','vault'}
local function header(a,title)
 local w=D.w;local s=a.save;local v=D.tall
 D.fade(0,0,w,90,0x030912,252,0,true)
 B(a.screen=='camp' and 'home' or 'camp',a.screen=='camp' and '标题' or '营地',14,12,72,42)
 T(title,v and 97 or 111,32,v and 19 or 25,white,'left',true)
 T('信用点  '..s.coins,w-16,v and 20 or 32,v and 14 or 17,gold,'right',true)
 T('合金  '..s.metal,w-(v and 16 or 176),v and 42 or 32,v and 14 or 17,ice,'right',true)
end
local function camp(a)
 local s=a.save;local n=C.summary(s);local w,h,v=D.w,D.h,D.tall;local id=C.next(s);local m=A[id]
 local pw=v and math.min(w-28,440) or 277;local x=v and (w-pw)/2 or w-pw-24
 local iw=v and math.min(w,(h-345)*1.51) or math.min(x+28,(h-26)*1.58);local ih=iw*566/865
 local cx=v and (w-iw)/2 or (x+28-iw)*.5;local cy=v and 60 or (h-ih-44)/2
 D.rect(0,0,w,h,ink);D.img('camp.jpg',0,0,w,h,.34);D.img('camp.jpg',cx,cy,iw,ih)
 D.fade(cx,cy+ih*.84,iw,ih*.16,ink,0,255,true)
 if not v then D.fade(cx+iw-70,cy,72,ih,ink,0,255) end
 header(a,'暮沙营地')
 B('stash','仓库',v and 183 or 248,12,76,42,true)
 local tags={{'ship',.31,.325,.32,.34},{'gear',.828,.39,.24,.19},{'shop',.17,.79,.27,.21},{'skills',.526,.79,.14,.19},{'board',.824,.67,.23,.18},{'vault',.364,.91,.18,.13}}
 for i,b in ipairs(tags) do
  local u,z=cx+iw*b[2],cy+ih*b[3];local name=names[b[1]];local bw=v and 70 or 98;local bh=v and 27 or 33
  D.hit(b[1],u-iw*b[4]/2,z-ih*b[5]*.38,iw*b[4],ih*b[5]);D.hit(b[1],u-bw/2,z-bh,bw,bh+10)
  D.box(u-bw/2,z-bh,bw,bh,0x081d2e,ice,222,6);T(name,u,z-bh/2,v and 13 or 16,white,nil,true)
  D.line(u,z,u,z+10,ice,249,1.5);D.glow(u,z+12,16,ice,172);D.diamond(u,z+12,4,ice)
  if i==5 and n.jobs>0 or i==4 and n.points>0 then D.circle(u+bw/2-3,z-bh+3,5,gold,255) end
 end
 local by=v and h-117 or h-66;local ph=v and math.min(by-ih-73,243) or 382;local y=v and (by+60+ih-ph)*.5 or h*.48-ph*.5
 D.box(x,y,pw,ph,0x0c1d2b,0x809aac,246,15);D.line(x+21,y,x+85,y,gold,255,3)
 local mid=x+pw/2;T(n.sets==5 and '星海典藏家' or n.stars==5 and '自由远征' or '下一站',x+18,y+24,16,ice,'left',true)
 T('星印  '..n.stars..' / 5',x+pw-19,y+24,15,gold,'right')
 local h1=v and 0 or 134
 if not v then D.glow(mid,y+104,99,gold,76);D.img(A.images[m.region]..'.png',mid-66,y+39,132,132,1,true) end
 T(m.name,mid,y+57+h1,v and 21 or 25,white,nil,true)
 T(m.brief,mid,y+84+h1,15,gray)
 if ph>(v and 198 or 300) then T('搜刮 '..Treasure.total(s)..'/150    待领 '..n.jobs..'    技能点 '..n.points,mid,y+ph-(v and 82 or 106),15,gold) end
 B('visit'..id,'前往星图',x+15,y+ph-(v and 59 or 73),pw-30,v and 46 or 52,true)
 local span=v and 3 or 6;local bw=(w-24)/span
 for i,k in ipairs(nav) do B(k,names[k],15+((i-1)%span)*bw,by+((i-1)//span)*53,bw-6,46) end
end
local function map(a)
 local w,h,v=D.w,D.h,D.tall;local id=a.id;local m=A[id];local s=a.save
 header(a,'远征星图')
 local pw=v and math.min(440,w-28) or 335;local ph=v and 318 or 451;local x=v and (w-pw)/2 or w-pw-35;local y=v and h-12-ph or h/2-ph/2+18
 local sw=v and w or x;local hh=(v and y or h)-74;local sy=hh*.5+62
 for i=1,4 do D.circle(sw*.5,sy,sw*(.14+.083*i),0x5496bc,72,1,hh*(.09+.081*i)) end
 local coords={{.2,.26},{.5,.185},{.8,.33},{.67,.72},{.28,.69}}
 local lastX,lastY
 for i,p in ipairs(coords) do
  local cx,cy=sw*p[1],62+hh*p[2];if lastX then for j=1,24 do local k=j/25;D.circle(cx+(lastX-cx)*k,cy+(lastY-cy)*k,1.6,ice,166) end end
  lastX,lastY=cx,cy
 end
 for i,p in ipairs(coords) do
  local cx,cy=sw*p[1],62+hh*p[2];local active=i==m.region;local r=math.min(sw*.119,hh*.137)*(active and 1.12 or .9)
  D.glow(cx,cy,r*1.5,active and gold or ice,89);D.img(A.images[i]..'.png',cx-r,cy-r,2*r,2*r,C.open(s,i*2-1) and 1 or .62,true)
  if active then
   D.circle(cx,cy,r+4,gold,216,1.6);D.circle(cx,cy,r+9,gold,80,1)
   for j=1,4 do local angle=a.time*.25+j*1.571;D.diamond(cx+math.cos(angle)*(r+5),cy+math.sin(angle)*(r+5),4,gold) end
  end
  D.hit('site'..(i*2-1),cx-r,cy-r,2*r,2*r+26);T(A.worlds[i],cx,cy+r+(v and 17 or 25),v and 15 or 18,active and gold or white,nil,true)
 end
 D.box(x,y,pw,ph,0x0d1e30,0x537b96,245,16);D.line(x+21,y,x+102,y,ice,255,3)
 T(m.world,x+18,y+28,22,gold,'left',true);T('图鉴  '..C.set(s,m.region)..' / 5',x+pw-19,y+28,15,gray,'right')
 local left=m.region*2-1
 for j=0,1 do local i=left+j;B('site'..i,A[i].name,x+16+j*(pw/2-12),y+53,pw/2-20,44,id==i) end
 local yy=y+122
 T((id%2==1 and '主线' or '支线')..'   ·   '..(C.done(s,id) and '已撤离' or '未完成')..'   ·   '..'密藏 '..C.discovered(s[m.maskKey])..'/8',x+20,yy,15,ice,'left')
 T(m.brief,x+20,yy+29,16,white,'left',true)
 if not v then
  T(m.hint,x+20,yy+57,15,gray,'left');D.line(x+19,yy+80,x+pw-19,yy+80,gray,77)
  T('最快撤离    '..(C.best(s,id)>0 and C.best(s,id)..' 秒' or '暂无纪录'),x+20,yy+104,15,gray,'left')
 end
 local ry=y+ph-(v and 112 or 148);local icon=v and 59 or 86
 D.glow(x+63,ry,64,gold,90);D.img(m.icon..'.png',x+19,ry-icon/2,icon,icon,1,true)
 T(m.loot..'  × '..s[m.icon],x+icon+34,ry-12,18,gold,'left',true)
 T(id==1 and '首获伤害 +4' or id==3 and '首获护盾 +20' or '首次撤离获技能点',x+icon+34,ry+15,15,ice,'left')
 if C.open(s,id) then B('launch','降落出击',x+16,y+ph-65,pw-32,48,true)
 else T('先完成'..A[id-(id%2==0 and 1 or 2)].name,x+pw/2,y+ph-40,17,gold) end
end
local function offer(a,act,i,x,y,w,h,label)
 local q,reason=C.quote(a.save,act,i)
 if q then B(act..i,label or q.cost,x,y,w,h,true) else T(reason,x+w/2,y+h/2,15,gray) end
end
local function tabs(a,y)
 local s=a.save;local x=D.w/2;local bw=math.min(161,(D.w-20)/5)
 for i=1,5 do local u=x+(i-3)*bw;local active=a.region==i
  D.hit('region'..i,u-bw/2,y,bw,59)
  D.box(u-bw/2+2,y,bw-4,57,active and 0x204356 or 0x10202f,active and ice or 0x416076)
  if not D.tall then D.img(A.images[i]..'.png',u-bw/2+8,y+5,46,46,1,true) end
  T(A.worlds[i],u+(D.tall and 0 or 21),y+19,D.tall and 14 or 17,active and gold or white,nil,true)
  T(C.set(s,i)..' / 5',u+(D.tall and 0 or 21),y+41,13,gray)
 end
end
local function skill(a)
 local w,h,v=D.w,D.h,D.tall;local s=a.save;local n=C.summary(s);local bw=math.min((w-38)/2,335);local top=(h-526)*.5+49
 T('首通一处获得 1 点    ·    可用 '..n.points..' 点',w/2,top,17,gold,nil,true)
 for i,d in ipairs(C.skills) do
  local col=(i-1)%2;local row=(i-1)//2;local x=w/2+(col-1)*bw+(col==0 and -5 or 5);local y=top+38+row*131
  local level=s['s'..i];local color=({gold,ice,0xd995ff})[row+1]
  D.box(x,y,bw,116,0x0d2032,color,233,11);D.img('talent'..i..'.jpg',x+9,y+8,38,38)
  T(d[1]..'  '..level..'/2',x+55,y+26,17,color,'left',true)
  T(d[2],x+bw/2,y+57,15,white);offer(a,'learn',i,x+10,y+71,bw-20,39,'学习  ·  1 点')
  if col==0 then D.line(w/2-5,y+56,w/2+5,y+56,color,244,2) end
 end
 offer(a,'reset',0,w/2-89,top+438,178,44,'免费重置')
end
local function facility(a)
 local s=a.save;local w,h,v=D.w,D.h,D.tall;local ship=a.screen=='ship';local shop=a.screen=='shop';local stat=C.stats(s)
 local bw=v and math.min(422,w-26) or 433;local x=v and (w-bw)/2 or w/2-13;local cy=h/2+28
 local pic=ship and 'vessel.jpg' or shop and 'vendor.jpg' or 'bench.jpg';local ux=v and w/2 or (x+12)/2
 if not v then
  D.glow(ux,cy-16,258,ice,94);D.box(ux-193,cy-213,386,423,0x091628,0x58788a,232,17)
  D.img(pic,ux-179,cy-199,358,335,1,true)
  if ship then T('逐光号   /   货舱与引擎',ux,cy-156,16,ice);T('基础运力  '..(3+s.u4)..' 合金',ux,cy+99,16,gray) end
  T(ship and '远征支援' or shop and '夜市掮客   ·   洛恩' or stat.weapon,ux,cy+151,21,gold,nil,true)
  T(shop and '武器购入后自动装备' or ship and '升级后在下一次出击生效' or ('伤害 '..stat.dmg..'    生命 '..stat.hp..'    护盾 '..stat.shield),ux,cy+184,16,gray)
 elseif h>695 then
  local ph=math.min(220,h-588)
  D.img(pic,ux-ph*.75,67,ph*1.5,ph,1,true)
 end
 local y=v and math.max(75,h-508) or cy-228
 if shop then
  local melee=a.arms==2
  B('arms1','热武器',x,y,bw/2-4,39,not melee)
  B('arms2','冷兵器',x+bw/2+4,y,bw/2-4,39,melee)
  for row=1,5 do
   local i=melee and row+6 or row+1
   local gun=C.weapons[i];local p=y+44+(row-1)*51
   if gun then
    local force=C.damage(s,i)
    D.box(x,p,bw,48);D.line(x+6,p+10,x+6,p+38,gun[8],255,3)
    T(gun[1]..'  '..C.ammo[i]..'  '..force..'伤',x+14,p+14,15,gun[8],'left',true)
    T(gun[6],x+14,p+34,13,gray,'left')
    if s['own'..i]>0 then
     if s.gun==i then T('已装备',x+bw-68,p+24,16,ice)
     else B('equip'..i,'装备',x+bw-129,p+4,119,40) end
    else offer(a,'buy',i,x+bw-129,p+4,119,40) end
   end
  end
  if melee then
   T('近身自动挥击，无需换弹',x+bw/2,y+238,16,ice)
   T('与枪械共用武器强化等级',x+bw/2,y+265,14,gray)
  end
  D.box(x,y+300,bw,46);T('补给箱   ·   5 合金',x+17,y+323,15,ice,'left');offer(a,'supply',0,x+bw-129,y+303,119,40)
  local r=a.region;local p=y+351;D.box(x,p,bw,126,0x161b31,0x967cb8)
  B('region'..((r+3)%5+1),'上一个',x+12,p+12,90,41);B('region'..(r%5+1),'下一个',x+bw-102,p+12,90,41)
  T(A.worlds[r]..'  ·  补缺',x+bw/2,p+32,17,white,nil,true)
  D.img('buy'..r..'.png',x+23,p+57,60,60);T(A.items[r]..'    '..C.set(s,r)..'/5',x+bw/2+42,p+65,16,gold,nil,true)
  offer(a,'collect',r,x+110,p+80,bw-126,40);return
 end
 local title=ship and '舰载模块' or stat.weapon..'    伤害 '..stat.dmg..'    生命 '..stat.hp..'    盾 '..stat.shield
 T(title,x+bw/2,y+16,17,ice,nil,true)
 if not ship then
  for i,d in ipairs(C.weapons) do
   local u=x+(i-1)%3*bw/3;local row=y+35+((i-1)//3)*47
   local owned=i==1 or s['own'..i]>0
   if s.gun==i then D.box(u+2,row,bw/3-4,42,0x26485a,d[8]);T(d[1],u+bw/6,row+21,16,d[8],nil,true)
   else B(owned and 'equip'..i or 'browse'..(i>=7 and 2 or 1),owned and d[1] or (i==5 and '购霜针枪' or '购'..d[1]),u+2,row,bw/3-4,42) end
  end
 end
 for j=1,3 do
  local i=ship and j+3 or j;local d=C.mods[i];local n=s['u'..i];local p=y+(ship and 53 or 179)+(j-1)*(ship and 119 or 100)
  D.box(x,p,bw,ship and 107 or 96);T(d[1]..'   '..n..' / '..(ship and 3 or 5),x+15,p+28,18,gold,'left',true)
  local val=({26+(s.sun>0 and 4 or 0)+C.summary(s).sets*2+4*s.u1,stat.hp,stat.shield,3+s.u4,stat.regen,stat.wait})[i]
  local function fmt(b) return i==6 and string.format('%.2f 秒',b) or tostring(b) end
  T(d[2]..'  '..fmt(val)..(n<(ship and 3 or 5) and ' → '..fmt(val+d[3]) or ''),x+15,p+73,15,white,'left')
  local q=C.quote(s,'upgrade',i)
  if q then T(q.price..' 信用点  '..q.metal..' 合金',x+bw-14,p+27,14,gray,'right') end
  offer(a,'upgrade',i,x+bw-115,p+47,101,45,'升级')
 end
end
local function records(a)
 local w,h,v=D.w,D.h,D.tall;local s=a.save;local r=a.region;local i=r*2-1;local board=a.screen=='board';local top=h*.5-220
 local bw=math.min(w-24,721);local x=w/2-bw/2
 tabs(a,top)
 if board then
  T('首次撤离每处可领   120 信用点   ·   2 合金',w/2,top+92,16,ice,nil,true)
  for j=i,i+1 do
   local y=top+125+(j-i)*155;local m=A[j];D.box(x,y,bw,138)
   D.img(m.icon..'.png',x+14,y+12,52,52,1,true);T(m.name,x+77,y+37,20,gold,'left',true)
   T(m.brief,x+17,y+94,15,gray,'left')
   local u=x+bw-117
   if C.done(s,j) then offer(a,'claim',j,u,y+15,104,44,'领取') else B('visit'..j,'查看',u,y+15,104,44,true) end
   if C.best(s,j)>0 then T(C.best(s,j)..' 秒',u+52,y+95,15,white) end
  end
 else
  local n=C.summary(s);T('已收集  '..n.found..' / 25      成套伤害  +'..n.sets*2,w/2,top+90,18,gold,nil,true)
  for j=1,5 do
   local k=i+(j-1)%2;local y=top+110+(j-1)*56;local item=j==5;local file=item and 'buy'..r or j>2 and 'archive' or A[k].icon
   local done=item and s['buy'..r]>0 or (not item and (j<3 and C.done(s,k) or j>2 and s['box'..k]>0))
   local title=item and A.items[r] or j>2 and A[k].name..'档案' or A[k].loot
   D.box(x,y,bw,52,0x0d2032,done and gold or 0x416076,230);D.img(file..'.png',x+11,y+5,42,42,done and 1 or .48,true)
   T(title,x+65,y+26,16,done and gold or white,'left',true)
   if done and j>2 and j<=4 then B('read'..k,'阅读',x+bw-104,y+4,95,44)
   elseif done then T('已入藏',x+bw-57,y+26,15,ice) else B(item and 'shop' or 'visit'..k,item and '去补缺' or j>2 and '去搜箱' or '去寻宝',x+bw-104,y+4,95,44) end
  end
  B('stash','搜刮仓库',x+8,top+397,131,44,true)
  T('已发现  '..Treasure.total(s)..'/150',x+bw-18,top+420,16,ice,'right')
  T(n.sets==5 and '星海典藏家   ·   旧藏已集齐' or '每集齐一颗星球的五件藏品，基础伤害 +2',w/2,top+470,15,ice)
 end
end
function H.draw(a)
 if a.screen=='camp' then camp(a);return elseif a.screen=='map' then map(a);return end
 header(a,names[a.screen])
 if a.screen=='skills' then skill(a) elseif a.screen=='vault' or a.screen=='board' then records(a) else facility(a) end
 if a.reading then
  D.buttons={};local bw=math.min(D.w-26,410);local cx,cy=D.w/2,D.h/2;local lines=A.logs[a.reading]
  D.rect(0,0,D.w,D.h,0x020811,213);D.box(cx-bw/2,cy-180,bw,360,ink,ice,254,14)
  T(A[a.reading].name..'  ·  遗留档案',cx,cy-141,15,ice);T(lines[1],cx,cy-93,23,gold,nil,true)
  for j=2,4 do T(lines[j],cx,cy-38+(j-2)*38,17,white) end
  B('close','合上档案',cx-104,cy+95,208,51,true)
 elseif a.offer then
  D.buttons={};local w,h=D.w,D.h;local bw=math.min(370,w-32);local x,y=(w-bw)/2,h/2-108
  D.rect(0,0,w,h,0x040b15,193);D.box(x,y,bw,216,ink,gold,255,15);T(a.offer.name,x+bw/2,y+49,21,gold,nil,true)
  T(a.offer.cost,x+bw/2,y+98,17,white);B('cancel','取消',x+16,y+146,bw/2-24,49);B('ok','确认',x+bw/2+8,y+146,bw/2-24,49,true)
 elseif a.flash and a.time<a.untilTime then D.box(D.w/2-144,60,288,40,ink,ice,255);T(a.flash,D.w/2,80,16,white) end
end
function H.has(s) return names[s] or s=='camp' end
return H
