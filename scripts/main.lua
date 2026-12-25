local Game = require("game.Game")
local app

function Start()
    graphics.windowTitle = "无神之地"
    app = Game.start()
    SubscribeToEvent("Update", "HandleUpdate")
    SubscribeToEvent("InputFocus", "HandleFocus")
    SubscribeToEvent(app.vg, "NanoVGRender", "DrawGame")
end

function HandleUpdate(_, data) Game.update(app, data["TimeStep"]:GetFloat()) end
function HandleFocus(_, data) Game.focus(app, data["Focus"]:GetBool()) end
function DrawGame() Game.render(app) end

function Stop()
    if app then Game.stop(app) end
end
