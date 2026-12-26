local D=require('ui.Draw')
local AI=require('game.EnemyAI')
local H={}
local sin,cos,pi=math.sin,math.cos,math.pi
local red,amber,green=0xff4933,0xffbe49,0x4bffb0
local cyan=0x62eaff
local colors={mite=0xfbad65,shell=0x97c8ff,brute=0xff9466,volatile=0xff725c,splitter=0xc5f865,ward=cyan,
 drone=0x66dffd,gunner=0xff7950,ram=0xff9235,sniper=0xff5791,mortar=0xe99aff,medic=green,courier=amber}
local function disc(point,x,z,r,color,alpha,stroke)
 local shape={}
 for i=1,32 do
  local a=i*pi/16;local u,w=point(x+cos(a)*r,z+sin(a)*r,.085)
  shape[#shape+1]=u;shape[#shape+1]=w
 end
 D.poly(shape,color,alpha,color,stroke or 1.75)
end
local function lane(point,line,width,c,t)
 local dx,dz=line.u-line.x,line.w-line.z
 local f=width/math.max(.01,line.length)
 local ox,oz=-dz*f,dx*f
 local x,y=point(line.x,line.z);local u,w=point(line.u,line.w)
 local a,b=point(line.x+ox,line.z+oz);local e,j=point(line.u+ox,line.w+oz)
 local k,l=point(line.u-ox,line.w-oz);local m,n=point(line.x-ox,line.z-oz)
 D.poly({a,b,e,j,k,l,m,n},c,43+t*54,c,1.6)
 D.line(x,y,x+t*(u-x),y+t*(w-y),0xffe6ae,223,2)
end
local function danger(point,o,r,progress)
 disc(point,o.x,o.z,r,red,48+progress*61,2.4)
 disc(point,o.x,o.z,r*math.max(.01,1-progress),0xffe3a6,28,1.8)
end
function H.floor(g,point)
 for _,o in ipairs(g.bombs) do
  if (g.p.x-o.x)^2+(g.p.z-o.z)^2<22^2 then
   danger(point,o,AI.blastRadius,1-o.left/AI.fuse)
   local x,y=point(o.x,o.z,.38)
   D.glow(x,y,29,red,220);D.diamond(x,y,12,red,246,D.white);D.text('!',x,y,16,D.white,nil,true)
  end
 end
 for _,o in ipairs(g.fields) do
  if (g.p.x-o.x)^2+(g.p.z-o.z)^2<22^2 then
   local c=o.kind=='fire' and 0xff6926 or 0x59dcff
   disc(point,o.x,o.z,o.r,c,75*math.min(1,o.left*2))
   for i=1,13 do
    local a=i*2.4;local r=o.r*i/15
    local x,y=point(o.x+cos(a)*r,o.z+sin(a)*r,.18+.22*sin(a+g.elapsed*5))
    D.glow(x,y,14,c,203);D.diamond(x,y,2.6,0xffefd2,207)
   end
  end
 end
end
function H.draw(g,v,x,y,point)
 local c=colors[v.kind] or red
 local function tag(text,col)
  local n=utf8.len(text)*13+15
  D.box(x-n/2,y-59,n,23,D.ink,col,222,5);D.text(text,x,y-48,13,col,nil,true)
 end
 if AI.shielded(v) then
  local u,w=point(v.protector.x,v.protector.z,1.78)
  D.line(u,w,x,y,cyan,70,6);D.line(u,w,x,y,cyan,212,1.6)
  D.circle(x,y,26,cyan,191,1.7)
 end
 if v.bite then D.glow(x,y,17,red,212) end
 if (v.plating or 0)>0 then D.bar(x-29,y-34,58,6,v.plating/v.fullPlate,cyan) end
 if v.warn then
  local progress=1-v.warn/v.windup
  if v.cast=='slam' or v.cast=='detonate' then
   danger(point,v,v.radius,progress);D.glow(x,y,34,red,135+progress*100)
  elseif v.healing then
   local u,w=point(v.healing.x,v.healing.z,1.1)
   D.line(x,y,u,w,green,102,7);D.line(x,y,u,w,green,235,2)
   local a=x+(u-x)*progress;local b=y+(w-y)*progress
   D.glow(a,b,17,green,190);D.line(a-5,b,a+5,b,D.white,255,2.5);D.line(a,b-5,a,b+5,D.white,255,2.5)
  elseif v.mark then
   D.glow(x,y,29,red,207)
   for _,m in ipairs(v.mark) do
    disc(point,m[1],m[2],v.radius,red,57+progress*44)
    disc(point,m[1],m[2],v.radius*math.max(.01,1-progress),0xffd994,19)
    local u,w=point(m[1],m[2])
    D.line(x,y,u,w,red,113,1)
   end
  elseif v.lines then
   local col=v.cast=='laser' and 0xff376a or 0xff6438
   for _,line in ipairs(v.lines) do lane(point,line,v.width,col,progress) end
   D.glow(x,y,32,col,175+65*progress)
  elseif v.cast=='ring' then
   disc(point,v.x,v.z,2.4*progress,0x8defff,36)
   local count=v.hp<v.max*.5 and 16 or 12
   for j=1,count do
    local a=v.face+j*2*pi/count;local u,w=point(v.x+sin(a)*3,v.z+cos(a)*3)
    D.line(x,y,u,w,0x8defff,189,2)
   end
  else
   local half=v.cast=='fan' and 2 or (v.cast=='volley' or v.cast=='salute') and 1 or 0
   for i=-half,half do
    local a=math.atan(v.aimX,v.aimZ)+i*(half==2 and .28 or v.cast=='salute' and .30 or .107)
    local u,w=point(v.x+sin(a)*11,v.z+cos(a)*11,.87)
    D.line(x,y,u,w,red,150+progress*72,i==0 and 2 or 1)
   end
  end
 end
 if v.elite then
  D.circle(x,y,31,v.elite.color,155,1.8)
  local name=(v.wild or '精英')..' · '..v.elite.name
  if v.cast=='slam' then name=v.wild and '震地 + 环射' or '震地'
  elseif v.cast=='laser' then name='狙击锁定'
  elseif v.cast=='mortar' then name='炮击' end
  tag(name,v.elite.color)
 elseif v.kind=='shell' then tag(v.plating>0 and '重甲' or '已破甲',v.plating>0 and c or amber)
 elseif v.kind=='ward' then tag(v.stun>0 and '已瘫痪' or '护盾塔',v.stun>0 and amber or cyan)
 elseif v.cast=='slam' then tag('震地',amber)
 elseif v.kind=='volatile' then tag(v.warn and '即将引爆' or '熔爆虫',c)
 elseif v.kind=='splitter' then tag('裂殖囊',c)
 elseif v.exposed and v.kind~='drone' then tag('破绽',amber)
 elseif v.kind=='brute' then tag('撼地兽',c)
 elseif v.kind=='courier' then tag(v.escapeAt and string.format('携宝 %.1f',math.max(0,v.escapeAt-g.elapsed)) or '拾荒机',amber)
 elseif v.kind=='medic' and v.healing then tag('修复中',green)
 elseif v.kind=='ram' and AI.armored(v,g.p) then tag('正面装甲',c)
 elseif g.focus==v then tag(AI.roles[v.kind].name,D.gold)
 elseif v.warn and v.kind=='sniper' then tag('狙击锁定',c)
 elseif v.warn and v.kind=='mortar' then tag('炮击',c) end
 if v.block and v.block>0 then D.circle(x,y,26,amber,232,3) end
 if v.rushing then
  local u,w=point(v.x-v.aimX*1.8,v.z-v.aimZ*1.8,.65)
  D.line(x,y,u,w,amber,164,6)
 end
 if g.focus==v then
  local r=v.kind=='titan' and 49 or 30
  for _,d in ipairs({-1,1}) do
   D.poly({x+d*(r-3),y,x+d*(r+7),y-6,x+d*(r+7),y+6},D.gold,245,D.ink,1.3)
  end
 end
end
local help={
 {'drone','猎袭蜂','从侧面扑击，横移躲开再反打'},
 {'gunner','游击枪手','移动三连射，借岩柱隔开弹道'},
 {'ram','破阵犀','绕后或脉冲破甲，撞墙后伤害提高'},
 {'sniper','瞭望者','粉色瞄准线锁定后，横向避开'},
 {'mortar','投弹蛛','红圈收拢前离开落点'},
 {'medic','修复机','绿线正在修复同伴，优先集火'},
 {'courier','拾荒机','九秒内击毁，夺取一件当地宝物'}
}
local more={
 {'mite','裂齿虫','成群包围，聚拢后用重炮或战斧清场'},
 {'shell','铁壳卫','轨道枪、长枪破甲快，脉冲直接碎甲'},
 {'brute','撼地兽','冲出震地红圈，趁破绽追加 45% 伤害'},
 {'volatile','熔爆虫','死后爆炸会伤同伴，脉冲可以拆弹'},
 {'splitter','裂殖囊','死后分裂成小虫，用脉冲收尾可阻止'},
 {'ward','护盾塔','蓝线让同伴减伤六成，集火或脉冲瘫痪'}
}
function H.guide(a)
 local second=a.intelPage==2
 local w,h=D.w,D.h;local x=w/2;local pw=math.min(w-24,525);local left=x-pw/2
 local y=(h-526)/2
 D.rect(0,0,w,h,0x03121f,218);D.box(left,y,pw,526,0x102335,0x70cfe2,248,14)
 D.text(second and '敌情手册   2 / 2' or '敌情手册   1 / 2',x,y+34,23,D.gold,nil,true)
 D.text('点选敌人集火，重复点选取消。Q 切换目标',x,y+69,14,D.white)
 for i,line in ipairs(second and more or help) do
  local top=y+86+(i-1)*52
  D.line(left+17,top,left+pw-17,top,0x6699ac,90)
  D.diamond(left+22,top+26,4,colors[line[1]])
  D.text(line[2],left+35,top+26,15,colors[line[1]],'left',true)
  D.text(line[3],left+104,top+26,math.min(15,(pw-120)/utf8.len(line[3])),D.white,'left')
 end
 if second then D.text('虫群怕范围攻击，重甲怕穿透，巨兽怕持续火力',x,y+424,14,D.gold) end
 D.button('pause','返回暂停',left+22,y+461,pw/2-28,46)
 D.button('intelPage',second and '上一页' or '更多敌人',x+6,y+461,pw/2-28,46,true)
end
return H
