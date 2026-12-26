local D=require('ui.Draw')
local U=require('ui.Deck')
local K=require('ui.Chrome')
local T=require('game.Treasure')
local min,max=math.min,math.max
local text=D.text
local gold,ice,gray,white=U.gold,U.cyan,U.gray,U.white

local function manifest(g)
 if not g.manifest then
  local list={}
  for id in pairs(g.bag) do list[#list+1]=T.items[id] end
  table.sort(list,function(l,r)
   return l.price>r.price or l.price==r.price and l.id<r.id
  end)
  g.manifest=list
 end
 return g.manifest
end

return function(a)
 local w,h=D.w,D.h;local t=w<750
 local g=a.run;local won=a.screen=='win';local r=a.reward;local list=manifest(g)
 local pw=t and min(w-26,454) or min(446,w*.42)
 local ph=t and min(419,h*.578) or min(h-60,499)
 local x=t and (w-pw)/2 or w-pw-32;local y=t and h-ph-14 or (h-ph)/2
 local cx=x+pw/2;local hero=t and w*.5 or x*.5
 local space=t and y or h
 local cy=space*.447
 if won then
  U.scene('workshop.jpg',2.2,.83)
  local iw=max(w*1.36,space*2.2)
  D.img('workshop.jpg',hero-iw*.622,cy-iw*.173,iw,iw/2.2)
 else U.scene('horizon.jpg',16/9,.72) end
 D.fade(0,space*.57,w,space*.43,0x031121,0,t and 255 or 238,true)
 if t then D.rect(0,space,w,h-space,0x031121) end
 if not t then D.fade(x-144,0,w-x+144,h,0x061322,0,194) end
 local rad=min(space*.28,(t and w or x)*.285)
 local best=list[1]
 if won and best then
  D.glow(hero,cy,rad*1.45,best.color,156)
  U.orbit(hero,cy,rad,a.time,best.color)
  K.icon(best,hero,cy,rad*1.88)
  U.label('最高单价  ·  '..best.name,hero,cy+rad+29,U.ivory,t and 18 or 23)
  U.label(K.number(best.price)..' 信用点',hero,cy+rad+55,gold,16)
 else
  U.planet(g.map.region,hero,cy,rad,a.time,won and gold or D.red)
  U.label(g.map.name,hero,cy+rad+31,white,23)
 end
 U.panel(x,y,pw,ph,won and gold or D.red)
 local function row(label,value,py,col)
  text(label,x+19,py,15,gray,'left')
  text(value,x+pw-19,py,16,col or white,'right',true)
 end
 text(won and '撤离成功' or '远征失败',cx,y+ph*.096,t and 25 or 30,won and U.ivory or 0xff9a78,nil,true)
 text(g.map.name..string.format('    %02d:%02d    击毁 %d',g.elapsed//60,math.floor(g.elapsed%60),g.kills),cx,y+ph*.185,15,gray)
 U.rule(x+17,y+ph*.245,pw-34)
 if won then
  row('搜刮入库',g.lootCount..' 件    估价 '..K.number(r.treasure),y+ph*.31,gold)
  local n=min(#list,5)
  if n==0 then text(g.kit.loot>0 and '战备已带回，前往仓库查看' or '本次没有搜刮物',cx,y+ph*.425,15,gray) end
  for i=1,n do
   local p=list[i];local span=min(pw*.18,ph*.153);local u=cx+(i-(n+1)*.5)*span
   local yy=y+ph*.425
   D.box(u-span*.46,yy-span*.46,span*.92,span*.92,0x122536,p.color,223,6)
   K.icon(p,u,yy,span*.8)
   local amount=g.bag[p.id]
   if amount>1 then D.rect(u+span*.46-25,yy+span*.46-17,25,17,0x071221,226);text('×'..amount,u+span*.46-12,yy+span*.46-9,12,white) end
  end
  row('本次收益','信用点 +'..r.coins..'   合金 +'..r.metal,y+ph*.55)
  row('密藏 '..g.opened..'/8',g.cargoOnly and '提前带货撤离' or (g.map.loot..' +1'..(r.first and '    技能点 +1' or '')),y+ph*.635,ice)
  U.rule(x+17,y+ph*.69,pw-34)
  local story=g.cargoOnly and '搜刮物已入库，本次未完成关卡任务' or g.map.story
  if g.researched then story='线索集齐  ·  '..g.researched.name..' 已入库'
  elseif g.clueProgress then story=g.difficulty.name..'  ·  现场事件 '..g.resolved..'    绝世线索 '..g.clueProgress..' / '..require('game.RunRules').clueGoal end
  text(story,cx,y+ph*.746,min(15,(pw-24)/utf8.len(story)),white)
  local hint=g.kit.loot>0 and ('搜获战备 '..g.kit.loot..' 次   ·   装备更新 '..g.kit.changes..' 次') or g.cargoOnly and '可在营地仓库出售' or r.first and (a.id==1 and '伤害 +4   ·   已开放霜裂冰原' or a.id==3 and '护盾 +20   ·   已开放菌光深林' or '新委托奖励可领取') or '战利品已入库'
  if g.bounty>0 then hint='委托完成  +'..g.bounty..' 币已计入收益' end
  text(hint,cx,y+ph*.81,15,gold)
  U.action('next',r.ending and '接收归航信号' or '返回营地',x+18,y+ph-57,pw-36,44)
 else
  text(g.timeout and '核心熔毁，撤离超时' or '与逐光号失去联系',cx,y+ph*.35,19,white,nil,true)
  row('损失物品','秘宝 '..(g.lootCount-(g.insured and 1 or 0))..'   ·   战备发现 '..g.kit.loot,y+ph*.49)
  row('损失估价',K.number(g.value-(g.insured and g.insured.price or 0))..' 信用点',y+ph*.59,gold)
  text(g.insured and ('保险舱已保留 '..g.insured.name..' × 1') or g.map.hint,cx,y+ph*.7,15,ice)
  K.button('camp','返回营地',x+16,y+ph-70,pw*.4,50)
  U.action('launch','再次降落',x+pw*.4+28,y+ph-70,pw*.6-44,50)
 end
end
