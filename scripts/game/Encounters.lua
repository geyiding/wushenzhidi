-- Pack compositions are authored per landing site. The first room in the
-- campaign teaches pursuit and ranged fire before mixing other roles.
local P={}
-- A star is a whole brood. Other letters represent individual actors.
local codes={d='drone',g='gunner',r='ram',s='sniper',m='mortar',h='medic',
 a='shell',b='brute',x='volatile',p='splitter',w='ward'}
local patrols={
 {'gdd','*','ag','rdd','b','xdg','ggd','*x','rgh','ap'}, -- ruins
 {'gds','*g','sdg','adx','bgg','drg','wgs','*x'}, -- rail
 {'sdd','agh','*','bsd','sgd','rhd','aw','*p'}, -- ice
 {'grd','*','sdg','ard','hddg','bsh','wgd','*x'}, -- escort
 {'hdd','*','pmd','ghd','*x','pdh','bh','wmd'}, -- grove
 {'*','dmd','px','*h','hrd','bpd','*x','wgm'}, -- hive
 {'mrg','*x','ag','bx','mhdg','wa','*','mxg'}, -- furnace
 {'mdd','*','ard','gmx','bmg','*x','ap','wgd'}, -- shaft
 {'shr','*wg','mgs','ab','rgh','*','awd','spx'}, -- ring
 {'sgd','*','hsd','mgs','aw','bsh','*p','srhd'} -- uplink
}
local wardens={'rgd','sgd','hsd','rmd','hgr','hdm','rhm','rmg','srh','smh'}
local alternate={'ag','bx','aws','bg','bhd','ap','wmg','ba','wrs','asg'}
function P.assign(g)
 local list=patrols[g.id]
 local rooms,guards=0,0
 for _,pack in ipairs(g.packs) do
  if pack.box then
   guards=guards+1;pack.roles=guards%2==1 and wardens[g.id] or alternate[g.id]
  else
   rooms=rooms+1
   pack.roles=list[(rooms-1)%#list+1]
   if rooms==3 or rooms==10 then pack.courier=true end
  end
 end
end
-- One compact group, distributed in a sunflower pattern. No displacement
-- onto neighbouring islands or beyond the wall where the parent died.
function P.brood(g,origin,amount,spawn)
 local alive=0
 for _,u in ipairs(g.foes) do
  if u.kind=='mite' and u.hp>0 and (u.x-origin.x)^2+(u.z-origin.z)^2<22^2 then alive=alive+1 end
 end
 local count=math.min(amount,math.max(0,26-alive))
 for j=1,count do
  local angle=j*2.4+origin.z
  local radius=.68*math.sqrt(j)
  local x,z=origin.x,origin.z
  for k=1,8 do
   local a=angle+k*.81
   local u,v=x+radius*math.cos(a),z+radius*math.sin(a)
   if g.terrain.depth(u,v)>.54 and g.terrain.clear(origin,{x=u,z=v},.3) then x,z=u,v;break end
  end
  local mite=spawn(g,x,z,'mite')
  mite.guard=origin.guard;mite.cd=.4+.075*(j%6)
 end
 return count
end
function P.size(g) return math.min(18,10+2*g.map.region) end
function P.wake(g,pack,spawn)
 pack.awake=true
 local t=g.terrain
 local function place(kind,angle,radius)
  for k=0,7 do
   local a=angle+k*.67;local x,z=pack.x+math.cos(a)*radius,pack.z+math.sin(a)*radius
   if t.depth(x,z)>1.4 and t.clear(pack,{x=x,z=z},.6) then return spawn(g,x,z,kind) end
  end
  return spawn(g,pack.x,pack.z,kind)
 end
 for i=1,#pack.roles do
  local code=pack.roles:sub(i,i)
  if code=='*' then
   P.brood(g,pack,P.size(g),spawn)
  else
   local kind=codes[code]
   local v=place(kind,i*2.4+pack.z,i==1 and 3 or 4.2)
   if pack.enhance and kind~='volatile' and kind~='ward' then
    require('game.Director').promote(g,v,pack.enhance);pack.enhance=nil
   end
   if pack.box then
    v.guard=pack.box;v.hp=math.ceil(v.hp*1.35);v.max=v.hp
   end
  end
 end
 if pack.courier then place('courier',pack.z,6) end
end
return P
