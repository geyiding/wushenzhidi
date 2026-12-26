-- Local playtest only. Isolated prefix, real game controls and progression.
local Game=require('game.Game')
local app
function Start()
 graphics.windowTitle='无神之地 · 菌光深林试玩'
 app=Game.start('ws_demo_qa_forest_trial_')
 app.save.sun=math.max(1,app.save.sun)
 app.save.void=math.max(1,app.save.void)
 app.id=5;app.region=3;app.screen='map'
 Game.action(app,'launch')
 SubscribeToEvent('Update','HandleUpdate')
 SubscribeToEvent('InputFocus','HandleFocus')
 SubscribeToEvent(app.vg,'NanoVGRender','DrawGame')
end
function HandleUpdate(_,data) Game.update(app,data['TimeStep']:GetFloat()) end
function HandleFocus(_,data) Game.focus(app,data['Focus']:GetBool()) end
function DrawGame() Game.render(app) end
function Stop() if app then Game.stop(app) end end
