--!strict
-- Liga as telas ao que o servidor manda.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Rules"))
local Hud = require(script.Hud)
local Panels = require(script.Panels)
local Pose = require(script.Pose)
local PullScreen = require(script.PullScreen)
local Ui = require(script.Ui)
local World = require(script.World)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	return remotes:WaitForChild(name) :: RemoteEvent
end

local gui = Instance.new("ScreenGui")
gui.Name = "Jogo"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.Parent = player:WaitForChild("PlayerGui")

Hud.build(gui, Panels.open)
PullScreen.build(gui, remotes)
Panels.build(gui, remotes)
Panels.onError = function(key)
	Hud.toast(key, {})
end
PullScreen.onTap = function()
	World.shake(0.12)
	Pose.heave(player, 0.7)
end

PullScreen.onHit = function(kind)
	World.shake(if kind == "perfect" then 0.5 else 0.25)
	if kind == "perfect" then
		Pose.heave(player, 1.6)
	end
end

local state: any = nil

-- Lê o atributo direto: a tela de puxar pode receber o mesmo aviso só depois daqui.
local function isPulling(): boolean
	return player:GetAttribute("Corda") ~= nil
end

local function refreshHint()
	if not state then
		return
	end
	local hint = ""
	if not isPulling() then
		local price = Rules.strengthCost(state.strength)
		if next(state.album) == nil then
			hint = Ui.text("hint.go")
		elseif state.goldenPulls > 0 then
			hint = Ui.text("hint.golden")
		elseif Hud.hasGift(state) then
			hint = Ui.text("hint.gift")
		elseif state.strength < 5 and price and state.coins >= price then
			hint = Ui.text("hint.upgrade")
		elseif state.pet == "" and #state.monsters > 0 then
			hint = Ui.text("hint.pet")
		end
	elseif next(state.album) == nil then
		Hud.toast("hint.tap", {})
	end
	Hud.setHint(hint)
end

remote("State").OnClientEvent:Connect(function(newState)
	local first = state == nil
	state = newState
	Hud.update(newState)
	Panels.update(newState)
	if first or not isPulling() then
		refreshHint()
	end
end)
remote("Notice").OnClientEvent:Connect(function(key, args)
	Hud.toast(key, args)
	if key == "notice.giant" then
		World.shake(1.2)
	end
end)
remote("Reveal").OnClientEvent:Connect(World.reveal)

player:GetAttributeChangedSignal("Corda"):Connect(function()
	if player:GetAttribute("Corda") then
		Panels.close()
	end
	refreshHint()
end)

World.start()
Pose.start()
remote("Action"):FireServer("ready")

task.spawn(function()
	local wasBoosted = false
	while true do
		local left = (tonumber(workspace:GetAttribute("BoostAte")) or 0) - workspace:GetServerTimeNow()
		Hud.setBoost(math.max(0, left))
		if (left > 0) ~= wasBoosted then
			wasBoosted = left > 0
			Panels.refresh()
		end
		task.wait(0.5)
	end
end)
