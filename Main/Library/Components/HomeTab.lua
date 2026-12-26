-- Components/HomeTab.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildHomeTab(windowObj, refs)
	local Services = ctx.Services or {}
	local Players = Services.Players or game:GetService("Players")
	local Localization = Services.Localization or game:GetService("LocalizationService")
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = game:GetService("TweenService"):Create(obj, info or TweenInfo.new(0.3), goal)
		if cb then tw.Completed:Once(cb) end
		tw:Play()
		return tw
	end

	local function attach(windowApi, settings)
		local opts = kwargify({
			Icon = 1,
			SupportedExecutors = { "Vega X", "Delta", "Nihon", "Xeno" },
			DiscordInvite = "noinvitelink",
		}, settings)

		local Navigation = refs.Navigation
		local Elements = refs.Elements
		local HomeTabButton = Navigation.Tabs.Home
		local HomeTabPage = Elements.Home
		local player = Players.LocalPlayer

		HomeTabButton.Visible = true
		if opts.Icon == 2 and Helpers.GetIcon then
			HomeTabButton.ImageLabel.Image = Helpers.GetIcon("dashboard", "Material", ctx.IsStudio) or HomeTabButton.ImageLabel.Image
		end
		HomeTabPage.Visible = true

		local HomeTab = {}
		function HomeTab:Activate()
			tween(HomeTabButton.ImageLabel, { ImageColor3 = Color3.fromRGB(255, 255, 255) })
			tween(HomeTabButton, { BackgroundTransparency = 0 })
			if HomeTabButton:FindFirstChild("UIStroke") then
				tween(HomeTabButton.UIStroke, { Transparency = 0.41 })
			end

			if Elements:FindFirstChild("UIPageLayout") then
				Elements.UIPageLayout:JumpTo(HomeTabPage)
			end

			task.delay(0.05, function()
				for _, tabBtn in ipairs(Navigation.Tabs:GetChildren()) do
					if tabBtn:IsA("Frame") and tabBtn.Name ~= "InActive Template" and tabBtn ~= HomeTabButton then
						tween(tabBtn.ImageLabel, { ImageColor3 = Color3.fromRGB(221, 221, 221) })
						tween(tabBtn, { BackgroundTransparency = 1 })
						if tabBtn:FindFirstChild("UIStroke") then
							tween(tabBtn.UIStroke, { Transparency = 1 })
						end
					end
				end
			end)

			windowApi.CurrentTab = "Home"
		end

		HomeTab:Activate()
		table.insert(refs.Connections, HomeTabButton.Interact.MouseButton1Click:Connect(function()
			HomeTab:Activate()
		end))

		if player then
			pcall(function()
				HomeTabPage.icon.ImageLabel.Image = Players:GetUserThumbnailAsync(
					player.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size420x420
				)
			end)
			HomeTabPage.player.Text.Text = "Hello, " .. player.DisplayName
			HomeTabPage.player.user.Text = player.Name .. " - " .. tostring(refs.WindowName or "")
		end

		local execName = "Unknown Executor"
		if ctx.IsStudio then
			execName = "Debugging (Studio)"
		elseif type(identifyexecutor) == "function" then
			local ok, name = pcall(identifyexecutor)
			if ok and name then execName = tostring(name) end
		end

		local dash = HomeTabPage.detailsholder.dashboard
		dash.Client.Title.Text = execName
		if ctx.IsStudio then
			dash.Client.Subtitle.Text = "Nutriex Library V3 - Debugging Mode"
		else
			local supported = false
			for _, v in ipairs(opts.SupportedExecutors) do
				if v == execName then
					supported = true
					break
				end
			end
			dash.Client.Subtitle.Text = supported
				and "Your Executor Supports This Script."
				or "Your Executor Isn't Officially Supported By This Script."
		end

		table.insert(refs.Connections, dash.Discord.Interact.MouseButton1Click:Connect(function()
			local invite = tostring(opts.DiscordInvite)
			if type(setclipboard) == "function" then
				pcall(setclipboard, "https://discord.gg/" .. invite)
			end
			if Helpers.Request then
				pcall(Helpers.Request, {
					Url = "http://127.0.0.1:6463/rpc?v=1",
					Method = "POST",
					Headers = {
						["Content-Type"] = "application/json",
						Origin = "https://discord.com",
					},
					Body = game:GetService("HttpService"):JSONEncode({
						cmd = "INVITE_BROWSER",
						nonce = game:GetService("HttpService"):GenerateGUID(false),
						args = { code = invite },
					}),
				})
			end
		end))

		-- Região uma única vez (evita chamadas repetidas)
		task.spawn(function()
			if player and dash.Server:FindFirstChild("Region") then
				local ok, region = pcall(function()
					return Localization:GetCountryRegionForPlayerAsync(player)
				end)
				if ok and region then
					dash.Server.Region.Value.Text = tostring(region)
				end
			end
		end)

		local function formatHMS(seconds)
			local s = math.floor(seconds)
			local h = math.floor(s / 3600)
			local m = math.floor((s % 3600) / 60)
			local sec = s % 60
			return string.format("%02i:%02i:%02i", h, m, sec)
		end

		local function refreshFriends()
			if not player or not dash:FindFirstChild("Friends") then return end
			local ok, total, online, inGame = pcall(function()
				local pages = Players:GetFriendsAsync(player.UserId)
				local totalCount = 0
				local inGameCount = 0
				while true do
					for _, entry in ipairs(pages:GetCurrentPage()) do
						totalCount += 1
						if entry.Username and Players:FindFirstChild(entry.Username) then
							inGameCount += 1
						end
					end
					if pages.IsFinished then break end
					pages:AdvanceToNextPageAsync()
				end
				local onlineList = player:GetFriendsOnline()
				return totalCount, #onlineList, inGameCount
			end)
			if ok and total then
				dash.Friends.All.Value.Text = tostring(total) .. " friends"
				dash.Friends.Online.Value.Text = tostring(online) .. " friends"
				dash.Friends.Offline.Value.Text = tostring(math.max(total - online, 0)) .. " friends"
				dash.Friends.InGame.Value.Text = tostring(inGame) .. " friends"
			end
		end

		-- Loop leve de telemetria (1s) + amigos (30s) com cancelamento no Destroy
		local alive = true
		table.insert(refs.Cleanups, function() alive = false end)

		task.spawn(function()
			local friendTimer = 0
			refreshFriends()
			while alive and refs.HostGui.Parent do
				dash.Server.Players.Value.Text = tostring(#Players:GetPlayers()) .. " playing"
				dash.Server.MaxPlayers.Value.Text = tostring(Players.MaxPlayers) .. " players can join this server"
				dash.Server.Time.Value.Text = formatHMS(time())

				pcall(function()
					local ping = ctx.IsStudio
						and (player and math.round((player:GetNetworkPing() * 2) / 0.01) or 0)
						or math.floor(math.clamp(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue(), 10, 700))
					dash.Server.Latency.Value.Text = tostring(ping) .. "ms"
				end)

				friendTimer += 1
				if friendTimer >= 30 then
					friendTimer = 0
					refreshFriends()
				end

				task.wait(1)
			end
		end)

		return HomeTab
	end

	windowObj.CreateHomeTab = attach
end

ctx.HomeTabBuilder = buildHomeTab
return buildHomeTab
