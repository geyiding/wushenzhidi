local D=require('ui.Draw')
local U=require('ui.Deck')
local Chrome=require('ui.Chrome')
local Weapon=require('ui.Armory')
local A=require('game.Arcade')
local T=require('game.Treasure')
local C=require('game.Career')
local V={}
local pi,sin,cos,min,max=math.pi,math.sin,math.cos,math.min,math.max
local gold,white,gray,ink=0xffcb68,0xfff3da,0xadcad7,0x07121f
local function screw(x,y)
 D.circle(x,y,5,0x061220);D.circle(x,y-1,3.5,0x78909b)
 D.line(x-2,y+1,x+2,y-3,ink,201,1.4)
end
local function lamp(x,y,r,c,on)
 D.circle(x,y,r+2,ink);D.circle(x,y,r,c,on and 245 or 47)
 if on then D.glow(x,y,r*3,c,147);D.circle(x,y-1,r*.52,white,233) end
end
local function wheel(a,m,x,y,w,h)
 local small=w<490;local cw=(w-(small and 56 or 96))/3
 local rh=min(h-50,cw*2.34);local cy=y+h*.46
 local top=cy-rh*.5;local rail=x+cw*3
 local win=m.state=='settled' and A.payout(m) or nil
 if small then
  for i=1,5 do
   local px=x+w/2+(i-3)*38
   D.diamond(px,y+5,4,m.symbols[i].color,235)
   if i<5 then D.line(px+8,y+5,px+30,y+5,0x567785,166,1) end
  end
 end
 D.box(x-4,top-8,cw*3+8,rh+16,0x030b14,0xc89754,255,12)
 for i=1,3 do
  local u=x+(i-1)*cw+3;local width=cw-6;local mid=u+width*.5
  local match=win and m.symbols[m.reels[i]]==win
  local active=m.state=='choice' and m.selected==i or match
  local pos=A.position(m,i);local center=math.floor(pos+.5)
  local color=active and gold or 0x6e9aa9
  D.box(u,top,width,rh,0x0f2633,color,255,7)
  nvgSave(D.vg);nvgScissor(D.vg,u+2,top+3,width-4,rh-6)
  for j=center-1,center+1 do
   local p=m.symbols[(j-1)%#m.symbols+1]
   local py=cy+(j-pos)*width*.97
   local size=width*(.94-.17*min(1,math.abs(j-pos)))
   D.glow(mid,py,width*.71,p.color,110)
   Chrome.icon(p,mid,py,size)
  end
  D.fade(u,top,width,rh*.32,ink,253,0,true)
  D.fade(u,top+rh*.68,width,rh*.32,ink,0,254,true)
  nvgRestore(D.vg)
  for side=-1,1,2 do
   local dx=mid+(width*.5-2)*side
   D.poly({dx,cy-6,dx-7*side,cy,dx,cy+6},gold,248)
   if active then D.line(dx,top+6,dx,top+rh-6,gold,235,2.8) end
  end
  if win then
   if match then
    D.glow(mid,cy,width*.64,gold,78+48*sin(m.t*11))
    D.text('命中',mid,top+rh+24,14,gold,nil,true)
   else D.rect(u,top+4,width,rh-8,ink,153) end
  elseif m.state=='choice' then
   D.hit('reel'..i,u,top-6,width,rh+38)
   D.text(active and '补转' or '保留',mid,top+rh+24,15,active and gold or gray,nil,true)
  else lamp(mid,top+rh+21,4,gold,not m.stops or not m.stops[i]) end
 end
 local lx=rail+(w-3*cw)*.57;local r=small and 18 or 25;local range=rh*.74
 local pivot=cy+rh*.19
 local travel=a.pull and a.pull.value or m.state=='rolling' and max(0,1-m.t*2.8) or 0
 local ball=cy-range*.5+travel*range
 D.box(lx-r*.66,top-3,r*1.32,rh+6,0x1a303f,0x728e98,255,8)
 D.line(lx,cy-range*.5,lx,cy+range*.5,ink,255,10)
 for i=0,6 do D.line(lx-r*.55,cy+range*(i/6-.5),lx-r*.34,cy+range*(i/6-.5),0xa4c5d1,150,1.4) end
 D.circle(lx,pivot,r*.86,0x050d15);D.circle(lx,pivot,r*.72,0x9daeb1)
 D.circle(lx,pivot,r*.53,0x465465)
 D.line(lx,pivot,lx,ball,0x0c1419,255,13)
 D.line(lx,pivot,lx,ball,0xc9d6d5,255,8);D.line(lx-2,pivot,lx-2,ball,white,245,2)
 D.glow(lx,ball,r*1.75,0xff5b27,136)
 D.circle(lx,ball+3,r+1,0x410e14);D.circle(lx,ball,r,0xa3201c)
 D.circle(lx-1,ball-2,r*.88,0xf04424);D.circle(lx-3,ball-6,r*.62,0xff8b4b,196)
 D.circle(lx-r*.29,ball-r*.46,r*.25,0xffe8b6,229)
 if m.state=='idle' or m.state=='choice' then
  D.hit('lever',lx-r-7,cy-range*.5-r-6,2*r+14,range+2*r+12)
  a.leverRange=range
  D.text('下拉',lx,top+rh+24,14,gold,nil,true)
 end
end
local function point(x,y,r,b) return x+sin(b)*r,y-cos(b)*r end
local function dial(m,x,y,w,h)
 local cx,cy=x+w/2,y+h/2;local r=min(h*.435,w*.32)
 local theta=m.state=='hit' and m.frozen or m.state=='idle' and 0 or A.angle(m)
 local center=m.center or 1.3;local width=m.width or .61
 if w>530 then
  local mx=cx-w*.343
  D.glow(mx,cy,94,D.ice,95);Weapon(m.gun,mx,cy-8,w*.25,92)
  D.text(C.weapons[m.gun][1],mx,cy+58,16,white,nil,true)
  local mx2=cx+w*.34
  D.text('校准进度',mx2,cy-58,16,D.ice,nil,true)
  for i=1,3 do
   D.box(mx2-59,cy-31+(i-1)*31,118,25,i<=m.hits and 0x1c636e or 0x10242f,0x345263,245,4)
   D.text(({'优良','稀有','史诗'})[i]..'   '..i..' 击',mx2,cy-18+(i-1)*31,14,i<=m.hits and white or gray)
  end
 end
 D.circle(cx,cy,r+11,ink);D.circle(cx,cy,r+9,0x648d9f,221,2)
 D.glow(cx,cy,r,0x197ca2,125);D.circle(cx,cy,r*.74,0x638599,182,1)
 for i=0,119 do
  local a=i*pi/60;local d=math.abs((a-center+pi)%(pi*2)-pi)
  local color=d<width*.32 and gold or d<width and D.ice or 0x456678
  local u,v=point(cx,cy,r,a);local j,k=point(cx,cy,r*(d<width and .77 or i%5==0 and .82 or .91),a)
  D.line(j,k,u,v,color,253,d<width and r*.059 or 1.9)
 end
 local x1,y1=point(cx,cy,r*.58,theta);local x2,y2=point(cx,cy,r*1.04,theta)
 D.line(x1,y1,x2,y2,0x04111c,255,8);D.line(x1,y1,x2,y2,white,255,4)
 D.glow(x2,y2,14,white,199)
 local label=m.state=='hit' and (m.bull and '完美' or m.good and '命中' or '偏离') or m.state=='idle' and '待机' or '第 '..m.round..' 轮'
 D.text(label,cx,cy-10,21,m.state=='hit' and not m.good and 0xff8564 or gold,nil,true)
 D.text('命中 '..m.hits..' / 3',cx,cy+17,14,white)
 for j=1,3 do lamp(cx+(j-2)*20,cy+38,4,D.ice,j<=m.hits) end
end
local pads={0x56e3ff,0xffb74f,0x74e699,0xff86c1}
local function memory(m,x,y,w,h)
 local size=min((w-16)/2,(h-46)/2,115);local cx=x+w/2
 if w>530 then
  for _,d in ipairs({-1,1}) do
   local u=cx+d*w*.345;local v=y+h*.53
   D.circle(u,v,74,0x0c2231);D.circle(u,v,69,0x497084,180,2)
   for j=1,26 do
    local b=j*2*pi/26
    local r=44+(m.lit and 12+7*sin(m.t*28+j*2.4) or 4)
    D.line(u+cos(b)*34,v+sin(b)*34,u+cos(b)*r,v+sin(b)*r,m.lit and pads[m.lit] or 0x477183,230,4)
   end
   D.glow(u,v,42,m.lit and pads[m.lit] or D.ice,m.lit and 205 or 74)
   D.circle(u,v,17,0x0a1824);lamp(u,v,7,m.lit and pads[m.lit] or D.ice,m.lit~=nil)
  end
 end
 for i=1,#m.pattern do
  local done=m.state=='input' and i<m.index
  lamp(cx+(i-(#m.pattern+1)/2)*25,y+10,5,done and pads[m.pattern[i]] or D.ice,done or m.state=='show' and i<=math.floor((m.t-.35)/.62)+1)
 end
 for i=1,4 do
  local u=cx+(i-1)%2*(size+12)-size-6;local v=y+30+((i-1)//2)*(size+10)
  local c=pads[i];local on=m.lit==i
  D.box(u,v,size,size,0x030f19,0x375467,255,11)
  D.box(u+4,v+4,size-8,size-10,on and c or 0x152c3d,c,254,9)
  D.fade(u+6,v+6,size-12,size-14,c,on and 193 or 61,0,true)
  if on then D.glow(u+size/2,v+size/2,size*.86,c,205) end
  D.text(tostring(i),u+size/2,v+size*.45,34,on and ink or c,nil,true)
  for j=1,i do D.diamond(u+size/2+(j-(i+1)/2)*10,v+size*.79,3.1,on and ink or c) end
  if m.state=='input' then D.hit('pad'..i,u,v,size,size) end
 end
end
local function result(m,x,y,w,h)
 local cx=x+w/2;local cy=y+h*.44;local col=T.colors[m.tier]
 local show=min(1,m.t*3.8)
 local size=min(w*.7,h*.77)*(.52+.48*show+.23*sin(show*pi))
 cy=cy+h*.16*(1-show)^2
 for j=1,20 do
  local t=min(1,m.t*(.87+(j%5)*.09));local angle=j*2.4
  local r=(.3+.7*t)*min(w*.44,h*.94)
  D.diamond(cx+r*cos(angle),cy+r*sin(angle)*.48,3.8*(1-t),col,220*(1-t))
 end
 D.glow(cx,cy,size*.95,col,144);U.orbit(cx,cy,size*.47,m.t,col)
 if m.item then Chrome.icon(m.item,cx,cy,size)
 elseif m.weapon then Weapon(m.weapon,cx,cy,min(w*.94,size*2.2),size*.94)
 else
  Weapon(m.gun,cx,cy,min(w*.86,size*2),size*.86)
 end
 D.text(m.label,cx,y+h-13,min(21,(w-10)/utf8.len(m.label)),white,nil,true)
end
function V.draw(a)
 local m=a.machine;local state=m.state;local w,h=D.w,D.h;local small=w<750
 local pw=min(w-22,small and 472 or 702);local ph=min(h-30,small and 546 or 526)
 local x=(w-pw)/2;local y=(h-ph)/2;local cx=w/2;local col=A.colors[m.kind]
 D.rect(0,0,w,h,0x03111c,158)
 D.glow(cx,y+ph*.5,pw*.83,col,52)
 D.box(x-4,y+3,pw+8,ph+6,0x030914,0x162333,254,23)
 D.box(x,y,pw,ph,0x2c4457,0x98b9c6,255,21)
 D.box(x+6,y+6,pw-12,ph-12,0x102230,0x07131a,255,17)
 D.fade(x+10,y+13,pw-20,ph*.33,0x4c778c,92,0,true)
 for _,sx in ipairs({x+16,x+pw-16}) do screw(sx,y+17);screw(sx,y+ph-17) end
 for _,d in ipairs({-1,1}) do for i=1,(small and 3 or 7) do
  lamp(cx+d*(84+i*14),y+39,3.2,col,(i+math.floor(a.time*5))%4~=1)
 end end
 D.text(A.names[m.kind],cx,y+38,24,col,nil,true)
 local hint,sub,btn
 if m.kind==1 then
  hint=state=='choice' and '点一列补转，或直接收下当前奖励' or '相同图案出多件，全不同取中间'
  if state=='choice' and not small and not a.touch then hint='点击或按 1 至 3 选列，空格补转，C 收下' end
  sub=m.first and '每次远征免费一次  ·  可补转一列' or '深层机台  ·  有机会获得传说秘宝'
  if state=='choice' then local p,n=A.payout(m);sub='当前可领   '..p.name..'  × '..n end
  if state=='settled' then
   local p,n=A.payout(m)
   hint=({'中间图案出货','双连命中','三连命中'})[n]
   sub=p.name..'  × '..n
  elseif state~='rolling' then btn=state=='choice' and '补转一列' or '拉动拉杆' end
 elseif m.kind==2 then
  hint='指针进入蓝区按停，金色区域算完美'
  sub=m.retry and state=='idle' and '未命中，可重新挑战' or '目标  '..C.weapons[m.gun][1]..'   ·   两次完美再升一档'
  if state=='idle' then btn=m.retry and '重新校准' or '开始校准' elseif state=='sweep' then btn='按停' end
 else
  hint=state=='show' and '记住亮灯顺序' or state=='wrong' and '顺序有误，再看一次' or '按亮灯顺序点按四块感应板'
  sub=m.errors>0 and '按对仍可获得机关箱秘宝' or '首次全对可获得守卫箱秘宝'
  if state=='input' and not small and not a.touch then hint='按 1 至 4 重现顺序，按 R 重播' end
  if state=='idle' then btn='播放序列' elseif state=='input' then btn='再看一次' end
 end
 if not small and not a.touch and btn and state~='choice' and state~='input' then btn='空格  '..btn end
 if m.done then
  hint=m.waiting and '背包已满  ·  需要整理' or m.converted and '同款武器已拥有  ·  自动换成补给' or '出货完成  ·  已放入背包'
  sub=m.item and '估价 '..(m.item.price*m.amount)..' 信用点  ·  撤离后入库' or '装备与补给将在撤离后入库'
 end
 D.text(hint,cx,y+78,16,white)
 D.box(x+17,y+100,pw-34,ph-231,0x050f18,0x536f7d,253,13)
 local draw=m.done and result or m.kind==2 and dial or memory
 if not m.done and m.kind==1 then wheel(a,m,x+30,y+111,pw-60,ph-255)
 else draw(m,x+28,y+110,pw-56,ph-252) end
 D.text(sub,cx,y+ph-105,min(16,(pw-46)/utf8.len(sub)),m.done and gold or gray)
 local by=y+ph-77;local ww=pw-58
 if m.done then U.action('back',m.waiting and '整理背包' or '继续探索',x+29,by,ww,48)
 else
  local bw=ww*(state=='choice' and .23 or .33)
  Chrome.button('back',state=='settled' and '跳过' or '离开',x+29,by,bw,48)
  local left=x+39+bw;local rest=ww-bw-10
  if state=='choice' then
   local take=(rest-9)*.46;Chrome.button('collect','收下',left,by,take,48)
   left=left+take+9;rest=rest-take-9
  end
  if btn then U.action(state=='input' and 'replay' or 'primary',btn,left,by,rest,48)
  else D.text(state=='settled' and '正在出货' or state=='rolling' and '转轮运转中' or state=='hit' and '正在校准' or '正在播放',left+rest*.5,by+23,17,col) end
 end
end
return V
