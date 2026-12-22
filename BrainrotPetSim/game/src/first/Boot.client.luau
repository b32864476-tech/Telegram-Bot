--!strict
-- The very first picture, shown before the game itself has been downloaded. The big loading screen replaces it.
local Players, First = game:GetService("Players"), game:GetService("ReplicatedFirst")
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "Boot", true, 4, false
local back = Instance.new("Frame")
back.Size, back.BackgroundColor3, back.BorderSizePixel, back.Parent = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0, gui
local g = Instance.new("UIGradient")
g.Rotation, g.Color, g.Parent = 90, ColorSequence.new(Color3.fromRGB(52, 150, 255), Color3.fromRGB(150, 62, 240)), back
local l = Instance.new("TextLabel")
l.Size, l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3, l.Parent = UDim2.fromScale(1, 1), 1, "LOADING...", 44, Color3.new(1, 1, 1), back
l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local s = Instance.new("UIStroke")
s.Thickness, s.Color, s.LineJoinMode, s.Parent = 3, Color3.fromRGB(14, 10, 24), Enum.LineJoinMode.Round, l
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
First:RemoveDefaultLoadingScreen()
