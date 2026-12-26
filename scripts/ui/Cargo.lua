local D=require('ui.Draw')
local T=require('game.Treasure')
local A=require('game.Atlas')
local V={}
local min,max,floor,sin,cos=math.min,math.max,math.floor,math.sin,math.cos
local ivory,white,gold,gray,cyan,ink=0xffedc3,0xf5f6ee,0xffda88,0xb0c6d0,0x93e4f2,0x0c1926
local gradeInk={0x333c43,0x193d36,0x173b5a,0x392452,0x533a20,0x602733}
local Chrome=require('ui.Chrome')
local number,button,header=Chrome.number,Chrome.button,Chrome.header
V.icon=Chrome.icon
local function quantity(a,id)
 if a.screen=='bag' then return a.run.bag[id] or 0 end
 return a.save['stock'..id]
end
local function buildList(a)
 local list={};local bag=a.screen=='bag'
 if a.collecting then
  for id,p in ipairs(T.items) do
   if T.seen(a.save,p) then list[#list+1]=id end
  end
  table.sort(list,function(l,r)
   local lp,rp=T.pinned(a.save,T.items[l]),T.pinned(a.save,T.items[r])
   if lp~=rp then return lp end
   if T.items[l].price==T.items[r].price then return l<r end
   return T.items[l].price>T.items[r].price
  end)
 else
  for i=a.cargoSite*15,a.cargoSite*15-14,-1 do
   if not bag or quantity(a,i)>0 then list[#list+1]=i end
  end
 end
 a.cargoList=list
end
function V.select(a,site,collect,page)
 a.cargoSite=site;a.collecting=collect or false;a.shelfPage=page or 1
 buildList(a)
 local list=a.cargoList
 local first=(a.shelfPage-1)*15+1
 a.pick=list[first]
 if not a.collecting then
  for _,id in ipairs(list) do if quantity(a,id)>0 then a.pick=id;break end end
 end
 a.changed=a.time
end
function V.pin(a)
 if not a.pick or not T.toggle(a.save,T.items[a.pick]) then return false end
 if a.collecting then
  buildList(a)
  for i,id in ipairs(a.cargoList) do if id==a.pick then a.shelfPage=(i-1)//15+1 end end
 end
 return true
end
local function lock(x,y)
 D.circle(x,y,9,0x0b1722,230)
 D.circle(x,y-2,3.4,gray,250,1.6,4.2);D.rect(x-5,y-1,10,6.5,gray);D.circle(x,y+1.8,1.35,ink)
end
local function slot(a,p,x,y,w,h)
 local n=quantity(a,p.id);local seen=n>0 or T.seen(a.save,p)
 local pick=a.pick==p.id;local c=p.color
 local side=min(w,h)
 D.hit('pick'..p.id,x,y,w,h)
 if pick then D.glow(x+w/2,y+h/2,side*.93,0xffb641,159) end
 D.box(x,y,w,h,gradeInk[p.grade],pick and gold or seen and c or 0x486178,240,6)
 D.fade(x+2,y+2,w-4,h-4,0x080d19,100,0,true)
 D.glow(x+w/2,y+h*.65,side*.54,c,seen and 80 or 31)
 if pick then
  D.box(x-1,y-1,w+2,h+2,0xefffff,gold,0,7)
  D.line(x+6,y,x+w-6,y,ivory,251,2)
 end
 V.icon(p,x+w*.5,y+h*.5,side*.885,not seen and not pick)
 if n>1 then
  local num='×'..number(n);local sw=math.min(w-2,8+7*#num)
  D.rect(x+w-sw-1,y+h-17,sw,16,ink,200);D.text(num,x+w-sw/2-1,y+h-9,min(12,sw/(#num*.63)),white,nil,true)
 elseif not seen then lock(x+w-10,y+h-10)
 elseif n==0 then D.circle(x+w-9,y+h-9,3,gray,229,1.4) end
 if T.pinned(a.save,p) then D.diamond(x+9,y+10,6,gold,255,ink) end
end
local function shelf(a,x,y,w,h,tall,bag,types)
 local margin=tall and 8 or 14;local gap=tall and 6 or 9
 local cols=tall and 5 or 4
 local titleH=tall and 47 or 70
 local foot=tall and 0 or 48
 D.box(x,y,w,h,0x10202e,0x597488,242,12)
 D.fade(x+2,y+3,w-4,titleH,0x446276,120,0,true)
 D.line(x+1,y+titleH,x+w-1,y+titleH,0x64849c,133)
 local pages=a.collecting and max(1,math.ceil(#a.cargoList/15)) or 10
 a.pageCount=pages
 local num=a.collecting and a.shelfPage or a.cargoSite
 local name=a.collecting and '已发现' or A[a.cargoSite].name
 local label=bag and ('背包 '..a.run.used..' / '..a.run.capacity..' 格') or a.collecting and '秘宝收藏' or '秘宝图鉴'
 local left=x+margin
 if not tall then
  D.box(left+2,y+17,26,34,0xd7b673,ivory,250,3)
  D.line(left+6,y+18,left+6,y+49,0x684c28,245,2)
  D.diamond(left+16,y+32,6,0x283036)
  D.text(label..'  '..(bag and #a.cargoList..' 种' or types..' / 150'),left+39,y+24,18,ivory,'left',true)
  D.bar(left+39,y+41,w-2*margin-39,11,bag and a.run.used/a.run.capacity or types/150,gold)
 else
  D.text(bag and label or name..' '..num..'/'..pages,left+3,y+23,14,ivory,'left',true)
  if bag and a.pick then button('manage','整理 / 保险',x+w-114,y+4,104,38) end
  if not bag then D.text(types..'/150',x+w*.45,y+23,13,gray) end
 end
 local gx=x+margin;local gy=y+titleH+gap
 local sw=(w-2*margin-(cols-1)*gap)/cols
 local sh=(h-titleH-foot-2*gap-(math.ceil(15/cols)-1)*gap)/math.ceil(15/cols)
 for j=1,cols*math.ceil(15/cols) do
  local id=j<=15 and a.cargoList[(a.shelfPage-1)*15+j]
  local u=gx+(j-1)%cols*(sw+gap);local v=gy+((j-1)//cols)*(sh+gap)
  if id then slot(a,T.items[id],u,v,sw,sh)
  elseif j==16 and not bag then
   button('sell0','',u,v,sw,sh)
   local mid=u+sw/2
   for i=-1,1 do D.circle(mid+i*6,v+sh*.36-2*i,7,gold,238,1.7,4) end
   D.text('批量出售',mid,v+sh*.72,min(13,sw/4.5),ivory,nil,true)
  else
   D.box(u,v,sw,sh,0x182a38,0x344c5e,235,5)
   if not bag then lock(u+sw/2,v+sh/2) end
  end
 end
 if bag and not tall and a.pick then button('manage','整理背包 / 保险',x+14,y+h-43,w-28,37) end
 if not bag then
  local py=tall and y+4 or y+h-45
  if not tall then D.text(name..'   '..num..' / '..pages,x+w/2,py+19,15,white,nil,true)
  else button('sell0','批量出售',x+w-153,py,60,38) end
  if pages>1 then
   local prefix=a.collecting and 'folio' or 'page'
   button(prefix..((num+pages-2)%pages+1),'‹',tall and x+w-88 or left,py,38,38)
   button(prefix..(num%pages+1),'›',x+w-(tall and 45 or margin+38),py,38,38)
  end
 elseif not tall then D.text('撤离后入库',x+w/2,y+h-25,15,gold,nil,true) end
end

function V.turn(a,delta)
 local count=a.pageCount or 10
 local page=(a.collecting and a.shelfPage or a.cargoSite)
 local nextPage=(page-1+delta)%count+1
 return (a.collecting and 'folio' or 'page')..nextPage
end
local function backdrop(w,h,tall,endY)
 local sw,sh,ox,oy
 if tall then
  sh=endY+16;sw=sh*2.2;ox=w*.5-sw*.584;oy=0
 else
  sw=max(w,h*2.2);sh=sw/2.2;ox=w*.635-sw*.635;oy=(h-sh)*.4
 end
 D.rect(0,0,w,h,0x081624)
 D.img('workshop.jpg',ox,oy,sw,sh)
 D.fade(0,0,w*.34,h,0x071422,156,0)
 if tall then D.fade(0,endY-87,w,104,0x081624,0,255,true)
 else D.fade(0,h*.66,w,h*.34,0x081624,0,158,true) end
end
local function showcase(a,p,cx,cy,sz)
 local c=p.grade>3 and gold or p.color
 local k=math.min(1,(a.time-(a.changed or 0))/.23)
 local dy=sin(a.time*1.7)*2.8+(1-k)^2*12
 D.glow(cx,cy,sz*.73,c,123)
 D.circle(cx,cy+sz*.43,sz*.35,0x150d0b,85,nil,sz*.046)
 D.circle(cx,cy+sz*.44,sz*.36,c,157,1.2,sz*.052)
 D.circle(cx,cy+sz*.44,sz*.32,c,80,1,sz*.041)
 for j=1,21 do
  local rad=sz*(.4+.18*sin(j*2.6));local u=cx+cos(j*2.4)*rad;local v=cy+sin(j*2.4)*rad
  if v>cy-sz*.5 and v<cy+sz*.5 then D.diamond(u,v,1.7+sin(j+a.time*2),c,135+105*sin(j+a.time*1.6)) end
 end
 local size=sz*(1-.08*(1-k)^2)
 V.icon(p,cx,cy+dy,size)
 D.hit('inspect',cx-sz*.52,cy-sz*.46,sz*1.04,sz*.93)
end
local function details(a,p,x,y,w,h,tall,bag)
 local cx=x+w/2
 D.box(x-3,y-3,w+6,h+6,0x071321,0x396273,165,14)
 D.box(x,y,w,h,0x10202d,0x81c6d7,231,12)
 D.fade(x+3,y+3,w-6,h*.49,0x3f6475,73,0,true)
 for _,sign in ipairs({-1,1}) do
  local u=cx+(w/2-12)*sign
  D.line(u,y,u-28*sign,y,cyan,237,2.6)
  D.line(u,y,u+11*sign,y+11,cyan,237,2.6)
  D.line(u,y+h,u-28*sign,y+h,cyan,237,2.6)
 end
 if not p then
  D.text(bag and '还没有搜刮物' or '还没有收藏记录',cx,y+32,21,ivory,nil,true)
  D.text(bag and '在棕色物资箱旁停留，或打开紫色密藏' or '搜到宝物并安全撤离后，便可在这里收藏',cx,y+65,15,white)
  button(bag and 'resume' or 'goods',bag and '继续探索' or '查看战利品',cx-85,y+h-54,170,41,true)
  return
 end
 local n=quantity(a,p.id);local known=bag or T.seen(a.save,p)
 local kind=bag and (a.run.secured==p.id and '已保一件' or p.slots..' 格/件') or n>0 and '已入库' or known and '已售出' or '未发现'
 local title='【'..T.grade[p.grade]..' · '..p.name..'】'
 D.text(title,cx,y+h*.156,tall and 19 or 22,ivory,nil,true)
 local col=p.color
 for j=1,p.grade do D.diamond(cx+(j-(p.grade+1)/2)*13,y+h*.324,4.2,col,255,ink) end
 local y1=y+h*.444;local y2=y+h*.577
 local fs=tall and 13 or 15
 D.text('状态  '..kind,x+17,y1,fs,white,'left')
 D.text('估价  '..number(p.price),cx+13,y1,fs,gold,nil,true)
 D.text('持有  '..number(n),x+w-17,y1,fs,white,'right')
 D.text('出土区域  '..A[p.site].name,x+17,y2,fs,white,'left')
 D.text(n>0 and '合计  '..number(p.price*n) or known and '已记录' or '图鉴预览',x+w-17,y2,fs,gray,'right')
 local gap=8;local bw=(w-32-2*gap)/3;local by=y+h-49
 button('inspect','立体检视',x+16,by,bw,38)
 if bag then
  local dock,near=T.dock(a.run)
  button('resume','继续探索',x+16+bw+gap,by,bw,38)
  button(dock and 'depart' or nil,dock and (near and '带货撤离' or '标记石台') or '任务撤离',x+w-16-bw,by,bw,38,dock~=nil)
 else
  button(n>0 and 'sell'..p.id or 'visit'..p.site,n>0 and '出售一件' or '前往星图',x+16+bw+gap,by,bw,38)
  button(known and 'pin' or 'track',known and (T.pinned(a.save,p) and '取消收藏' or '收藏展示') or '获取线索',x+w-16-bw,by,bw,38,true)
 end
end
local function dialog(a,w,h)
 if a.sale then
  D.buttons={};local q=a.sale;local u=min(w-32,370);local cx=w/2;local y=h/2-110
  D.rect(0,0,w,h,0x030811,211);D.box(cx-u/2,y,u,220,ink,gold,255)
  D.text(q.id==0 and '出售重复品' or '出售'..T.items[q.id].name,cx,y+39,21,gold,nil,true)
  D.text(q.qty..' 件   ·   获得 '..number(q.value)..' 信用点',cx,y+82,17,white)
  D.text(q.id==0 and '每种至少保留一件' or a.save['stock'..q.id]==1 and '这是最后一件，卖出后仅保留记录' or '仅出售当前选中的一件',cx,y+119,15,gray)
  button('cancel','取消',cx-u/2+16,y+152,u/2-23,47)
  button('sellok','确认出售',cx+7,y+152,u/2-23,47,true)
 elseif a.flash and a.time<a.untilTime then
  local y=D.w<750 and 103 or 82
  D.box(w/2-144,y,288,38,ink,gold,250);D.text(a.flash,w/2,y+19,15,gold)
 end
end
function V.draw(a)
 local w,h=D.w,D.h;local tall=w<750;local bag=a.screen=='bag'
 local types,count,value=T.total(a.save)
 local p=T.items[a.pick]
 local height=tall and min(350,h*.34,h-(bag and 429 or 470)) or 0
 local head=tall and (bag and 56 or 97) or 0
 local cardH=tall and 145 or min(178,h*.268)
 local top=tall and head+height or h-cardH-36
 local sx=tall and w*.5 or w*.633
 local bw=tall and min(w-24,446) or min(w*.426,456)
 backdrop(w,h,tall,top+cardH)
 local bar=header(a,w,h,tall,bag)
 if tall then
  local y=top+cardH+10
  shelf(a,12,y,w-24,h-y-10,true,bag,types)
 else
  local y=bar+min(36,h*.051)
  local sw=min(w*.31,h*.61)
  shelf(a,min(31,w*.023),y,sw,h-y-20,false,bag,types)
 end
 local sy=(bar+top)*.5
 if p then showcase(a,p,sx,sy,min((top-bar)*.94,w*(tall and .59 or .335))) end
 details(a,p,sx-bw/2,top,bw,cardH,tall,bag)
 if not tall then
  local hint=bag and (a.run.phase=='evac' and '任务秘宝在身，前往蓝圈撤离' or '离开石台会取消带货撤离') or '库存 '..number(count)..' 件    ·    总估价 '..number(value)..' 信用点'
  D.text(hint,sx,h-16,14,white,nil,true)
 end
 dialog(a,w,h)
end
return V
