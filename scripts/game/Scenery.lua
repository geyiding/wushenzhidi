-- Regional meshes use the same metre scale and vertex paint as the hunter.
local S={}
local cos,sin,pi,abs=math.cos,math.sin,math.pi,math.abs
-- bank, shadow, reflection, abyss, highlight, ambient motes
local colors={
 {0xffbc60,0x944127,0xd88442,0xae5936,0xe19857,0xffce66},
 {0xf28d44,0x723833,0xcc6530,0x864233,0xbd6938,0xffb959},
 {0xd9ffff,0x436dad,0x71dafa,0x165489,0x206294,0xdbffff},
 {0x98dffd,0x364987,0x719ffc,0x142652,0x28426f,0xa9cfff},
 {0x54bb98,0x263d51,0x248b94,0x105673,0x135976,0x74ffe2},
 {0xffac36,0x71383f,0xffbb46,0x802946,0xb94c24,0xffbf46},
 {0xb76544,0x423042,0xff912e,0xb22b12,0xee5210,0xff7d26},
 {0xff7223,0x572b38,0xffca3a,0xdf3f0b,0xff7c0b,0xffaf37},
 {0x59ddff,0x223267,0x51aaff,0x0b1237,0x101845,0x9afaff},
 {0xbd99ff,0x3b3669,0xd67fff,0x1e163f,0x221b51,0xf0bcff}
}
S.colors=colors
local function motif(s,m,x,z,r,h,roll)
 local id=m.id
 if m.region==1 then
  local rock,edge=0xbf6640,0xfbb55c
  if id==2 then
   -- Trackside winches with two drums, top vents and a caution stripe.
   s:box(x,h*.27,z,r*1.5,h*.54,r*1.28,0x673735)
   for _,d in ipairs({-1,1}) do
    local u=x+r*.39*d
    s:disc(u,h*.39,z,r*.36,h*.54,0x593938,9)
    for i=0,2 do s:disc(u,h*(.5+.19*i),z,r*.38,.13,edge,9) end
   end
   s:box(x,h*.39,z-r*.645,r*1.38,.25,.08,0xffc254)
   s:box(x,h*.78,z,.13,h*1.64,.13,0x3d2c3d)
   local a=h*1.57
   s:face(Vector3(x,a,z),Vector3(x,a-.93,z),Vector3(x+2.3,a-.67,z+.51),Vector3(x+1.72,a+.08,z+.3),0xe34523)
   s:face(Vector3(x,a-.34,z-.02),Vector3(x,a-.52,z-.02),Vector3(x+2,a-.44,z+.31),nil,0xffce52)
   return
  end
  s:loft(x,-.1,z,4,rock,{{0,r},{.66,r},{.84,r*.8,r*.8,0,0,edge},{1,r*.63},{h*.9,r*.42},{h*.94,r*.49,r*.49,0,0,edge},{h+.9,.035,.035,0,0,0xffca77}},pi/4,true)
  s:box(x,h*.46,z-r*.63,r*.39,h*.56,.12,0x4a3040)
  for j=0,3 do s:box(x,h*(.27+j*.108),z-r*.67,.23+r*.077*(j%2),.1,.17,0x78fff5) end
  for d=-1,1,2 do s:box(x+d*r*.72,.41,z-.11,r*.33,.87,r*1.3,0xe68c46) end
 elseif m.region==2 then
  if id==4 and roll()<.74 then
   s:disc(x,0,z,r*.23,h*.54,0x432f45,6)
   for i=0,2 do
    local y=h*(.15+i*.25);local b=r*(1-i*.21)
    s:loft(x,y,z,8,0x1a465c,{{0,b*.42},{.25,b},{h*.22,b*.61,b*.61,0,0,0x377e8f},{h*.24,b*.72,b*.72,0,0,0xbdeeff},{h*.59,.03,.03,0,0,0xeeffff}},i*.8)
   end
  else
   for i=-1,1 do
    local a=i==0 and h*1.2 or h*(.45+roll()*.36);local b=r*(i==0 and .56 or .36)
    local u=x+i*r*.46;local dx=i*r*.39
    s:loft(u,0,z+.38*i,5,0x223e88,{{0,b},{a*.28,b*1.1,b,dx*.1,0,0x3488c8},{a*.73,b*.62,b*.72,dx*.63,0,0x72e1ff},{a,.01,.01,dx,.2,0xf6ffff}},roll())
   end
  end
 elseif id==6 then
  for i=0,6 do
   local a=i*pi/3;local u=x+(i==0 and 0 or cos(a)*r*.62);local v=z+(i==0 and 0 or sin(a)*r*.62)
   local b=r*.36;local t=i==0 and h or h*(.29+.51*roll())
   s:loft(u,0,v,6,0x622748,{{0,b},{t*.72,b,b,0,0,0x98424b},{t,b,b,0,0,0xd57229},{t+.12,b*.96,b*.96,0,0,0xffba33},{t+.18,b*.69,b*.69,0,0,0x66233a}})
   if i%2==0 then s:disc(u,t+.19,v,b*.56,.11,0xffdf62,6) end
  end
 elseif m.region==4 then
  s:disc(x,0,z,r,.56,0x372838,8)
  local b=r*.67
  s:disc(x,.54,z,b,h-.51,0x4c3a47,10)
  for i=1,3 do s:disc(x,h*(.25*i),z,b*1.06,.18,0xb45634,10) end
  for i=1,8 do
   local a=i*pi/4
   s:box(x+cos(a)*b,h*.52,z+sin(a)*b,.16,h*.37,.16,0xff9f23)
  end
  s:disc(x,h,z,b*1.19,.32,0x956658,10);s:disc(x,h+.34,z,b,.03,0x241b31,10)
  s:disc(x,h+.38,z,b*.79,.04,0xff6614,10);s:disc(x,h+.44,z,b*.61,.04,0xffd04a,10)
  if id==8 then
   for i=1,3 do
    local u=x+(i-2)*r*.34
    s:disc(u,h+.43,z,.21,.4+i*.56,0x362a36,7)
    s:disc(u,h+.85+i*.56,z,.24,.16,0xff9833,7)
   end
  end
 else
  local beam=id==9 and 0x51eeff or 0xe493ff
  s:loft(x,0,z,6,0x22274b,{{0,r},{.58,r},{.7,r*.72,r*.72,0,0,beam},{h*.61,r*.52,r*.52,0,0,0x506399},{h*.65,r*.53,r*.53,0,0,beam}})
  if id==10 then
   for d=-1,1,2 do
    s:box(x+d*r*.88,h*.54,z,r*.86,.18,.22,0xcddfff)
    local u=x+d*r*1.13
    s:box(u,h*.57,z,r*.66,.14,r*1.56,0x6875c7)
    for row=-2,2 do s:box(u,h*.57+.108,z+row*r*.3,r*.59,.09,r*.26,0x253675) end
   end
   s:disc(x,h*.64,z,.25,h*.26,0xdedff7,8)
   s:loft(x,h*.9,z,12,0xb4c5ee,{{0,.36},{.53,r},{.64,r*.97,r*.97,0,0,0x3d4a84},{.68,r*.8,r*.8,0,0,0x6b6fb9}})
   s:disc(x,h*.9+.7,z,.09,.82,0xb6d1f2,6);s:disc(x,h*.9+1.53,z,.18,.21,beam,7)
  else
   for d=-1,1,2 do s:box(x+d*r*.41,h*.85,z,.32,h*.67,.56,0xb6cdf7) end
   s:loft(x,h*.73,z,5,beam,{{0,.02},{h*.24,r*.32},{h*.47,.02}},.35)
  end
 end
end
function S.cover(s,m,x,z,r,roll)
 local h=2.28+r*.71
 motif(s,m,x,z,r,h,roll)
end
function S.scatter(s,m,x,z,d,roll)
 local c=colors[m.id]
 if d < -2 then
  if m.region==5 then
   for i=1,3 do
    local u,v=x+roll(),z+roll();local r=.02+roll()^4*.12
    s:face(Vector3(u-r,-1.56,v),Vector3(u,-1.56,v+r),Vector3(u+r,-1.56,v),Vector3(u,-1.56,v-r),i==1 and 0xffffff or c[1])
   end
   if roll()<.045 then s:loft(x,-1.6,z,5,0x393962,{{0,.94},{.74,1.45},{1.6,.54,.66,.51,0,0x666593}},roll()) end
  elseif roll()<.42 and d> -8 then
   local h=1+roll()*3.8;local r=.8+roll()*1.65
   s:loft(x,-1.65,z,6,c[2],{{0,r},{h*.64,r*.89},{h,r*.64,r*.7,.31,0,c[1]}},roll())
  elseif m.region==4 or m.id==6 then
   s:disc(x,-1.58,z,.24+roll()*.5,.058,0xffb632,6)
  end
 elseif d>.05 and not (m.id==2 and abs(z)<2.2) then
  if m.region>=4 then
   if d<2 then
    s:box(x,.09,z,.5,.18,.52,c[2]);s:box(x,.19,z,.4,.05,.12,c[1])
   elseif roll()<.26 then
    for j=-1,1 do s:box(x+j*.23,.024,z,.14,.045,.83,c[2]) end
   end
  elseif d<1.75 and roll()<.49 then
   for j=-1,1 do
    local h=.3+roll()*.86
    s:loft(x+j*.19,-.04,z,5,c[2],{{0,.16},{h*.64,.135,.14,j*.12,0,c[1]},{h,.02,.02,j*.23,0,c[6]}},roll())
   end
  elseif roll()<.68 then
   local r=.09+roll()*.34
   s:loft(x,-.03,z,5,c[2],{{0,r,r*.83},{r*.57,r*.74,r*.54,0,0,c[1]}},roll())
  end
 end
end
function S.track(s,m,x0,z0)
 if m.id~=2 or z0~=0 then return end
 local u,v=math.max(x0,-135),math.min(141,x0+20)
 if u>=v then return end
 for x=u,v-1 do s:box(x+.5,.038,0,.31,.07,3.57,0x653839) end
 for _,z in ipairs({-1.17,1.17}) do
  s:box((u+v)*.5,.109,z,v-u,.115,.22,0x33434a)
  s:box((u+v)*.5,.17,z,v-u,.04,.12,0xf6dc83)
 end
end
function S.fixtures(s,g)
 local m=g.map
 -- Station approaches: inlaid rays, alternating deck lights or brass markers.
 for _,o in ipairs(g.stations) do
  for i=0,11 do
   local a=i*pi/6
   for j=1,3 do
    local u,v=o.x+(j*.68+2.35)*cos(a),o.z+(j*.68+2.35)*sin(a)
    if g.terrain.depth(u,v)>.8 and not (m.id==2 and abs(v)<2) then
     local c=colors[m.id]
     s:disc(u,.01,v,j==2 and .185 or .115,.06,j==2 and c[1] or c[2],m.id==6 and 6 or 4)
    end
   end
  end
 end
 if m.id==1 then
  for _,o in ipairs(g.keys) do
   for j=1,3 do s:disc(o.x,(j-1)*.13,o.z,2.4-j*.47,.14,j==2 and 0xefaa54 or 0x945638,6) end
   for n=1,12 do
    local a=n*pi/6
    s:disc(o.x+2*cos(a),.02,o.z+2*sin(a),.16,.13,0xffdc67,5)
   end
  end
 end
 for i,k in ipairs(g.keys) do
  if g.mode=='cold' or g.mode=='link' or g.mode=='vent' then
   local col=g.mode=='link' and 0x79faff or 0xffbb43
   for j=1,12 do local a=j*pi/6;s:disc(k.x+2.83*cos(a),.01,k.z+2.83*sin(a),.16,.16,col,6) end
   s:disc(k.x,0,k.z,1.55,.15,0x27354b,10);s:disc(k.x,.16,k.z,1.34,.08,col,10)
   s:disc(k.x,.25,k.z,1.09,.08,0x5b6273,10)
   if g.mode=='vent' then
    for j=1,8 do local a=j*pi/4;s:disc(k.x+.72*cos(a),.33,k.z+.72*sin(a),.13,.33,0xdf5d22,7) end
   elseif g.mode=='link' then
    s:loft(k.x,.33,k.z,10,0xcfdfff,{{0,.22},{.47,.26},{.9,1.1},{.95,.92,.92,0,0,0x53628e}})
   end
  end
 end
 if g.mode=='escort' then
  for i=2,#g.keys do
   local a,b=g.keys[i-1],g.keys[i];local n=math.ceil(math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)/3)
   for j=1,n do
    local k=j/n
    s:disc(a.x*(1-k)+b.x*k,.01,a.z*(1-k)+b.z*k,.19,.05,0xffca78,6)
   end
  end
 end
 if m.center then
  for n=1,24 do
   local a=n*pi/12;local u,v=m.center[1]+7*cos(a),m.center[2]+7*sin(a)
   s:disc(u,.02,v,.32,.08,colors[g.id][2],6)
   s:disc(u,.11,v,.18,.05,colors[g.id][1],6)
  end
 end
end
return S
