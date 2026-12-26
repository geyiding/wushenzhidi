local Director=require('game.Director')
local Rules=require('game.RunRules')
local Kit=require('game.FieldKit')
local D=require('ui.Draw')
local F=require('game.Exploration')
local W=require('game.World')
local E=require('game.Expedition')
local R={}
local gold,ice,white,ink,gray,purple=D.gold,D.ice,D.white,D.ink,D.gray,0xf497ff
local cos,sin=math.cos,math.sin
local a=math.rad(W.yaw)
local c,s=cos(a),sin(a)
local function project(dx,dz,k)
 return (dx*c-dz*s)*k,-(dz*c+dx*s)*k
end
local function icon(x,y,color,r)
 D.diamond(x,y,r+1,ink,255,color);D.diamond(x,y,r*.55,color)
end
-- Merge horizontal runs before submitting the map. Keep the radar aligned
-- to the camera and centred on the hunter even at the edge of the world.
local function ground(g,x,y,k,radar)
 local u,v=0,0;local width,height=95,85
 if radar then u=math.floor(g.p.x/2+.5);v=math.floor(g.p.z/2+.5);width=11;height=11 end
 local vg=D.vg
 nvgSave(vg);nvgTranslate(vg,x,y);nvgRotate(vg,-a);nvgShapeAntiAlias(vg,0)
 for layer=radar and 2 or 1,2 do
  nvgBeginPath(vg)
  for j=v-height,v+height do
   local begin
   for i=u-width,u+width+1 do
    local inRange=not radar or (i-u)^2+(j-v)^2<=100
    local show=i<=u+width and inRange and (layer==1 and g.terrain.sample(i,j)>0 or g.seen[g.terrain.index(i,j)])
    if show and not begin then begin=i end
    if begin and not show then
     nvgRect(vg,((begin-u)*2-1)*k,((v-j)*2-1)*k,2*(i-begin)*k+.25,2*k+.25);begin=nil
    end
   end
  end
  nvgFillColor(vg,D.color(layer==1 and 0x233e50 or radar and 0x35626b or 0x357875));nvgFill(vg)
 end
 nvgRestore(vg)
end
function R.radar(g,x,y,r)
 local k=(r-6)/22
 D.hit('survey',x-r,y-r,r*2,r*2)
 D.circle(x,y,r,0x081827,237);ground(g,x,y,k,true)
 D.circle(x,y,r,ice,182,1.5);D.circle(x,y,r-4,gray,95,1)
 local function mark(v,color,t)
  local dx,dz=v.x-g.p.x,v.z-g.p.z
  if dx*dx+dz*dz>21^2 then return end
  local u,w=project(dx,dz,k)
  if t then icon(x+u,y+w,color,t) else D.circle(x+u,y+w,2.7,color) end
 end
 for _,b in ipairs(g.crates) do if b.seen and not b.got then mark(b,Kit.crates[b.kind][2],2.5) end end
 for _,m in ipairs(g.machines) do if m.seen and not m.done then mark(m,0x72ffb3,4.1) end end
 for _,b in ipairs(g.chests) do if b.found and not b.got then mark(b,purple,4) end end
 for _,o in ipairs(g.stations) do mark(o,o.active and ice or gray,3.5) end
 for _,o in ipairs(g.incidents) do if not o.done then mark(o,o.def.color,4.7) end end
 for _,e in ipairs(g.foes) do mark(e,e.elite and e.elite.color or D.red,e.elite and 3 or nil) end
 for i,o in ipairs(g.keys) do if E.visible(g,i) then mark(o,gold,4.6) end end
 local goal=g.pin or E.goal(g);local color=g.pin and purple or g.phase=='evac' and ice or gold
 mark(goal,color,4.8)
 if g.nextTurn then
  local dx,dy=project(g.nextTurn.x-g.p.x,g.nextTurn.z-g.p.z,k)
  local n=math.sqrt(dx*dx+dy*dy)
  if n>5 then for j=6,math.min(n,r-7),5 do D.circle(x+dx*j/n,y+dy*j/n,1.25,color) end end
 end
 D.circle(x,y,4,white);D.circle(x,y,2.8,0x37ffab)
 D.rect(x-29,y+r+2,58,19,ink,180)
 D.text(D.tall and '地图' or 'M  地图',x,y+r+11,13,white,nil,true)
 D.hit('survey',x-r,y+r,2*r,22)
end
function R.draw(app)
 local g,w,h=app.run,D.w,D.h
 local x,y=w*.5,(h+28)*.5;local k=math.min((w-26)/413,(h-263)/389)
 local function point(v)
  local dx,dy=project(v.x,v.z,k);return x+dx,y+dy
 end
 D.rect(0,0,w,h,0x061323,242)
 D.glow(x,y,k*235,0x1f7597,58)
 for i=-8,8 do
  D.line(x+i*k*30,77,x+i*k*30,h-121,0x5daac1,20)
  if math.abs(i*k*30)<(h-203)*.5 then D.line(14,y+i*k*30,w-14,y+i*k*30,0x5daac1,20) end
 end
 D.text(g.map.name,19,28,22,gold,'left',true)
 D.text(g.area..'   ·   密藏 '..g.opened..'/8    '..E.label(g),20,57,14,white,'left')
 D.button('resume','返回',w-94,15,76,42)
 if g.pin then D.button('unpin','取消标记',w-196,10,94,38) end
 local contract=Rules.contracts[g.contract]
 local progress,done=Rules.progress(g)
 local bonus=contract and (contract.name..(done and ' 已达成' or contract.noMed and g.usedMed and ' 已失效' or ' '..progress..'/'..contract.goal)) or '点击事件规划路线'
 D.text(g.difficulty.name..(g.depth>1 and g.depth..' 层' or '')..'  ·  警戒 '..g.heat..'   '..bonus,x,83,14,done and gold or ice)
 local ew=math.min(165,(w-22)/3)
 if Director.deeper(g) then
  D.button('deeper','深潜 '..(g.depth+1)..' 层  ·  强敌与额外合金',x-151,99,302,41,true)
 else
 for i,o in ipairs(g.incidents) do
  local u=x+(i-2)*ew;local c=o.done and gray or o.def.color
  if not o.done then D.hit('routeEvent'..i,u-ew/2+2,99,ew-4,41) end
  D.box(u-ew/2+2,99,ew-4,41,g.pin==o and 0x37536a or ink,c,246,6)
  D.text(i..' '..o.def.name..(o.done and ' 完' or ''),u,119,14,c,nil,true)
 end
 end
 ground(g,x,y,k,false)
 for i,o in ipairs(g.incidents) do
  if not o.done then
   local u,j=point(o);D.circle(u,j,11,ink);D.circle(u,j,10,o.def.color,247,1.7)
   D.text(tostring(i),u,j,14,o.def.color,nil,true);D.hit('routeEvent'..i,u-12,j-12,24,24)
  end
 end
 for _,m in ipairs(g.machines) do
  if m.seen and not m.done then
   local u,j=point(m);D.box(u-7,j-7,14,14,ink,0x72ffb3,245,3);D.diamond(u,j,4,0x72ffb3)
   D.hit('machinepin'..m.order,u-14,j-14,28,28)
  end
 end
 for _,b in ipairs(g.crates) do
  if b.seen and not b.got then local u,j=point(b);D.rect(u-2.7,j-2.7,5.4,5.4,Kit.crates[b.kind][2]) end
 end
 for i,v in ipairs(g.keys) do if E.visible(g,i) then local u,j=point(v);icon(u,j,gold,5.8) end end
 if g.phase=='keys' then
  for _,v in ipairs(g.foes) do
   if v.kind=='relay' or v.kind=='hive' then local u,j=point(v);icon(u,j,gold,5.8) end
  end
 end
 for _,b in ipairs(g.chests) do
  if b.found or b.known then
   local u,j=point(b)
   if b.got then D.circle(u,j,3.7,gray,214,1.3)
   else icon(u,j,b.known and not b.found and 0xb798da or purple,4.6) end
  end
 end
 for _,v in ipairs(g.stations) do if v.active then
  local u,j=point(v);D.circle(u,j,6,ink);D.circle(u,j,5.3,ice,255,1.8)
  local labelY=j+(v.name=='湖心' and 16 or -15)
  D.text(v.name,u,labelY,13,ink,nil,true);D.text(v.name,u,labelY-1,13,ice,nil,true)
 end end
 if g.phase=='evac' or g.phase=='loot' or g.phase=='boss' or g.car or g.mode=='final' or g.mode=='hive' then
  local u,j=point(E.goal(g));D.glow(u,j,24,ice,194);icon(u,j,g.phase=='evac' and ice or gold,7)
 end
 local u,j=point(g.p)
 D.glow(u,j,23,0x72ffc2,182);D.circle(u,j,5.5,ink);D.circle(u,j,4,0x65ffae)
 if g.pin then
  local px,py=point(g.pin);D.circle(px,py,8,purple,238,1.7);D.diamond(px,py,3,purple)
  if g.destination==g.pin and g.path then for n=1,#g.path,4 do
   local tx,ty=point(g.path[n]);D.circle(tx,ty,1.5,purple)
  end end
 end
 local msg=app.flash and app.untilTime>app.time and app.flash or g.timer and '核心过热，无法传送' or g.condition.name and (g.condition.name..'  ·  '..g.condition.detail) or '点击陆地标记路线，点亮石台后可传送'
 D.text(msg,x,h-103,15,app.flash and app.untilTime>app.time and gold or gray)
 local span=math.min(108,(w-18)/5)
 for i,v in ipairs(g.stations) do
  local left=x+(i-3.5)*span+3
  if v.active then D.button('warp'..i,v.name,left,h-79,span-6,43)
  else D.box(left,h-79,span-6,43,0x112335,0x274557);D.text(v.name,left+(span-6)/2,h-58,15,0x718796) end
 end
 for i,label in ipairs({'自己','目标','密藏','战备','机台','已探索'}) do
  local left=x+(i-3.5)*math.min(105,(w-10)/6)-21
  D.diamond(left,h-18,4,({0x65ffae,gold,purple,0xffa749,0x72ffb3,0x45a39e})[i])
  D.text(label,left+10,h-18,13,gray,'left')
 end
 app.chart={x=x,y=y,k=k}
end
function R.mark(app,x,y)
 local q=app.chart
 if not q or y<142 or y>D.h-119 then return end
 local g=app.run
 local u,v=(x-q.x)/q.k,(y-q.y)/q.k
 local px,pz=u*c-v*s,-v*c-u*s
 local best,d=nil,70
 for i=math.floor(px/2)-4,math.floor(px/2)+4 do for j=math.floor(pz/2)-4,math.floor(pz/2)+4 do
  local dist=(i*2-px)^2+(j*2-pz)^2
  if math.abs(i)<=95 and math.abs(j)<=85 and dist<d and g.terrain.sample(i,j)>1.15 then best={x=i*2,z=j*2};d=dist end
 end end
 if not best then app.flash='请选择可通行的陆地';app.untilTime=app.time+1.5;return end
 g.pin=best;g.path=nil;F.guide(g,best)
 app.flash='已标记路线，再次点选可更改';app.untilTime=app.time+1.3
end
return R
