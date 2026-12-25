local S={}
function S.open()
 S.node=Node();S.sources={};S.sounds={};S.index=1
 for i=1,10 do local src=S.node:CreateChild('Fx'):CreateComponent('SoundSource');src:SetSoundType(SOUND_EFFECT);S.sources[i]=src end
 for _,k in ipairs({'beam_lance','rifle_pulse','dash','shockwave','objective','crate_open','ui_click','pickup','hurt'}) do
  S.sounds[k]=cache:GetResource('Sound','audio/'..k..'.mp3')
 end
end
function S.play(k)
 local snd=S.sounds[k];if not snd or not S.enabled then return end
 local src=S.sources[S.index];S.index=S.index%#S.sources+1
 src:Play(snd,0,k=='rifle_pulse' and .32 or .7)
end
function S.stop() for _,s in ipairs(S.sources) do s:Stop() end end
return S
