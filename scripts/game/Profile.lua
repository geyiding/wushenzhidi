-- Keep the previous verified slot when a write or JSON decode fails.
local C=require('game.Career')
local P={}
local function read(name)
 if not fileSystem:FileExists(name) then return end
 local file=File(name,FILE_READ);if not file:IsOpen() then return end
 local raw=file:ReadString();file:Close();return C.validate(cjson.decode(raw))
end
function P.load(prefix)
 P.prefix=prefix or 'wushen_v1_';local best=C.fresh()
 for i=0,1 do
  local ok,data=pcall(read,P.prefix..i..'.json');if ok and data and data.serial>best.serial then best=data end
 end
 return best
end
function P.write(profile)
 local ok,success=pcall(function()
  local t={};for k,v in pairs(profile) do t[k]=v end;t.serial=t.serial+1
  if not C.validate(t) then return false end
  local path=P.prefix..(t.serial%2)..'.json';local file=File(path,FILE_WRITE)
  if not file:IsOpen() then return false end
  file:WriteString(cjson.encode(t));file:Close();local saved=read(path)
  if not saved then return false end
  for k,v in pairs(t) do if saved[k]~=v then return false end end
  profile.serial=t.serial;return true
 end)
 return ok and success==true
end
return P
