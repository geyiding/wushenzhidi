local Director=require('game.Director')
-- Shared overlays for the existing star chart, cargo screen and loadout.
local R=require('game.RunRules')
local I=require('game.Imprints')
local C=require('game.Career')
local T=require('game.Treasure')
local K=require('game.FieldKit')
local D=require('ui.Draw')
local U=require('ui.Deck')
local H=require('ui.Chrome')
local Weapon=require('ui.Armory')
local S=require('game.Sound')
local P={}
local min,max=math.min,math.max
local gold,ice,white,gray=U.gold,U.cyan,U.white,U.gray
local B=H.button
local function refresh(a)
 a.lock=.17;a.pull=nil;a.aimTap=nil;a.joy=nil;D.buttons={}
end
local function close(a)
 a.panel=nil;a.deal=nil;a.panelNote=nil;a.confirmRoll=nil;a.charge=nil;refresh(a)
end
function P.open(a,which)
 a.panel=which;a.panelNote=nil;a.confirmRoll=nil;a.charge=nil
 if which=='plan' then
  a.wantRank=min(a.rank or 1,R.unlocked(a.save,a.id));a.wantJob=a.contract or 0
  a.jobPage=1;a.offers=R.offers(a.save,a.wantJob)
 elseif which=='swap' then T.plan(a.run) end
 refresh(a)
end
local function masks(a)
 local i=a.kitPick
 if a.screen=='bag' then
  local k=a.run.kit;return k.traits[i],k.spares[i],k.guns[i]
 end
 return a.save['trait'..i],a.save['spare'..i],max(1,a.save['tier'..i])
end
function P.action(a,key,persist)
 if not a.panel then return false end
 local p=a.panel;local s=a.save;local g=a.run
 local action,num=key:match('^(%a+)(%d+)$');local i=tonumber(num)
 a.panelNote=nil
 if p=='swap' then
  if key=='accept' or key=='pass' then
   local accepted=key=='accept'
   if T.resolve(g,accepted) then S.play(accepted and 'pack' or 'ui') end
   close(a)
  end
  return true
 elseif key=='back' or key=='closePanel' then close(a);return true end
 if p=='plan' or p=='base' then
  if key=='base' or key=='plan' then a.panel=key;a.charge=nil
  elseif action=='rank' and R.levels[i] then
   if i<=R.unlocked(s,a.id) then a.wantRank=i
   else a.panelNote='先以'..R.levels[i-1].name..'难度完成本图主任务' end
  elseif key=='otherJobs' then a.jobPage=a.jobPage%math.ceil(#a.offers/4)+1
  elseif action=='job' and R.contracts[i] then a.wantJob=a.wantJob==i and 0 or i
  elseif action=='expand' and R.upgrades[i] then
   if a.charge~=i then a.charge=i
   elseif R.purchase(s,i) then persist(a);S.play('coins');a.charge=nil;a.panelNote='升级完成'
   else a.charge=nil;a.panelNote='信用点或合金不足' end
  elseif key=='applyPlan' then a.rank=a.wantRank;a.contract=a.wantJob;close(a);return true end
 elseif p=='trade' then
  if action=='barter' and a.deal.o.offers[i] then a.tradePick=i
  elseif key=='exchange' and Director.exchange(g,a.deal,a.tradePick) then
   S.play('coins');close(a);return true
  end
 elseif p=='traits' then
  local id=a.kitPick;local old,spare,tier=masks(a)
  if key=='swapTraits' and spare>0 then
   if a.screen=='bag' then
    g.kit.traits[id],g.kit.spares[id]=spare,old
    if g.stats.gun==id then K.refresh(g) end
   else s['trait'..id],s['spare'..id]=spare,old;persist(a) end
   a.confirmRoll=nil;a.panelNote='已切换词条';S.play('equip')
  elseif key=='roll' and a.screen=='stash' and tier>=2 then
   if not a.confirmRoll then a.confirmRoll=true
   else
    if I.reforge(s,id) then persist(a);S.play('repair');a.panelNote='备用词条已重铸'
    else a.panelNote='信用点或合金不足' end
    a.confirmRoll=nil
   end
  end
 elseif p=='manage' and a.screen=='bag' and g.bag[a.pick] then
  if key=='secure' and s.locker==1 then
   if g.secured==a.pick then g.secured=nil else g.secured=a.pick end
   close(a);S.play('unlock');return true
  elseif key=='discard' then
   if T.remove(g,a.pick,1) then
    require('ui.Cargo').select(a,g.id);close(a);S.play('ui');return true
   else a.panelNote='请先解除保险' end
  end
 end
 refresh(a);return true
end
local function names(ids)
 local list,n={},{}
 for _,id in ipairs(ids) do
  if not n[id] then list[#list+1]=id;n[id]=0 end
  n[id]=n[id]+1
 end
 for i,id in ipairs(list) do list[i]=T.items[id].name..' ×'..n[id] end
 return list
end
function P.draw(a)
 D.buttons={}
 local s,g=a.save,a.run;local p=a.panel
 local w=min(D.w-24,494);local h=p=='manage' and 415 or p=='swap' and 548 or 554
 local cx=D.w/2;local x,y=cx-w/2,(D.h-h)/2;local left=x+18;local span=w-36
 local function txt(str,offset,sz,c)
  D.text(str,cx,y+offset,min(sz,(span-4)/math.max(1,utf8.len(str))),c or white,nil,true)
 end
 local function pair(k1,t1,k2,t2)
  B(k1,t1,left,y+h-63,span/2-5,46)
  B(k2,t2,cx+5,y+h-63,span/2-5,46,k2~=nil)
 end
 D.rect(0,0,D.w,D.h,0x020b15,201);U.panel(x,y,w,h,ice,254)
 if p=='plan' or p=='base' then
  H.tab('plan','远征计划',left,y+2,span*.5,50,p=='plan')
  H.tab('base','营地建设',cx,y+2,span*.5,50,p=='base')
  if p=='plan' then
   txt(require('game.Atlas')[a.id].name..'   ·   选择难度',79,19,gold)
   for j,d in ipairs(R.levels) do
    local locked=j>R.unlocked(s,a.id)
    B('rank'..j,d.name..(locked and ' · 锁' or ''),left+(j-1)*(span+6)/#R.levels,y+101,(span+6)/#R.levels-6,42,a.wantRank==j)
   end
   local level=R.levels[a.wantRank]
   txt(a.panelNote or (a.wantRank==1 and '完成本图主任务解锁危险难度' or
     a.wantRank==3 and '武器箱升 2 档，完成三事件可深潜' or '随机异变，武器箱升 1 档，主线币 ×1.5'),161,15,ice)
   local relic=T.items[a.id*15]
   txt(T.seen(s,relic) and (relic.name..'  ·  已收藏') or
      (relic.name..' '..s['clue'..a.id]..'/'..R.clueGoal..'  ·  完成事件撤离得线索'),186,14,relic.color)
   local selected=R.contracts[a.wantJob]
   D.text(selected and '当前委托  ·  '..selected.name or '任选一项，撤离时结算',left,y+215,15,gold,'left',true)
   if #a.offers>4 then B('otherJobs','换一批 '..a.jobPage..'/'..math.ceil(#a.offers/4),left+span-105,y+197,105,35) end
   for row=1,math.min(4,#a.offers-(a.jobPage-1)*4) do
    local j=a.offers[(a.jobPage-1)*4+row];local q=R.contracts[j]
    local top=y+237+(row-1)*52;local active=a.wantJob==j
    B('job'..j,'',left,top,span,45,active)
    D.diamond(left+13,top+22,4,active and gold or gray)
    D.text(q.detail,left+24,top+22,min(15,(span-152)/utf8.len(q.detail)),white,'left',true)
    D.text('+'..math.floor(q.pay*level.reward)..' 币  +'..q.metal..' 合金',left+span-11,top+22,14,gold,'right')
   end
   txt('带入选中的武器、护甲和配件，步枪随身备用',461,14,gray)
   pair('closePanel','取消','applyPlan','保存计划')
  else
   txt('信用点 '..H.number(s.coins)..'   ·   合金 '..H.number(s.metal),85,17,gold)
   for j,up in ipairs(R.upgrades) do
    local yy=130+(j-1)*154;local lv=s[up.key];local cost=up.price[lv+1]
    U.rule(left,y+yy-20,span)
    txt(j==1 and ('秘宝背包   '..R.capacity(s)..' 格') or '单件保险舱',yy+4,20,white)
    txt(j==1 and '每级增加 4 格，战备和任务物品不占格' or '背包内选一件投保，阵亡或放弃也保留',yy+35,14,gray)
    local label=cost and ((a.charge==j and '确认支付  ' or '升级  ')..cost..' 币  +  '..up.metal..' 合金') or '已建成'
    B(cost and 'expand'..j or nil,label,left,y+yy+59,span,43,cost~=nil)
   end
   txt(a.panelNote or '在仓库战备中还能重铸武器词条',446,15,ice)
   B('plan','返回计划',left,y+h-63,span,45,true)
  end
 elseif p=='trade' then
  local q=a.deal;local id=q.o.offers[a.tradePick];local fee=q.fee
  txt('流浪商人  ·  以物换物',34,22,gold)
  D.glow(cx,y+135,156,K.color[q.tier],112);Weapon(id,cx,y+133,span*.91,145)
  txt(K.grade[q.tier]..'  ·  '..C.weapons[id][1],227,21,K.color[q.tier])
  for i,v in ipairs(q.o.offers) do
   B('barter'..i,C.weapons[v][1],left+(i-1)*(span+10)/2,y+252,(span-10)/2,44,a.tradePick==i)
  end
  txt('交出两件普通或精良秘宝，保险物品除外',321,15,white)
  for i=1,2 do
   local dx=cx+(i-1.5)*span*.46
   local item=T.items[fee[i]]
   if item then H.icon(item,dx,y+377,72) else D.diamond(dx,y+377,15,0x354759,196,gray) end
   D.text(item and item.name or '缺少物品',dx,y+427,15,item and item.color or gray)
  end
  txt('同枪保留最高品质，撤离后入库',458,14,gray)
  pair('closePanel','离开',#fee==2 and 'exchange' or nil,'确认交换')
 elseif p=='traits' then
  local id=a.kitPick;local main,spare,tier=masks(a)
  txt(K.grade[tier]..'   ·   '..C.weapons[id][1],32,21,K.color[tier])
  D.glow(cx,y+100,97,K.color[tier],77);Weapon(id,cx,y+97,span*.78,104)
  for j,mask in ipairs({main,spare}) do
   local oy=169+(j-1)*122
   U.rule(left,y+oy-13,span);txt(j==1 and '当前词条' or '备用词条',oy+5,16,j==1 and gold or ice)
   local row=0
   for n,f in ipairs(I.list) do
    if mask&(1<<(n-1))~=0 then row=row+1;txt(f[1]..'   ·   '..f[2],oy+10+row*23,15,white) end
   end
   if row==0 then txt(tier==1 and '优良及以上品质可获得词条' or '搜同款武器，或在仓库重铸',oy+51,14,gray) end
  end
  if a.screen=='stash' and tier>=2 then
   B('roll',(a.confirmRoll and '确认覆盖备用组' or '重铸备用组')..'   '..I.price(s,id)..' 币 + 2 合金',left,y+404,span,40)
   txt(a.panelNote or ('余额 '..H.number(s.coins)..' 币   ·   '..H.number(s.metal)..' 合金'),466,14,gray)
  else txt(a.panelNote or '同枪保留最高品质，当前组生效',450,15,gray) end
  pair('closePanel','返回',spare>0 and 'swapTraits' or nil,'切换词条')
 else
  local swap=p=='swap';local q=swap and g.pending[1];local item=swap and q.item or T.items[a.pick]
  txt(swap and '背包已满' or '管理秘宝',32,22,gold)
  D.glow(cx,y+121,98,item.color,105);H.icon(item,cx,y+121,142)
  txt(item.name..' × '..(swap and q.n or 1)..'    ·    '..item.price*(swap and q.n or 1)..' 信用点',220,18,item.color)
  txt('占用 '..item.slots*(swap and q.n or 1)..' 格    ·    背包 '..g.used..' / '..g.capacity,249,15,gray)
  if swap then
   if q.swap then
    txt('腾出空间将丢弃以下物品',285,16,white)
    local list=names(q.swap.items)
    for i=1,#list,2 do txt(list[i]..(list[i+1] and '   '..list[i+1] or ''),303+math.ceil(i/2)*22,14,gray) end
    local delta=item.price*q.n-q.swap.cost
    txt('更换后总值 '..(delta>=0 and '+' or '')..delta..' 信用点',452,16,delta>=0 and gold or 0xff8666)
   else txt('空间不足，已投保的秘宝不会丢弃',360,15,white) end
   pair('pass','放弃新物品',q.swap and 'accept' or nil,'确认替换')
  else
   txt(a.panelNote or '丢弃后无法找回',277,14,gray)
   B(s.locker==1 and 'secure' or nil,s.locker==0 and '到远征计划建造保险舱' or g.secured==item.id and '解除保险' or '投保一件，替换原保险',left,y+298,span,42)
   pair('closePanel','取消','discard','丢弃一件')
  end
 end
end
return P
