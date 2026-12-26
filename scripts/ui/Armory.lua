-- Original sprites have different diagonals. Fit the rotated opaque bounds,
-- not the transparent corners of the source tile. Each pivot is in source pixels.
local D=require('ui.Draw')
local art={
 {312,291,.48,373,185,4,12},
 {267,277,.46,339,169,-3,-2},
 {310,305,.50,379,163,1,3},
 {307,288,.46,362,180,1,5},
 {324,290,.36,361,244,3,39},
 {308,280,.46,358,191,-3,8},
 {282,285,.46,327,190,2,5},
 {314,315,.51,413,131,-2,0},
 {302,314,.51,368,186,-18,-20}
}
return function(i,x,y,width,height)
 local w,h,angle,bw,bh,dx,dy=table.unpack(art[i])
 local k=math.min(width/bw,height/bh)
 local vg=D.vg
 nvgSave(vg)
 nvgTranslate(vg,x-dx*k,y-dy*k)
 nvgRotate(vg,angle)
 D.img('objects/weapon'..i..'.png',-w*k/2,-h*k/2,w*k,h*k)
 nvgRestore(vg)
end
