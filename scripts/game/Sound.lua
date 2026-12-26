-- Voice budgets keep automatic weapons and multi-kills out of the warning
-- and discovery channels. Sound variation never draws from loot RNG.
local S={}
local groups={
 {name='weapon',count=4,keys='pulse scatter rail arc frost cannon knife spear axe',gain=.38,gap=.05},
 {name='contact',count=4,keys='hit plate shield burn ice pierce blast casing bite bugdown botdown',gain=.21,gap=.14},
 {name='enemy',count=4,keys='swarm brute rush slam courier split heavy_down explode beam mortar enemyshot ward',gain=.35,gap=.36},
 {name='warning',count=4,keys='fuse lockon warning breakplate breakshield boss bossdown',gain=.56,gap=.18},
 {name='movement',count=2,keys='sand snow grove steel deck',gain=.155,gap=.19},
 {name='player',count=4,keys='dash wave hurt reload pump cell med repair equip charge',gain=.39,gap=.11},
 {name='foley',count=3,keys='search chest unlock pack coins ui signal',gain=.37,gap=.1},
 {name='prize',count=3,keys='loot1 loot2 loot3 loot4 loot5 loot6 extract fail',gain=.56,gap=.12}
}
local gain={ui=.26,pulse=.30,frost=.26,knife=.28,swarm=.30,casing=.14,hit=.14,plate=.23,warning=.42,search=.31,
 chest=.34,loot1=.33,loot2=.37,loot3=.43,loot4=.48,loot5=.53,loot6=.59,enemyshot=.22,shield=.27}
local gap={swarm=2.7,bugdown=.32,botdown=.24,heavy_down=.5,hit=.12,casing=.27,brute=2.5,ward=1.2,warning=.72,ui=.055}
local base='audio/expedition/'
local function source(name,bus)
 local v=S.node:CreateChild(name):CreateComponent('SoundSource')
 v:SetSoundType(bus or SOUND_EFFECT)
 return v
end
function S.open()
 S.node=Node();S.bank={};S.guards={};S.clock=0;S.enabled=true;S.background=false;S.pending={}
 S.score=source('Score',SOUND_MUSIC);S.air=source('Atmosphere')
 S.theme=nil;S.region=nil;S.sounds={};S.duck=0
 for _,pool in ipairs(groups) do
  pool.voices={};pool.index=1
  for i=1,pool.count do pool.voices[i]=source(pool.name) end
  for k in pool.keys:gmatch('%S+') do
   local snd=cache:GetResource('Sound',base..k..'.wav')
   S.sounds[k]=snd;S.bank[k]={pool=pool,last=-10,take=0}
  end
 end
end
function S.play(k,level,guard,rate)
 if not S.enabled or S.background then return false end
 local spec=S.bank[k];local snd=S.sounds[k]
 if not spec or not snd then return false end
 local pool=spec.pool
 if S.clock-spec.last<(gap[k] or pool.gap) then return false end
 spec.last=S.clock
 local voice=pool.voices[pool.index];pool.index=pool.index%pool.count+1
 local pitch=rate or 1
 if pool.name=='weapon' or pool.name=='contact' or pool.name=='movement' then
  spec.take=(spec.take+1)%5;pitch=1+(spec.take-2)*.018
 end
 if pool.name=='prize' then S.duck=k=='loot6' and 2.1 or 1 end
 S.guards[voice]=guard
 voice:Play(snd,snd.frequency*pitch,(gain[k] or pool.gain)*(level or 1))
 return true
end
function S.event(e)
 if not S.enabled or S.background then return end
 if e.delay then
  e.due=S.clock+e.delay;S.pending[#S.pending+1]=e
 else S.play(e.sound,e.level,e.guard) end
end
function S.quiet()
 for _,pool in ipairs(groups) do for _,src in ipairs(pool.voices) do src:Stop() end end
 S.pending={};S.guards={};S.duck=0
 if S.region then S.air:Stop();S.region=nil end
end
function S.stop()
 S.quiet()
 S.score:Stop();S.theme=nil
end
local function loop(source,key,volume)
 local sound=cache:GetResource('Sound',base..key..'.ogg')
 if not sound then return end
 sound:SetLooped(true);source:Play(sound,sound.frequency,volume)
 return sound
end
local function smooth(src,target,dt)
 src.gain=src.gain+(target-src.gain)*math.min(1,dt*6)
end
function S.update(a,dt)
 S.clock=S.clock+dt
 if a.background then return end
 for voice,owner in pairs(S.guards) do
  if not voice.playing then S.guards[voice]=nil
  elseif owner.left and owner.left<=0 or not owner.left and (not owner.warn or owner.hp<=0) then
   voice:Stop();S.guards[voice]=nil
  end
 end
 for i=#S.pending,1,-1 do
  local e=S.pending[i]
  if e.due<=S.clock then S.play(e.sound,e.level);table.remove(S.pending,i) end
 end
 local play=a.screen=='play';local g=a.run
 local region=S.enabled and play and g and g.map.region or nil
 if region~=S.region then
  S.air:Stop();S.region=nil
  if region and loop(S.air,'region'..region,.001) then S.region=region end
 end
 if not a.save.music then
  if S.theme then S.score:Stop();S.theme=nil end
 elseif not S.theme then S.theme=loop(S.score,'theme',.001) end
 local quiet=S.duck>0 or a.screen=='loot'
 local combat=play and g and (g.target or g.hurt>0)
 if S.theme then smooth(S.score,quiet and .048 or combat and .09 or play and .13 or g and .065 or .18,dt) end
 if region then smooth(S.air,quiet and .052 or combat and .085 or .155,dt) end
 S.duck=math.max(0,S.duck-dt)
end
return S
