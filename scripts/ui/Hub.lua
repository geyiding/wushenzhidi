local Rules=require('game.RunRules')
local Weapon=require('ui.Armory')
local D=require('ui.Draw')
local K=require('ui.Chrome')
local U=require('ui.Deck')
local C=require('game.Career')
local A=require('game.Atlas')
local T=require('game.Treasure')
local Facilities=require('ui.Facilities')
local H={}
local gold,ice,white,gray,ink=U.gold,U.cyan,U.white,U.gray,U.ink
local text,B=D.text,K.button
local min,max,cos,sin,pi=math.min,math.max,math.cos,math.sin,math.pi
local regions={0xffb851,0x72dfff,0x72ffb2,0xff7242,0xbd9fff}

local function camp(a)
 local w,h,t,bar,area=U.layout();local s=a.save;local n=C.summary(s)
 local id=C.next(s);local m=A[id]
 local bw=t and w-24 or min(336,w*.285);local bh=t and min(256,area*.39) or min(area-56,492)
 local px=t and 12 or w-bw-24;local py=t and h-bh-13 or bar+(area-bh)/2
 local sw=t and w or px+36
 local room=t and py-bar or area
 local sh=min(room,sw*.595)
 if room-sh<52 then sh=room end
 local extra=room-sh
 D.rect(0,0,w,h,ink)
 local ax,ay,iw,ih=U.stage('camp',0,bar,sw,sh,.5,.54,.5,.54)
 if not t then D.fade(px-60,bar,96,sh,ink,0,248) end
 D.fade(0,bar+sh-62,sw,62,ink,0,extra>8 and 250 or 90,true)
 U.dust(a.time,sw,sh+bar,gold)
 if extra>=52 then
  local ww=t and w-24 or px-30
  local mid=bar+sh+extra*.48
  local stat=C.stats(s);local ph=min(183,extra-10)
  local ax=13;local by=mid-ph*.5
  U.stage('armory',ax,by,ww,ph,.358,.66,.245,.73,1.19)
  D.fade(ax,by,ww*.75,ph,ink,43,251)
  D.fade(ax+ww*.74,by,ww*.26,ph,ink,251,237)
  D.line(ax,by,ax+ww,by,ice,106)
  D.line(ax,by+ph,ax+ww,by+ph,ice,106)
  local size=min(ww*.49,ph*1.95)
  local cx=ax+ww*.245
  D.glow(cx,mid,size*.72,stat.tint,112)
  Weapon(s.gun,cx,mid,size*.92,ph*.86)
  local tx=ax+ww*.526
  if ph>106 then text('当前装备',tx,mid-36,13,gray,'left') end
  text(stat.weapon,tx,mid-10,17,gold,'left',true)
  text('伤害 '..stat.dmg..'    护盾 '..stat.shield,tx,mid+13,14,white,'left')
  if ph>125 then text('前往工坊  ›',tx,mid+42,14,ice,'left',true)
  else text('›',ax+ww-16,mid,23,ice) end
  D.hit('gear',ax,by,ww,ph)
 end
 -- Pins use source coordinates so the flight deck, merchant, hunter,
 -- display pedestal and mission table stay inside the live hit regions.
 local tags={{'ship',.211,.265},{'gear',.759,.305},{'shop',.156,.76},
             {'skills',.405,.854},{'board',.849,.806},{'vault',.569,.609}}
 for i,p in ipairs(tags) do
  local bw2=t and 75 or 111;local ht=t and 32 or 39
  local x=max(9+bw2/2,min((t and w or px-10)-bw2/2,ax+p[2]*iw))
  local y=max(bar+ht+18,min(bar+sh-22,ay+ih*p[3]))
  if t then
   x=w*({.166,.814,.135,.369,.864,.601})[i]
   y=bar+sh*({.262,.323,.762,.884,.815,.60})[i]
  end
  local k=p[1]
  D.hit(k,x-bw2*.53,y-ht-12,bw2*1.06,ht+26)
  D.line(x,y-12,x,y+7,ice,250,1.7);D.glow(x,y+7,18,ice,175);D.diamond(x,y+7,4,ice,255,ink)
  D.box(x-bw2/2,y-ht-12,bw2,ht,0x0b2131,0x7dbdd4,230,7)
  D.line(x-bw2*.36,y-ht-12,x-bw2*.36+17,y-ht-12,gold,255,2)
  text(U.titles[k],x,y-ht/2-12,t and 14 or 17,white,nil,true)
  if (k=='board' and n.jobs>0) or (k=='skills' and n.points>0) then D.circle(x+bw2/2-3,y-ht-9,6,0xff6845) end
 end
 U.panel(px,py,bw,bh,gold)
 local cx=px+bw*.5
 text(n.stars<5 and '下一站' or '自由远征',px+16,py+25,16,gold,'left',true)
 text('星印  '..n.stars..' / 5',px+bw-16,py+25,15,white,'right')
 local r=t and min(44,bh*.157) or min(bh*.186,bw*.31)
 local u=t and px+bw*.175 or cx;local y=t and py+bh*.383 or py+bh*.345
 U.planet(m.region,u,y,r,a.time,regions[m.region])
 local titleX=t and px+bw*.64 or cx
 text(m.name,titleX,t and y-13 or py+bh*.607,t and 22 or 26,U.ivory,nil,true)
 text(m.brief,titleX,t and y+16 or py+bh*.688,min(t and 14 or 16,bw*(t and .61 or .9)/utf8.len(m.brief)),white)
 local stats=py+bh-(t and 83 or 98)
 U.rule(px+18,stats-16,bw-36)
 text('搜刮 '..T.total(s)..'/150    待领 '..n.jobs..'    技能点 '..n.points,cx,stats,14,gray)
 U.action('visit'..id,'前往星图',px+14,py+bh-(t and 60 or 69),bw-28,t and 47 or 53)
end

local function map(a)
 local w,h,t,bar,area=U.layout();local s=a.save;local id=a.id;local m=A[id]
 local pw=t and min(w-22,493) or min(w*.343,405)
 local ph=t and min(340,area*.535) or min(508,area-40)
 local x=t and (w-pw)/2 or w-pw-23;local y=t and h-ph-10 or bar+(area-ph)/2
 local sw=t and w or x;local sh=t and y-bar-7 or area
 D.rect(0,0,w,h,ink)
 local space=t and sh+20 or area
 U.stage('bridge',0,bar,w,space,.50,.50,t and .5 or .35,.51,t and 1.15 or 1.38)
 D.rect(0,bar,w,space,0x061023,76)
 D.fade(0,bar+space*.65,w,space*.35,ink,0,183,true)
 U.dust(a.time,w,space,0xdbeeff)
 local pts={{.20,.32},{.49,.205},{.8,.32},{.68,.735},{.296,.715}}
 for i=1,4 do D.circle(sw*.49,bar+sh*.49,sw*(.09+.093*i),0x64c3dc,53,1,sh*(.08+.095*i)) end
 for i=1,4 do
  local p,q=pts[i],pts[i+1]
  for j=0,35 do local f=j/35
   local u,z=sw*(p[1]+f*(q[1]-p[1])),bar+sh*(p[2]+f*(q[2]-p[2]))
   D.circle(u,z,j%5==0 and 2 or 1,C.open(s,i*2+1) and gold or gray,152)
  end
 end
 for i,p in ipairs(pts) do
  local u,v=sw*p[1],bar+sh*p[2];local chosen=i==m.region
  local r=min(sw*.119,sh*.15)*(chosen and 1.13 or .86)
  if chosen then U.planet(i,u,v,r,a.time,regions[i])
  else D.glow(u,v,r*1.6,regions[i],74);D.img(A.images[i]..'.png',u-r,v-r,2*r,2*r,C.open(s,2*i-1) and 1 or .72,true) end
  U.label(A.worlds[i],u,v+r+(t and 15 or 20),chosen and gold or white,t and 14 or 19)
  D.hit('site'..(2*i-1),u-r,v-r,2*r,2*r+24)
 end
 U.panel(x,y,pw,ph,regions[m.region])
 local cx=x+pw/2;local left=m.region*2-1
 text(m.world,x+15,y+23,21,U.ivory,'left',true)
 text('密藏  '..C.discovered(s[m.maskKey])..' / 8',x+pw-16,y+23,15,ice,'right')
 for j=0,1 do
  local number=left+j
  B('site'..number,A[number].name,x+13+j*(pw/2-9),y+44,pw/2-17,39,id==number)
 end
 text(m.brief,cx,y+105,16,white,nil,true)
 if not t then text(m.hint,cx,y+132,15,gray) end
 local ry=t and y+143 or y+188
 local size=t and 43 or 77
 D.img(m.art,x+15,ry-size/2,size,size,1,true)
 text(m.loot..'   × '..s[m.icon],x+size+24,ry-10,17,gold,'left',true)
 text((id%2==1 and '主线' or '支线')..' · '..(C.done(s,id) and (C.best(s,id)>0 and '最快 '..C.best(s,id)..' 秒' or '已撤离') or id==1 and '首获伤害 +4' or id==3 and '首获护盾 +20' or '首次撤离获技能点'),x+size+24,ry+13,14,ice,'left')
 local bottom=y+ph-12
 local row=bottom-(t and 90 or 134)
 if not t then
  U.rule(x+16,y+244,pw-32)
  text('本地珍宝',x+18,y+270,17,gold,'left',true)
  text('点击查看',x+pw-17,y+270,14,gray,'right')
 end
 for j=0,2 do
  local obj=T.items[id*15-j];local dx=x+pw*(.205+.295*j);local sz=t and min(58,ph-218) or min(89,pw*.244)
  D.glow(dx,row,sz*.77,obj.color,120)
  K.icon(obj,dx,row,sz);D.hit('catalog'..obj.id,dx-sz/2,row-sz/2,sz,sz)
 end
 if C.open(s,id) then
  local rank=math.min(a.rank or 1,Rules.unlocked(s,id))
  B('plan',Rules.contracts[a.contract] and '已接委托' or '远征计划',x+13,bottom-44,pw*.4,44)
  U.action('launch',Rules.levels[rank].name..'出击',x+21+pw*.4,bottom-44,pw*.6-34,44)
 else text('先完成'..A[id-(id%2==0 and 1 or 2)].name,cx,bottom-21,17,gold) end
end

local function board(a)
 local w,h,t,bar,area=U.layout();local r=a.region;local s=a.save
 local pw=t and min(w-26,511) or min(443,w*.41);local px=t and (w-pw)/2 or w-pw-26
 local tabH=t and 74 or 90
 local ph=t and min(315,area*.51) or min(366,area-138)
 local y=t and h-ph-12 or bar+(area-tabH-ph)/2+tabH
 D.rect(0,0,w,h,ink)
 local space=t and y-10-bar or area
 U.stage('bounty',0,bar,w,space,.34,.52,t and .46 or .34,.52)
 D.fade(0,bar,w,space*.45,ink,124,0,true)
 D.fade(0,bar+space*.58,w,space*.42,ink,0,235,true)
 if not t then D.fade(px-154,bar,w-px+154,area,ink,0,208) end
 local rad=t and min(34,space*.13) or min(67,area*.128)
 local tx=t and w-rad*2-191 or 42;local cy=t and bar+space-tabH-rad-14 or h-rad-34
 local labelX=tx+rad*2+20
 if t then
  D.fade(0,cy-36,w*.86,72,ink,10,189)
  U.label(A.worlds[r]..' · 悬赏',w-21,cy-11,U.ivory,19,'right')
  U.label('完成远征后领取赏金',w-21,cy+14,white,14,'right')
 else
  U.label(A.worlds[r]..' · 悬赏',labelX,cy-12,U.ivory,26,'left')
  U.label('完成远征后回到任务台领取赏金',labelX,cy+16,white,16,'left')
 end
 U.planet(r,tx+rad,cy,rad,a.time,regions[r])
 D.fade(px,y-tabH-18,pw,tabH+14,ink,0,225,true)
 U.sites(a,px,y-tabH-11,pw,tabH)
 for j=0,1 do
  local id=r*2-1+j;local m=A[id];local top=y+j*(ph+12)/2;local ch=(ph-12)/2
  local done=C.done(s,id);local paid=s['paid'..id]>0
  U.panel(px,top,pw,ch,done and gold or ice)
  local size=ch*.44
  D.glow(px+size*.5+15,top+ch*.33,size*.77,gold,89)
  D.img(m.art,px+15,top+ch*.33-size/2,size,size,1,true)
  text((j==0 and '主线' or '支线')..'   ·   '..m.loot,px+size+26,top+ch*.21,14,ice,'left')
  text(m.name,px+size+26,top+ch*.43,20,U.ivory,'left',true)
  U.rule(px+14,top+ch*.61,pw-28)
  text(m.brief,px+15,top+ch*.74,15,white,'left')
  local note=paid and (C.best(s,id)>0 and '最快撤离 '..C.best(s,id)..' 秒' or '已完成悬赏') or '120 信用点  ·  2 合金'
  text(note,px+15,top+ch*.902,14,gold,'left')
  if paid then text('已领取',px+pw-59,top+ch*.35,15,gray)
  else B(done and 'claim'..id or 'visit'..id,done and '领取' or '查看',px+pw-93,top+ch*.35-21,79,42,done) end
 end
end

local function vault(a)
 local w,h,t,bar,area=U.layout();local r=a.region;local s=a.save
 local pw=t and min(w-22,485) or min(w*.353,409)
 local x=t and (w-pw)/2 or 22
 local ph=t and min(296,area*.473) or min(area-48,480)
 local y=t and h-ph-10 or bar+(area-ph)/2
 local j=a.exhibit or 1
 local head=t and 68 or 89
 local foot=t and 51 or 67
 local function entry(n)
  local id=r*2-1+(n-1)%2;local m=A[id]
  if n==5 then return 'objects/buy'..r..'.png',A.items[r],s['buy'..r]==1,'shop','去补缺' end
  if n>2 then
   local found=s['box'..id]==1
   return 'objects/archive.png',m.name..'档案',found,(found and 'read' or 'visit')..id,found and '阅读' or '去搜箱'
  end
  return m.art,m.loot,C.done(s,id),'visit'..id,'去寻宝'
 end
 local file,name,owned=entry(j)
 local cx=t and w*.5 or w*.636
 local detail=t and 77 or 106
 local limit=t and y-12 or h-31
 local dh=limit-detail-bar
 U.scene('workshop.jpg',2.2,.63)
 if t then
  local ih=y-bar;local iw=max(ih*2.2,w*1.75)
  D.img('workshop.jpg',w*.55-iw*.615,bar+ih*.42-iw*.168,iw,iw/2.2)
  D.fade(0,y-55,w,57,ink,0,224,true);D.rect(0,y,w,h-y,ink)
 end
 local size=min(dh*.85,w*(t and .466 or .318))
 local cy=bar+dh*.5
 local stageY=cy+sin(a.time*1.36)*3
 local col=j<=2 and gold or j==5 and 0xebb0ff or ice
 D.glow(cx,cy,size*.75,col,130)
 D.circle(cx,cy+size*.46,size*.36,col,174,1.5,size*.048)
 D.circle(cx,cy+size*.46,size*.30,col,125,1,size*.039)
 D.img(file,cx-size*.5,stageY-size*.5,size,size,1,true)
 local dw=min(t and w-24 or w*.48,456)
 U.panel(cx-dw/2,limit-detail,dw,detail,ice,233)
 text(name..'   ·   '..(owned and '已入藏' or '未收集'),cx,limit-detail*.68,t and 17 or 21,gold,nil,true)
 local n=C.summary(s)
 text('任务图鉴 '..n.found..'/25     本星 '..C.set(s,r)..'/5     伤害 +'..n.sets*2,cx,limit-detail*.3,t and 14 or 16,white)
 U.panel(x,y,pw,ph)
 U.sites(a,x+7,y+4,pw-14,head-7)
 local step=(ph-head-foot)/5
 for i=1,5 do
  local f,title,done,key,label=entry(i);local top=y+head+(i-1)*step
  local sz=min(step-6,57)
  if j==i then D.fade(x+4,top,pw-8,step,gold,58,0);D.line(x+5,top+2,x+5,top+step-2,gold,247,3) end
  D.hit('exhibit'..i,x+6,top,pw-113,step)
  D.img(f,x+13,top+(step-sz)/2,sz,sz,done and 1 or .68,true)
  text(title,x+sz+22,top+step*.5,t and 14 or 16,j==i and gold or white,'left',true)
  local bh=min(step-3,40)
  if done and (i<=2 or i==5) then text('已入藏',x+pw-55,top+step*.5,14,ice)
  else B(key,label,x+pw-99,top+(step-bh)/2,87,bh,j==i) end
  U.rule(x+12,top+step,pw-24)
 end
 local yy=y+ph-foot*.5
 B('stash','搜刮仓库',x+13,yy-20,124,40,true)
 text('已发现 '..T.total(s)..'/150',x+pw-16,yy,15,ice,'right')
end

local pages={camp=camp,map=map,vault=vault,board=board,ship=Facilities.ship,skills=Facilities.skills,gear=Facilities.gear,shop=Facilities.shop}
function H.has(s) return pages[s]~=nil end
function H.draw(a)
 local w,h,_,bar=U.layout()
 pages[a.screen](a)
 U.bar(a)
 if a.reading then
  D.buttons={};local bw=math.min(D.w-26,410);local cx,cy=D.w/2,D.h/2;local lines=A.logs[a.reading]
  D.rect(0,0,D.w,D.h,0x020811,213);U.panel(cx-bw/2,cy-180,bw,360,ice,254)
  text(A[a.reading].name..'  ·  遗留档案',cx,cy-141,15,ice);text(lines[1],cx,cy-93,23,gold,nil,true)
  for j=2,4 do text(lines[j],cx,cy-38+(j-2)*38,17,white) end
  B('close','合上档案',cx-104,cy+95,208,51,true)
 elseif a.offer then
  D.buttons={}
  local q=a.offer;local bw=min(401,w-32);local x=w/2-bw/2
  local art=q.action=='buy' or q.action=='collect'
  local ph=art and 332 or 219;local y=h/2-ph/2
  D.rect(0,0,w,h,0x040b15,203);U.panel(x,y,bw,ph,gold,252)
  if art then
   D.glow(w/2,y+93,130,gold,90)
   if q.action=='buy' then Weapon(q.idx,w/2,y+93,bw*.8,145)
   else D.img('objects/buy'..q.idx..'.png',w/2-75,y+18,150,150,1,true) end
  end
  text(q.name,w/2,y+ph-(art and 141 or 154),21,gold,nil,true)
  text(q.cost,w/2,y+ph-(art and 104 or 108),17,white)
  B('cancel','取消',x+16,y+ph-66,bw/2-24,49);B('ok','确认',x+bw/2+8,y+ph-66,bw/2-24,49,true)
 elseif a.flash and a.time<a.untilTime then D.box(w/2-144,bar+6,288,40,ink,ice,255);text(a.flash,w/2,bar+26,16,white) end
end
return H
