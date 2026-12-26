local D=require('ui.Draw')
local T=require('game.Treasure')
local V={}
local min=math.min
local ivory,white,gold,gray,cyan,ink=0xffedc3,0xf5f6ee,0xffda88,0xb0c6d0,0x93e4f2,0x0c1926
local function number(n)
 local v=tostring(math.floor(n))
 if #v>9 then return string.format('%.2f 亿',n/1e8) end
 return (v:reverse():gsub('(%d%d%d)','%1,'):reverse():gsub('^,',''))
end
function V.icon(item,x,y,size,dim)
 D.img(string.format('relics/%03d.png',item.id),x-size/2,y-size/2,size,size,dim and .56 or 1,true)
end
local function button(key,label,x,y,w,h,lit)
 if key then D.hit(key,x,y,w,h) end
 D.box(x,y,w,h,lit and 0x674721 or 0x162b3d,lit and 0xecc07b or 0x56798e,245,6)
 D.fade(x+3,y+2,w-6,h*.85,lit and 0xfac55c or 0x6395ad,lit and 63 or 24,0,true)
 D.line(x+6,y+1,x+w-6,y+1,lit and ivory or cyan,80)
 if label=='' then return end
 D.text(label,x+w/2,y+h/2,math.min(17,h*.41,(w-9)/utf8.len(label)),lit and gold or key and white or gray,nil,true)
end
local function tab(key,label,x,y,w,h,on)
 D.hit(key,x,y,w,h)
 if on then
  D.fade(x+2,y,w-4,h,0xf5af40,0,92,true)
  D.glow(x+w/2,y+h-5,h*.59,gold,86)
  D.line(x+4,y+h-1,x+w-4,y+h-1,gold,255,2)
  D.circle(x+w/2,y+h-2,7,gold,215,nil,2)
 end
 D.text(label,x+w/2,y+h*.53,math.min(21,h*.365,(w-10)/utf8.len(label)),on and ivory or gray,nil,true)
end
local function header(a,w,h,tall,bag,title,links,back,caption)
 local hh=tall and 56 or min(76,h*.122)
 D.rect(0,0,w,hh,0x0f1e2c,251);D.fade(0,0,w,hh,0x314554,0,105,true);D.line(0,hh,w,hh,0x678ca2,223,1.4)
 local logo=tall and 113 or min(w*.186,hh*3.25)
 local lh=hh*(tall and 1 or 1.23)
 D.poly({-1,-1,logo,-1,logo-lh*.49,lh-5,logo-lh*.56,lh,-1,lh},0x162f3e,255,0x5b8699,1.6)
 local lx=logo*.405;local lw=logo*.63
 D.img('logo.png',lx-lw/2,lh*.23,lw,lh*.48,1,true)
 if not tall then
  D.diamond(lx,lh*.18,5,ink,242,cyan);D.diamond(lx,lh*.18,2,gold)
  for _,k in ipairs({-1,1}) do D.line(lx+10*k,lh*.18,lx+lw*.35*k,lh*.18,ivory,140,1) end
 end
 D.text(title or (bag and '远征背包' or '营地仓库'),lx,lh*.82,tall and 11 or 14,gold,nil,true)
 local backW=tall and 83 or 122
 local bx=w-backW-(tall and 9 or 20)
 button(back or (bag and 'resume' or 'back'),caption or (bag and '继续探索' or a.stashFrom=='vault' and '返回图鉴' or a.stashFrom=='map' and '返回星图' or '返回营地'),bx,(hh-40)/2,backW,40)
 if bag then
  local step=min(134,(bx-logo)*.5)
  tab('goods','秘宝',logo,0,step,hh,not a.kitPage)
  tab('kit','战备',logo+step,0,step,hh,a.kitPage~=nil)
  if bx-logo>step*2+192 then D.text('秘宝估价  '..number(a.run.value),bx-25,hh/2,16,gold,'right') end
  return hh
 end
 local cw=tall and (bx-logo)/2 or min(125,w*.115)
 for i=1,2 do
  local left=bx-(3-i)*cw
  local sw=tall and 20 or 32
  V.icon(T.items[i==1 and 5 or 114],left+sw*.52,hh/2,sw)
  local tx=left+sw+4
  D.text(i==1 and '信用点' or '合金',tx,hh*.35,tall and 10 or 13,gray,'left')
  local num=number(i==1 and a.save.coins or a.save.metal)
  D.text(num,tx,hh*.68,min(tall and 13 or 17,(cw-sw-6)/(utf8.len(num)*.61)),white,'left',true)
 end
 local start=tall and 0 or logo+3;local total=tall and w or min(bx-cw*2-start-12,465)
 local ty=tall and hh or 0;local th=tall and 41 or hh
 if tall then D.rect(0,ty,w,th,0x122536,248) end
 if links then
  local step=total/#links
  for i,t in ipairs(links) do tab(t[1],t[2],start+step*(i-1),ty,step,th,t[1]==a.screen) end
  return ty+th
 end
 local off=start
 for i,label in ipairs({'战利品','秘宝收藏','战备','装备','黑市'}) do
  local tw=total*({.23,.27,.17,.17,.16})[i]
  tab(({'goods','collection','kit','gear','shop'})[i],label,off,ty,tw,th,i==(a.kitPage and 3 or a.collecting and 2 or 1))
  off=off+tw
 end
 return ty+th
end
V.button=button
V.tab=tab
V.header=header
V.number=number
return V
