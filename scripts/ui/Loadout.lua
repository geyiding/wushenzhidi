local Imprints=require('game.Imprints')
local D=require('ui.Draw')
local U=require('ui.Deck')
local Chrome=require('ui.Chrome')
local Weapon=require('ui.Armory')
local C=require('game.Career')
local K=require('game.FieldKit')
local Treasure=require('game.Treasure')
local L={}
local T,min,max=D.text,math.min,math.max
local gold,ice,white,gray,ink=U.gold,U.cyan,U.white,U.gray,U.ink
local tabs={'武器','护甲','特种弹','补给','配件'}
local counts={9,6,4,3,3}
local function info(a,page,id)
 local s=a.save;local g=a.screen=='bag' and a.run;local k=g and g.kit
 local o={col=ice,owned=false}
 if page==1 then
  local w=C.weapons[id]
  local tier
  if k then tier=k.guns[id] elseif id==1 or s['own'..id]==1 then tier=max(1,s['tier'..id]) end
  o.name=w[1];o.owned=tier~=nil and tier~=false;o.active=(g and g.stats.gun or s.gun)==id
  local mask=k and k.traits[id] or s['trait'..id]
  o.note=tier and mask>0 and Imprints.describe(mask) or w[6];o.tag=tier and K.grade[tier] or '未获得';o.col=tier and K.color[tier] or gray
  o.detail=o.tag..'   ·   伤害 '..C.damage(s,id,k)..'   ·   射程 '..w[3]..' 米'
  o.action='gun';o.hint='搜武器箱，守卫箱保底稀有'
 elseif page==2 then
  local v=K.armor[id];local dur=k and k.dur[id] or not k and s['vest'..id]==1 and v[2]
  o.name=v[1];o.owned=dur~=nil and dur~=false;o.active=(k and k.rig or s.rig)==id
  o.col=v[5];o.tag=o.owned and '耐久 '..dur or '未获得'
  o.detail='耐久 '..(dur or v[2])..' / '..v[2]..'    ·    吸收 '..v[3]..'%'
  o.note=dur==0 and '耐久耗尽，使用装甲维修包' or v[6]
  o.action='vest';o.hint='搜护甲箱或铁壳卫遗物'
 elseif page==5 then
  o.name=K.mods[id][1];o.note=K.mods[id][2];o.col=0xd5a0ff
  o.owned=k and k.mods[id] or not k and s['mod'..id]==1;o.active=(k and k.chip or s.chip)==id
  o.tag=o.owned and '已获得' or '未获得';o.detail='配件槽   ·   同时生效 1 件'
  o.action='mod';o.hint='搜配件箱或护盾塔遗物'
 else
  local i=page==4 and id+4 or id
  local b=K.stock[i];local n=k and k.stock[i] or s['supply'..i];o.col=b[4]
  o.name=b[1];o.note=b[3];o.action='use';o.idx=i
  o.owned=n>0;o.active=k and k.ammo==i or not k and s['pack'..i]==1
  o.tag='× '..Chrome.number(n)
  o.detail=g and (i<=4 and '按次消耗，耗尽切回常规弹' or ('当前剩余 '..n..' 件')) or
    ('每次出发携带 '..b[2]..(i<=4 and ' 发' or ' 件')..'，不足则带余量')
  o.hint=page==3 and '探索弹药箱' or '搜寻医疗箱'
 end
 o.idx=o.idx or id
 if o.action=='use' then
  if not g then o.button=o.active and '取消携带' or '出发携带'
  elseif page==3 then o.button=o.active and '常规弹' or '装填'
  else o.button='使用' end
 else o.button=o.active and (page==1 and '已装备' or '卸下') or '装备' end
 o.enabled=(o.owned or o.active) and not (page==1 and o.active)
 if not o.owned and not o.active then
  local key=({[1]='own',[2]='vest',[5]='mod'})[page]
  local stored=g and (key and s[key..id]==1 or o.action=='use' and s['supply'..o.idx]>0)
  o.button=stored and '未携带' or '未获得'
  if stored then
   o.tag='在仓库';o.hint='已入库，下次出发前可在仓库选择'
   if page==1 then o.detail=o.detail:gsub('未获得','未携带') end
  end
 end
 return o
end
function L.open(a,page)
 a.kitPage=page;a.kitPick=1
 for i=1,counts[page] do
  local o=info(a,page,i)
  if o.active then a.kitPick=i;break end
  if o.owned and not info(a,page,a.kitPick).owned then a.kitPick=i end
 end
end
function L.action(a,key,act,i,persist)
 if a.screen~='bag' and a.screen~='stash' then return false end
 if key=='kit' then
  local k=a.screen=='bag' and a.run.kit
  L.open(a,k and k.lastPage or 2)
  if k and k.lastPick then a.kitPick=k.lastPick end
 elseif not a.kitPage then return false
 elseif key=='goods' or key=='collection' then a.kitPage=nil;return false
 elseif act=='kitpage' and counts[i] then L.open(a,i)
 elseif act=='kititem' and i>0 and i<=counts[a.kitPage] then a.kitPick=i
 elseif key=='applykit' then
  local o=info(a,a.kitPage,a.kitPick)
  if not o.enabled then return true end
  local index=o.idx;local s=a.save
  if a.screen=='bag' then
   local ok,msg=K.action(a.run,o.action,index)
   a.flash=msg or (o.name..' · '..(o.button=='常规弹' and '已切回常规弹' or '已'..o.button))
   if ok then
    local fx=o.action=='use' and (({[5]='med',[6]='charge',[7]='repair'})[index] or 'cell') or 'equip'
    require('game.Sound').play(fx)
   end
  else
   if o.action=='gun' then s.gun=index
   elseif o.action=='vest' then s.rig=o.active and 0 or index
   elseif o.action=='mod' then s.chip=o.active and 0 or index
   else s['pack'..index]=o.active and 0 or 1 end
   require('game.Sound').play(o.action=='use' and 'pack' or 'equip');persist(a);a.flash=o.name..' · '..(o.action=='use' and (o.active and '已取消携带' or '每次出发携带') or o.active and '已卸下' or '已装备')
  end
  a.untilTime=a.time+1.35
 else return false end
 if key~='applykit' then a.flash=nil end
 a.lock=key=='applykit' and .23 or .11;D.buttons={}
 return true
end
function L.draw(a)
 local w,h=D.w,D.h;local tall=w<750;local bag=a.screen=='bag'
 local page=a.kitPage;local idx=a.kitPick;local o=info(a,page,idx)
 local top=tall and (bag and 56 or 97) or min(76,h*.122)
 local sw=tall and w-24 or min(438,w*.41)
 local sx=tall and 12 or 22;local sh=tall and min(282,(h-top)*.42) or min(h-top-47,474)
 local sy=tall and h-sh-10 or top+(h-top-sh)*.5
 local cx=tall and w*.5 or (w+sx+sw)*.5
 local pw=min(tall and w-24 or w-sw-80,465)
 local ph=tall and 170 or 180;local py=tall and sy-ph-9 or h-ph-25
 local stageH=py-top+16
 D.rect(0,0,w,h,ink)
 local bg=page==2 or page==4
 local scene=bg and 'training' or 'armory'
 if not tall then
  U.scene('scenes/armory.jpg',2.2,.5,.54)
  D.rect(0,top,w,h-top,ink,188)
 end
 local start=tall and 0 or sx+sw-24
 local swide=w-start;local height=stageH
 local u,v,iw,ih=U.stage(scene,start,top,swide,height,bg and .5 or .358,bg and .49 or .664,.5,bg and .45 or .8,1)
 if bg then
  local rig=K.armor[idx];local mx,my=u+iw*.503,v+ih*.384
  local col=o.col;local pulse=math.sin(a.time*3)
  D.glow(mx,my,ih*.118,col,76+pulse*24)
  local label=page==2 and '吸收 '..rig[3]..'%' or '补给预览'
  if page==4 and bag then
   local g=a.run;local k=g.kit
   if idx==1 then label='生命 '..math.ceil(g.p.hp)..'/'..g.stats.hp
   elseif idx==2 then label='护盾 '..math.ceil(g.p.shield)..'/'..g.p.maxShield
   elseif k.rig==0 then label='未穿甲'
   else label='耐久 '..k.dur[k.rig]..'/'..K.armor[k.rig][2] end
  end
  local lx=math.min(w-72,mx+swide*.30);local ly=my-ih*.075
  local len=math.min(126,(w-lx)*2-12)
  if ly>top+24 and ly<py-20 and lx-len/2>mx+20 then
   D.circle(mx,my,5+pulse,col,199,1.4);D.circle(mx,my,2.2,white)
   D.line(mx+6,my,mx+24,ly,col,166,1.4);D.line(mx+24,ly,lx-len/2,ly,col,166,1.4)
   D.box(lx-len/2,ly-15,len,30,ink,col,211,5)
   T(label,lx,ly,math.min(14,(len-6)/utf8.len(label)),col,nil,true)
  end
 end
 D.fade(start,top,32,height,ink,tall and 0 or 180,0)
 D.fade(0,py-56,w,88,ink,0,200,true)
 if not bg then
  local gun=page==1 and idx or bag and a.run.stats.gun or a.save.gun
  if (page==3 or page==5 and idx==2) and gun>=7 then gun=1 end
  local y=top+(py-top)*.46
  D.glow(cx,y,min(pw*.56,stageH*.64),o.col,95)
  Weapon(gun,cx,y,pw*.95,(py-top)*.74)
 end
 Chrome.header(a,w,h,tall,bag)
 U.panel(sx,sy,sw,sh,ice,246)
 for i,label in ipairs(tabs) do Chrome.tab('kitpage'..i,label,sx+6+(i-1)*(sw-12)/5,sy+2,(sw-12)/5,44,page==i) end
 local cols=page==1 and 3 or tall and (page==2 or page==3) and 2 or 1
 local rows=math.ceil(counts[page]/cols)
 local cw=(sw-18)/cols;local ch=(sh-81)/rows
 for i=1,counts[page] do
  local b=info(a,page,i);local x=sx+9+(i-1)%cols*cw;local y=sy+50+((i-1)//cols)*ch
  local col=b.owned and b.col or gray
  D.hit('kititem'..i,x,y,cw,ch)
  if page==1 then
   D.box(x+3,y+3,cw-6,ch-6,idx==i and 0x324555 or 0x0c1c29,idx==i and gold or b.owned and col or 0x365265,240,6)
   Weapon(i,x+cw*.5,y+ch*.45-3,cw-18,ch-25)
   T(b.name,x+cw*.5,y+ch-13,13,col,nil,true)
  else
   local on=idx==i;local tx=x+15
   D.fade(x+3,y+2,cw-7,ch-5,on and gold or col,on and 61 or 13,0)
   D.line(x+5,y+ch-1,x+cw-6,y+ch-1,on and gold or 0x436177,on and 193 or 108,1)
   D.line(x+4,y+6,x+4,y+ch-7,on and gold or col,on and 255 or 119,on and 3 or 1.5)
   if not tall then
    if page==2 then
     local v=K.armor[i]
     T(b.name,tx,y+ch*.31,17,b.owned and white or gray,'left',true)
     T(b.tag,tx,y+ch*.69,14,col,'left')
     T('吸收 '..v[3]..'%',x+cw*.46,y+ch*.31,14,col,'left')
     D.bar(x+cw*.46,y+ch*.64,cw*.28,7,v[3]/100,col)
    else
     T(b.name,tx,y+ch*.29,18,b.owned and white or gray,'left',true)
     T(b.note,tx,y+ch*.68,15,gray,'left')
     T(b.tag,x+cw-13,y+ch*.29,16,col,'right',true)
    end
   else
    T(b.name,tx,y+ch*.31,15,b.owned and white or gray,'left',true)
    T(b.tag,tx,y+ch*.70,13,col,'left')
    if page==2 then T(K.armor[i][3]..'%',x+cw-13,y+ch*.31,13,col,'right') end
   end
   if b.active then T(b.action~='use' and '已装备' or bag and '已装填' or '携带',x+cw-13,y+ch*.69,12,gold,'right') end
  end
  if b.active and page==1 then D.diamond(x+13,y+13,4,gold) end
 end
 T(bag and '安全撤离后入库，失败丢失本局物资' or (page==3 or page==4) and '出发扣库存，未撤离会损失携带的物资' or '已解锁装备保留，护甲出发时修满',sx+sw/2,sy+sh-16,13,gray)
 local x=cx-pw/2;U.panel(x,py,pw,ph,o.col,242)
 T(o.name,cx,py+24,21,o.col,nil,true)
 T(o.detail,cx,py+50,15,white)
 T(o.note,cx,py+73,14,ice)
 local note=not o.owned and o.hint or page==2 and '护盾耗尽后由护甲分担伤害' or page==1 and '同枪保留最高品质，可查看备用词条' or page==3 and '热武器通用，按开火次数消耗' or page==4 and '撤离后剩余物资返库' or '装备后立即生效'
 if a.flash and a.time<a.untilTime then note=a.flash end
 T(note,cx,py+ph-68,13,gold)
 local dock,near
 if bag then dock,near=Treasure.dock(a.run) end
 if page==1 and o.owned then
  local bw=(pw-42)/3
  Chrome.button(bag and (dock and 'depart' or 'resume') or 'goods',bag and (dock and (near and '带货撤离' or '标记石台') or '继续探索') or '查看秘宝',x+13,py+ph-52,bw,40)
  Chrome.button('traits',bag and '词条' or '词条重铸',x+21+bw,py+ph-52,bw,40,true)
  Chrome.button(o.enabled and 'applykit' or nil,o.button,x+29+2*bw,py+ph-52,bw,40,o.enabled)
  return
 end
 local bw=(pw-36)/2
 Chrome.button(bag and (dock and 'depart' or 'resume') or 'goods',bag and (dock and (near and '带货撤离' or '标记石台') or '继续探索') or '查看秘宝',x+13,py+ph-52,bw,40)
 Chrome.button(o.enabled and 'applykit' or nil,o.button,cx+5,py+ph-52,bw,40,o.enabled)
end
return L
