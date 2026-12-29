-- Hammerspoon config for macOS
-- Fast app switching + simple window snapping (no animations, i3-inspired)

-- Instant window placement (no macOS animation lag)
hs.window.animationDuration = 0

-- Primary modifier: Ctrl+Option
-- Tip: With the included Karabiner config, holding Caps Lock sends Ctrl+Option
-- (and tapping Caps Lock sends Escape), making Caps Lock act like i3's $mod.
local mod = { "ctrl", "alt" }
local modShift = { "ctrl", "alt", "shift" }

-- === Track previous app (for i3-style back-and-forth) ===
local previousApp = nil

local appWatcher = hs.application.watcher.new(function(_, eventType, appObject)
	if eventType == hs.application.watcher.deactivated and appObject then
		previousApp = appObject
	end
end)
appWatcher:start()

-- === Helpers ===
local function spaceWindowSet(spaceId)
	local onSpace = {}
	if not spaceId then return onSpace end
	for _, wid in ipairs(hs.spaces.windowsForSpace(spaceId) or {}) do
		onSpace[wid] = true
	end
	return onSpace
end

local function orderedAppWindowsOnSpace(appName, spaceId)
	local onSpace = spaceWindowSet(spaceId)
	local wins = {}
	for _, w in ipairs(hs.window.orderedWindows()) do
		local app = w:application()
		if app
			and app:name() == appName
			and w:isStandard()
			and w:isVisible()
			and onSpace[w:id()]
		then
			table.insert(wins, w)
		end
	end
	return wins
end

local function waitForAppOnSpace(appName, spaceId, onFound, attempts)
	attempts = attempts or 50
	if attempts <= 0 then return end
	local screen = hs.screen.mainScreen()
	if hs.spaces.activeSpaceOnScreen(screen) ~= spaceId then return end
	local wins = orderedAppWindowsOnSpace(appName, spaceId)
	if #wins > 0 then
		if onFound then onFound(wins[1]) end
		return
	end
	hs.timer.doAfter(0.1, function()
		waitForAppOnSpace(appName, spaceId, onFound, attempts - 1)
	end)
end

local function openFirefox(url)
	local app = hs.application.find("Firefox")
	if app then
		if url then
			hs.task.new(
				"/Applications/Firefox.app/Contents/MacOS/firefox",
				nil,
				{ "--new-window", url }
			):start()
		elseif not app:selectMenuItem({ "File", "New Window" }) then
			hs.task.new(
				"/Applications/Firefox.app/Contents/MacOS/firefox",
				nil,
				{ "--new-window" }
			):start()
		end
	else
		if url then
			hs.task.new("/usr/bin/open", nil, {
				"-a", "Firefox", "--args", "--new-window", url,
			}):start()
		else
			hs.application.open("Firefox")
		end
	end
end

local function openGhostty(dir)
	if not dir then
		local app = hs.application.find("Ghostty")
		if app and app:selectMenuItem({ "File", "New Window" }) then
			return
		end
	end
	local args = {
		"-na", "Ghostty.app", "--args", "--window-save-state=never",
	}
	if dir then
		table.insert(args, "--working-directory=" .. dir)
	end
	hs.task.new("/usr/bin/open", nil, args):start()
end

-- Apps that support spawning a fresh window in the current Space
local appNewWindow = {
	["Firefox"] = function() openFirefox() end,
	["Ghostty"] = function() openGhostty() end,
}

-- Focus an app in the current Space, or open/bring it here without jumping
-- Spaces. If already focused:
--   - with 2+ windows in this Space: cycle to the next window
--   - with 1 window in this Space:   toggle back to the previous app
local function focusOrOpenInCurrentSpace(appName)
	local screen = hs.screen.mainScreen()
	local spaceId = hs.spaces.activeSpaceOnScreen(screen)
	if not spaceId then
		hs.application.launchOrFocus(appName)
		return
	end

	local wins = orderedAppWindowsOnSpace(appName, spaceId)
	if #wins > 0 then
		local front = hs.application.frontmostApplication()
		if front and front:name() == appName then
			if #wins > 1 then
				wins[#wins]:focus()
			elseif previousApp and previousApp:isRunning() then
				local prevWins = orderedAppWindowsOnSpace(
					previousApp:name(),
					spaceId
				)
				if #prevWins > 0 then
					prevWins[1]:focus()
				else
					previousApp:activate()
				end
			end
		else
			wins[1]:focus()
		end
		return
	end

	-- No window on the current Space: open a new one or bring it here
	if appNewWindow[appName] then
		appNewWindow[appName]()
		waitForAppOnSpace(appName, spaceId, function(win)
			win:focus()
		end)
		return
	end

	local app = hs.application.find(appName)
	if app then
		local win = app:mainWindow() or app:allWindows()[1]
		if win then
			hs.spaces.moveWindowToSpace(win, spaceId)
			win:focus()
			return
		end
	end
	hs.application.open(appName)
end

local function snapWindow(win, xFrac, yFrac, wFrac, hFrac)
	if not win then return end
	local f = win:screen():frame()
	win:setFrame({
		x = f.x + math.floor(f.w * xFrac),
		y = f.y + math.floor(f.h * yFrac),
		w = math.floor(f.w * wFrac),
		h = math.floor(f.h * hFrac),
	})
end

local function snapFocused(xFrac, yFrac, wFrac, hFrac)
	snapWindow(hs.window.focusedWindow(), xFrac, yFrac, wFrac, hFrac)
end

-- === App Launch / Switch Shortcuts ===
-- Customize or add apps here to match your workflow
local appShortcuts = {
	["return"] = "Ghostty",     -- mod+Return: terminal (matches i3)
	["c"]      = "Firefox",     -- mod+c:      browser  (matches i3)
	["k"]      = "KeePassXC",   -- mod+k:      password manager
	["d"]      = "Discord",     -- mod+d:      chat
}

for key, appName in pairs(appShortcuts) do
	hs.hotkey.bind(mod, key, function()
		focusOrOpenInCurrentSpace(appName)
	end)
end

-- Back-and-forth between current and previous app
hs.hotkey.bind(mod, "tab", function()
	if previousApp and previousApp:isRunning() then
		previousApp:activate()
	end
end)

-- === Simple Window Snapping ===
-- Left half
hs.hotkey.bind(mod, "left", function() snapFocused(0, 0, 0.5, 1) end)
hs.hotkey.bind(mod, "h",    function() snapFocused(0, 0, 0.5, 1) end)

-- Right half
hs.hotkey.bind(mod, "right", function() snapFocused(0.5, 0, 0.5, 1) end)
hs.hotkey.bind(mod, "l",     function() snapFocused(0.5, 0, 0.5, 1) end)

-- Maximize (fills screen cleanly without slow macOS fullscreen Spaces)
hs.hotkey.bind(mod, "up", function() snapFocused(0, 0, 1, 1) end)
hs.hotkey.bind(mod, "m",  function() snapFocused(0, 0, 1, 1) end)

-- Center 80%x80% (like i3/float.sh cover layout)
hs.hotkey.bind(mod, "down", function() snapFocused(0.1, 0.1, 0.8, 0.8) end)
hs.hotkey.bind(mod, "g",    function() snapFocused(0.1, 0.1, 0.8, 0.8) end)

-- Move focused window to next/previous display
hs.hotkey.bind(modShift, "right", function()
	local win = hs.window.focusedWindow()
	if win then win:moveToScreen(win:screen():next(), false, true) end
end)

hs.hotkey.bind(modShift, "left", function()
	local win = hs.window.focusedWindow()
	if win then win:moveToScreen(win:screen():previous(), false, true) end
end)

-- === Workspace Preset: Browser Left + Terminal Right ===
hs.hotkey.bind(mod, "w", function()
	local browserName = "Firefox"
	local termName = "Ghostty"
	local screen = hs.screen.mainScreen()
	local spaceId = hs.spaces.activeSpaceOnScreen(screen)
	if not spaceId then return end

	if #orderedAppWindowsOnSpace(browserName, spaceId) == 0 then
		openFirefox()
	end
	if #orderedAppWindowsOnSpace(termName, spaceId) == 0 then
		openGhostty()
	end

	waitForAppOnSpace(browserName, spaceId, function(bwin)
		bwin:moveToScreen(screen, false, true)
		snapWindow(bwin, 0, 0, 0.5, 1)
	end)
	waitForAppOnSpace(termName, spaceId, function(twin)
		twin:moveToScreen(screen, false, true)
		snapWindow(twin, 0.5, 0, 0.5, 1)
		twin:focus()
	end)
end)

-- === Workspaces (via native macOS Ctrl+1..9, 0 Mission Control shortcuts) ===
-- Enable in: System Settings > Keyboard > Keyboard Shortcuts >
--            Mission Control > Switch to Desktop 1..10
local lastWorkspace = nil

local function currentWorkspaceIndex()
	local screen = hs.screen.mainScreen()
	local active = hs.spaces.activeSpaceOnScreen(screen)
	local all = hs.spaces.spacesForScreen(screen) or {}
	local idx = 0
	for _, id in ipairs(all) do
		if hs.spaces.spaceType(id) == "user" then
			idx = idx + 1
			if id == active then return idx end
		end
	end
	return nil
end

local function switchToWorkspace(index)
	local cur = currentWorkspaceIndex()
	local target = index
	if cur and cur == index and lastWorkspace and lastWorkspace ~= cur then
		target = lastWorkspace
	end
	if cur and cur ~= target then
		lastWorkspace = cur
	end
	hs.eventtap.keyStroke({ "ctrl" }, tostring(target % 10), 0)
end

for i = 1, 10 do
	local key = tostring(i % 10)
	hs.hotkey.bind(mod, key, function() switchToWorkspace(i) end)
end

-- === Menu Bar Workspace Indicator & Naming ===
-- On-the-fly renames (Mod+Shift+n or menu bar) override and persist.
local defaultWorkspaceNames = {
	[1]  = "email",
	[2]  = "notes",
	[3]  = "work-3",
	[4]  = "work-4",
	[5]  = "work-5",
	[6]  = "work-6",
	[7]  = "work-7",
	[8]  = "work-8",
	[9]  = "music",
	[10] = "keepass",
}

-- === Auto-Open Default App on Empty Workspace ===
local workspaceDefaultApps = {
	[1]  = function() openFirefox() end,
	[2]  = function() openGhostty(os.getenv("HOME") .. "/files/notes") end,
	[9]  = function() openFirefox("https://jellyfin.0x6c.xyz") end,
	[10] = function() hs.application.open("KeePassXC") end,
}

local function isSpaceEmpty(spaceId)
	local ids = hs.spaces.windowsForSpace(spaceId) or {}
	local onSpace = {}
	for _, wid in ipairs(ids) do onSpace[wid] = true end
	for _, w in ipairs(hs.window.orderedWindows()) do
		if onSpace[w:id()] and w:isStandard() and w:isVisible() then
			return false
		end
	end
	return true
end

local function maximizeOnSpace(spaceId, attempts)
	attempts = attempts or 30
	if attempts <= 0 then return end
	local screen = hs.screen.mainScreen()
	if hs.spaces.activeSpaceOnScreen(screen) ~= spaceId then return end
	local ids = hs.spaces.windowsForSpace(spaceId) or {}
	local onSpace = {}
	for _, wid in ipairs(ids) do onSpace[wid] = true end
	for _, w in ipairs(hs.window.orderedWindows()) do
		if onSpace[w:id()] and w:isStandard() and w:isVisible() then
			snapWindow(w, 0, 0, 1, 1)
			return
		end
	end
	hs.timer.doAfter(0.1, function()
		maximizeOnSpace(spaceId, attempts - 1)
	end)
end

local function workspaceName(n)
	local saved = hs.settings.get("workspaceNames") or {}
	local name = saved[tostring(n)]
	if name and name ~= "" then return name end
	return defaultWorkspaceNames[n]
end

local function workspaceLabel(n)
	local name = workspaceName(n)
	if name and name ~= "" then
		return n .. ": " .. name
	end
	return tostring(n)
end

local spaceMenubar = hs.menubar.new()

local function updateSpaceIndicator()
	if not spaceMenubar then return end
	local idx = currentWorkspaceIndex()
	spaceMenubar:setTitle(idx and ("[" .. workspaceLabel(idx) .. "]") or "[?]")
end

local function renameCurrentWorkspace()
	local cur = currentWorkspaceIndex()
	if not cur then return end
	local existing = workspaceName(cur) or ""
	hs.focus()
	local btn, text = hs.dialog.textPrompt(
		"Rename Desktop " .. cur,
		"Enter a name (leave blank to clear):",
		existing,
		"Save",
		"Cancel"
	)
	if btn ~= "Save" then return end
	local saved = hs.settings.get("workspaceNames") or {}
	if text == "" then
		saved[tostring(cur)] = nil
	else
		saved[tostring(cur)] = text
	end
	hs.settings.set("workspaceNames", saved)
	updateSpaceIndicator()
end

hs.hotkey.bind(modShift, "n", renameCurrentWorkspace)

if spaceMenubar then
	spaceMenubar:setMenu(function()
		local screen = hs.screen.mainScreen()
		local all = hs.spaces.spacesForScreen(screen) or {}
		local cur = currentWorkspaceIndex()
		local items = {}
		local idx = 0
		for _, id in ipairs(all) do
			if hs.spaces.spaceType(id) == "user" then
				idx = idx + 1
				local n = idx
				local name = workspaceName(n)
				local title = name and ("Desktop " .. n .. ": " .. name)
					or ("Desktop " .. n)
				table.insert(items, {
					title = title,
					checked = (n == cur),
					fn = function() switchToWorkspace(n) end,
				})
			end
		end
		table.insert(items, { title = "-" })
		table.insert(items, {
			title = "Rename current Desktop...",
			fn = renameCurrentWorkspace,
		})
		return items
	end)
	updateSpaceIndicator()
end

local autoOpenTimer = nil
local lastHandledSpaceId = nil

local function onSpaceChanged()
	updateSpaceIndicator()
	if autoOpenTimer then
		autoOpenTimer:stop()
		autoOpenTimer = nil
	end
	autoOpenTimer = hs.timer.doAfter(0.25, function()
		autoOpenTimer = nil
		local screen = hs.screen.mainScreen()
		local activeId = hs.spaces.activeSpaceOnScreen(screen)
		if not activeId or activeId == lastHandledSpaceId then return end
		lastHandledSpaceId = activeId

		local idx = currentWorkspaceIndex()
		local launcher = idx and workspaceDefaultApps[idx]
		if launcher and isSpaceEmpty(activeId) then
			launcher()
			maximizeOnSpace(activeId)
		end
	end)
end

local spaceWatcher = hs.spaces.watcher.new(onSpaceChanged)
spaceWatcher:start()

local screenWatcher = hs.screen.watcher.new(updateSpaceIndicator)
screenWatcher:start()

-- === Reload Config ===
hs.hotkey.bind(modShift, "r", function()
	hs.reload()
end)

hs.alert.show("Hammerspoon loaded")
