local D={images={},buttons={}}
local vg
D.gold=0xffcf70;D.ice=0x70eeff;D.white=0xf1f5ed;D.gray=0xb0ccdc;D.ink=0x0c1929;D.red=0xff6046
local function color(c,a) return nvgRGBA((c>>16)&255,(c>>8)&255,c&255,math.floor(math.min(255,math.max(0,a or 255)))) end
D.color=color
function D.init(ctx)
 vg=ctx;D.vg=ctx;D.images={};nvgCreateFont(vg,'sans','Fonts/MiSans-Regular.ttf')
end
function D.size()
 local w,h=math.max(1,graphics:GetWidth()),math.max(1,graphics:GetHeight())
 D.tall=w/h<1.24;D.scale=D.tall and math.min(w/390,h/630) or math.min(w/940,h/600)
 D.w,D.h=w/D.scale,h/D.scale
end
function D.start()
 D.size();D.buttons={};nvgBeginFrame(vg,graphics:GetWidth(),graphics:GetHeight(),1);nvgScale(vg,D.scale,D.scale);nvgFontFace(vg,'sans')
end
function D.finish() nvgEndFrame(vg) end
function D.hit(key,x,y,w,h) D.buttons[#D.buttons+1]={key=key,x=x,y=y,w=w,h=h} end
function D.pick(x,y)
 for i=#D.buttons,1,-1 do local b=D.buttons[i];if x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h then return b.key end end
end
local function fill(c,a) nvgFillColor(vg,color(c,a));nvgFill(vg) end
local function stroke(c,a,t) nvgStrokeColor(vg,color(c,a));nvgStrokeWidth(vg,t or 1);nvgStroke(vg) end
function D.rect(x,y,w,h,c,a) nvgBeginPath(vg);nvgRect(vg,x,y,w,h);fill(c,a) end
function D.line(x,y,u,v,c,a,t) nvgBeginPath(vg);nvgMoveTo(vg,x,y);nvgLineTo(vg,u,v);stroke(c,a,t) end
function D.poly(p,c,a,edge,thick)
 nvgBeginPath(vg);nvgMoveTo(vg,p[1],p[2]);for i=3,#p,2 do nvgLineTo(vg,p[i],p[i+1]) end;nvgClosePath(vg)
 if c then fill(c,a) end;if edge then stroke(edge,255,thick) end
end
function D.diamond(x,y,r,c,a,edge) D.poly({x-r,y,x,y-r,x+r,y,x,y+r},c,a,edge,1.4) end
function D.circle(x,y,r,c,a,t,ry)
 nvgBeginPath(vg);nvgEllipse(vg,x,y,r,ry or r);if t then stroke(c,a,t) else fill(c,a) end
end
function D.glow(x,y,r,c,a)
 nvgBeginPath(vg);nvgCircle(vg,x,y,r);nvgFillPaint(vg,nvgRadialGradient(vg,x,y,0,r,color(c,a),color(c,0)));nvgFill(vg)
end
function D.fade(x,y,w,h,c,a,b,down)
 nvgBeginPath(vg);nvgRect(vg,x,y,w,h);nvgFillPaint(vg,nvgLinearGradient(vg,x,y,x+(down and 0 or w),y+(down and h or 0),color(c,a),color(c,b)));nvgFill(vg)
end
function D.img(file,x,y,w,h,alpha,fit)
 local im=D.images[file];if not im then
  local id=nvgCreateImage(vg,'art/'..file,0);if not id or id<=0 then return end
  local iw,ih=nvgImageSize(vg,id);im={id,iw,ih};D.images[file]=im
 end
 if fit then local k=math.min(w/im[2],h/im[3]);x=x+(w-im[2]*k)*.5;y=y+(h-im[3]*k)*.5;w,h=im[2]*k,im[3]*k end
 nvgBeginPath(vg);nvgRect(vg,x,y,w,h);nvgFillPaint(vg,nvgImagePattern(vg,x,y,w,h,0,im[1],alpha or 1));nvgFill(vg)
end
function D.text(str,x,y,size,c,align,bold,alpha)
 nvgFontFace(vg,'sans');nvgTextAlign(vg,(align=='left' and NVG_ALIGN_LEFT or align=='right' and NVG_ALIGN_RIGHT or NVG_ALIGN_CENTER)+NVG_ALIGN_MIDDLE)
 nvgFontSize(vg,size);nvgFillColor(vg,color(c or D.white,alpha));nvgText(vg,x,y,str);if bold then nvgText(vg,x+.48,y,str) end
end
function D.box(x,y,w,h,c,edge,a,r)
 r=math.min(r or 9,h*.38,w*.37)
 D.poly({x+r,y,x+w-r,y,x+w,y+r,x+w,y+h-r,x+w-r,y+h,x+r,y+h,x,y+h-r,x,y+r},c or D.ink,a or 228,edge or 0x62879b,1.25)
end
function D.button(id,label,x,y,w,h,primary)
 D.hit(id,x,y,w,h);local hot=D.pick(input.mousePosition.x/D.scale,input.mousePosition.y/D.scale)==id
 local bright=primary or hot
 D.box(x,y,w,h,bright and (hot and 0xffe193 or 0xf7bb52) or 0x142b3c,bright and 0xffefb5 or 0x759aaf,250)
 D.line(x+10,y+3,x+w-10,y+3,bright and 0xfff4ca or D.ice,bright and 194 or 58,1.5)
 if primary and w>178 then
  for j=0,1 do local u=x+w-30+j*6;D.line(u,y+h*.37,u+5,y+h*.5,0x75401d,230,2);D.line(u+5,y+h*.5,u,y+h*.63,0x75401d,230,2) end
 end
 D.text(label,x+w/2,y+h*.49,math.min(20,h*.412),bright and 0x412819 or D.white,nil,true)
end
function D.bar(x,y,w,h,k,c)
 D.rect(x,y,w,h,0x030d15,223);local r=math.max(0,math.min(1,k))*(w-4);D.rect(x+2,y+2,r,h-4,c);D.rect(x+2,y+2,r,1,0xffffff,138)
end
return D
