-- Local playtest only. Isolated prefix, real game controls and progression.
local Game=require('game.Game')
local app
function Start()
 local maps=false
 for _,arg in ipairs(GetArguments()) do if arg=='-route=maps' then maps=true end end
 graphics.windowTitle=maps and '无神之地 · 五星探索试玩' or '无神之地 · 菌光深林试玩'
 app=Game.start(maps and 'ws_demo_qa_maps_trial_' or 'ws_demo_qa_forest_trial_')
 app.save.sun=math.max(1,app.save.sun)
 app.save.void=math.max(1,app.save.void)
 app.screen='map'
 if maps then
  for _,name in ipairs({'seed','forge','star'}) do app.save[name]=math.max(1,app.save[name]) end
  for i=2,#require('game.Career').weapons do app.save['own'..i]=1 end
  app.id=1;app.region=1
 else
  app.id=5;app.region=3
  Game.action(app,'launch')
 end
 SubscribeToEvent('Update','HandleUpdate')
 SubscribeToEvent('InputFocus','HandleFocus')
 SubscribeToEvent(app.vg,'NanoVGRender','DrawGame')
end
function HandleUpdate(_,data) Game.update(app,data['TimeStep']:GetFloat()) end
function HandleFocus(_,data) Game.focus(app,data['Focus']:GetBool()) end
function DrawGame() Game.render(app) end
function Stop() if app then Game.stop(app) end end
