getgenv().NEO_VERSION = "PREMIUM"

-- ============================================================================
-- SHARED DEFINITIONS - declared ONCE here, used by every block below
-- ============================================================================
Players = game:GetService("Players")
LP = Players.LocalPlayer
LocalPlayer = LP
Plrs = Players
RunService = game:GetService("RunService")
ReplicatedStorage = game:GetService("ReplicatedStorage")
RS = ReplicatedStorage
rs = ReplicatedStorage
UserInputService = game:GetService("UserInputService")
UIS = UserInputService
TweenService = game:GetService("TweenService")
HttpService = game:GetService("HttpService")
Lighting = game:GetService("Lighting")
Workspace = game:GetService("Workspace")
CoreGui = select(2, pcall(game.GetService, game, "CoreGui"))
cg = CoreGui
Stats = select(2, pcall(game.GetService, game, "Stats"))
CS = game:GetService("CollectionService")
