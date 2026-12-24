-- 无神之地：空项目入口
-- 这里保留最小可运行入口，后续玩法从此文件扩展。

local PROJECT_NAME = "无神之地"

function Start()
    graphics.windowTitle = PROJECT_NAME
    print("=== " .. PROJECT_NAME .. " project started ===")
end

function Stop()
    print("=== " .. PROJECT_NAME .. " project stopped ===")
end
