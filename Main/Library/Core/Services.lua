-- Core/Services.lua
local cloneref = cloneref or function(o) return o end

local Services = {
    UserInputService = cloneref(game:GetService("UserInputService")),
    TweenService     = cloneref(game:GetService("TweenService")),
    HttpService      = cloneref(game:GetService("HttpService")),
    RunService       = cloneref(game:GetService("RunService")),
    Localization     = cloneref(game:GetService("LocalizationService")),
    Players          = cloneref(game:GetService("Players")),
    CoreGui          = cloneref(game:GetService("CoreGui")),
}

Services.Player = Services.Players.LocalPlayer
Services.Camera = workspace.CurrentCamera

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if workspace.CurrentCamera then
        Services.Camera = workspace.CurrentCamera
    end
end)

return Services
