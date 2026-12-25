-- Alternating slots. A torn write leaves the last verified save intact.
local P={}
local function read(name)
 if not fileSystem:FileExists(name) then return nil end
 local file=File(name,FILE_READ);if not file:IsOpen() then return nil end
 local raw=file:ReadString();file:Close();local t=cjson.decode(raw)
 if type(t)~='table' or t.version~=1 then return nil end
 for _,k in ipairs({'serial','sun','void','kills'}) do
  if type(t[k])~='number' or t[k]<0 or t[k]%1~=0 or t[k]>1e12 then return nil end
 end
 return t
end
function P.load(prefix)
 P.prefix=prefix or 'wushen_v1_'
 local best={version=1,serial=0,sun=0,void=0,kills=0,sound=true}
 for i=0,1 do
  local ok,data=pcall(read,P.prefix..i..'.json');if ok and data and data.serial>best.serial then best=data end
 end
 return best
end
function P.write(profile)
 local ok,success=pcall(function()
  local t={};for k,v in pairs(profile) do t[k]=v end;t.serial=t.serial+1
  local path=P.prefix..(t.serial%2)..'.json';local file=File(path,FILE_WRITE)
  if not file:IsOpen() then return false end
  file:WriteString(cjson.encode(t));file:Close();local saved=read(path)
  if saved and saved.serial==t.serial and saved.sun==t.sun and saved.void==t.void then profile.serial=t.serial;return true end
  return false
 end)
 return ok and success==true
end
return P
