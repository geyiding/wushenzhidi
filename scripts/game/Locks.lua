-- A plate fires only on entry. Leaving a chamber never spends a key or
-- destroys the chest. All state belongs to this particular expedition.
local L={}
---@type integer[]
local initial={2,3,6}
---@type table[]
local orders={{2,1,3},{1,3,2},{3,2,1},{3,1,2},{2,3,1}}
local flip={3,7,6}
local function near(p,v,r) return (p.x-v.x)^2+(p.z-v.z)^2<r*r end
function L.init(b,id)
 local k=b.kind
 if k~='order' and k~='lights' and k~='relay' then return end
 local q={step=0,plates={},lit=k=='lights' and initial[1+id%3] or 0,moves=0,
  order=k=='relay' and {1,2,3} or orders[1+(id-1)%#orders]}
 for i=1,3 do
  local a=math.pi*(.5+(i-2)*2/3)
  q.plates[i]={x=b.x+5.25*math.cos(a),z=b.z+5.25*math.sin(a)}
 end
 b.lock=q
end
function L.lit(q,i) return q.lit&(1<<(i-1))~=0 end
local function nextFlip(mask)
 for i,v in ipairs(flip) do if mask~v==7 then return i end end
 for i,v in ipairs(flip) do for _,u in ipairs(flip) do if mask~v~u==7 then return i end end end
 return 1
end
function L.prompt(b,t)
 local q=b.lock
 if q.retry and t<q.retry then return b.kind=='relay' and '接力超时，从 1 重新开始' or '顺序不对，离开踏板再试' end
 if b.kind=='lights' then
  if q.moves>=4 then return '点亮全部灯，试踩 '..nextFlip(q.lit)..' 号' end
  return '踩板切换本灯和邻灯，点亮全部'
 elseif b.kind=='relay' then
  return q.untilTime and string.format('接力  %.1f 秒   去踩 %d 号',math.max(0,q.untilTime-t),q.step+1) or '6 秒内依次踩亮 1、2、3'
 end
 return '按顺序踩踏  '..table.concat(q.order,' → ')..'    '..q.step..'/3'
end
function L.step(g,b,notice,sound,emit)
 local q,t=b.lock,g.elapsed
 if q.untilTime and t>=q.untilTime then q.step=0;q.lit=0;q.untilTime=nil;q.retry=t+1.3 end
 if not near(g.p,b,14) then q.contact=nil;return end
 g.puzzle=b
 local hit
 for i,v in ipairs(q.plates) do if near(g.p,v,1.52) then hit=i;break end end
 if hit and not q.contact then
  q.retry=nil
  if b.kind=='lights' then
   q.lit=q.lit~flip[hit];q.moves=q.moves+1
  elseif hit==q.order[q.step+1] then
   q.step=q.step+1;q.lit=q.lit|(1<<(hit-1))
   if b.kind=='relay' and q.step==1 then q.untilTime=t+6 end
  else
   q.lit=0;q.step=0;q.untilTime=nil;q.retry=t+1.15
  end
  local v=q.plates[hit];emit(g,'ring',v.x,v.z,.38,{size=2})
  sound(g,q.retry and 'ui_click' or 'pickup')
  if q.lit==7 then
   q.solved=true;g.puzzle=nil
   sound(g,'objective');emit(g,'ring',b.x,b.z,.65,{size=6})
   notice(g,'封锁已解除，靠近取宝');return
  end
 end
 q.contact=hit;g.prompt=L.prompt(b,t)
end
return L
