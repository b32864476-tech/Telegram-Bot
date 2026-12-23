--!strict
-- There is no loading screen: only the colours of the sky, until the real sky is there (Tutorial.enter melts them away).
local Players, First = game:GetService("Players"), game:GetService("ReplicatedFirst")
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "Boot", true, 4, false
local back = Instance.new("Frame")
back.Size, back.BackgroundColor3, back.BorderSizePixel, back.Parent = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0, gui
local g = Instance.new("UIGradient")
g.Rotation, g.Color, g.Parent = 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 128, 238)), ColorSequenceKeypoint.new(0.6, Color3.fromRGB(100, 188, 253)), ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 226, 255)) }), back
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
First:RemoveDefaultLoadingScreen()
