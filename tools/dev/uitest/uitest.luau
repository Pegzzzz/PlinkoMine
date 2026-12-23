local Config = require({ __module = "Config" })
local Stats = require({ __module = "Stats" })
local UI = require({ __module = "UI" })
local Board = require({ __module = "Board" })
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
rawset(TS, "Create", function() return { Play = function() end, Cancel = function() end, Completed = { Connect = function() end, Wait = function() end } } end)
local lp = Instance.new("Player")
lp.WaitForChild = function(self, n) local f = Instance.new("Folder"); return f end
rawset(Players, "LocalPlayer", lp)
local st = STATE
st.passes = st.passes or {}
local app = setmetatable({ state = st, settings = table.clone(Config.DefaultSettings), expiry = {}, cooldownEnd = {}, skillTotal = {}, buyMode = "one", auto = false, autoBuy = false, autoDig = true, autoCarts = false, autoSkills = false, hitQueue = {}, collectQueue = {}, landQueue = {}, golemHits = 0, drillHits = 0, stateClock = os.clock(), crateCount = 1, muted = false, hatching = false }, { __index = function(t, k)
	return function() return 0 end
end })
app.stats = Stats.derive(st, st.passes)
app.stats.autoDrop = true
app.ui = UI.new(app)
app.board = Board.new(app.ui.boardFrame, app)
local ok, err = pcall(function() app.ui:refresh() end)
print("refresh", ok, err)
-- open every section and refresh
local n = 0
for id in app.ui.sections do
	local ok2, err2 = pcall(function()
		app.ui:show(id)
		app.ui:refresh()
	end)
	n += 1
	if not ok2 then print("SECTION FAIL", id, err2) end
end
print("sections", n)
-- pets
local ok3, err3 = pcall(function()
	app.ui.petSel = st.pets[1] and st.pets[1].u
	app.ui:refreshPets()
	app.ui:showHatch("basic", { { u = 999, id = "neondragon", rarity = 5, shiny = true }, { u = 998, id = "pebblepup", rarity = 1 } }, function() end)
	app.ui:showFuse({ u = 1, id = "pebblepup", t = 2, shiny = false })
	app.ui:firstClear(3, 100, 2)
	app.board:setPets(Stats.petEquipped(st))
	for i = 1, 300 do app.board:update(1 / 30) end
end)
print("pets ui", ok3, err3)
runCoroutines(200)
print("coroutines left", #CO)
for _, f in { "showSettings", "tutorialStep", "refreshIndex" } do
	if app.ui[f] then
		local ok4, err4 = pcall(function() app.ui[f](app.ui) end)
		if not ok4 then print("FAIL", f, err4) end
	end
end
local ok5, err5 = pcall(function()
	app.autoOpen = "gem"
	app.ui:showCrateReveal("gem", { { id = Config.Relics[1].id, count = 1 }, { id = Config.Relics[5].id, count = 3, shiny = true } })
	app.ui:finishReels()
	app.ui:hideCrateReveal()
	app.ui:firstClear(21, 1000, 3, true)
	app.ui:showHatch({ img = "crate_gem", color = Color3.new(1, 1, 0) }, { { u = 77, id = "seasongriffin", rarity = 8 } }, function() end)
	app.ui:refreshEquipped()
	app.autoHatch = "basic"
	app.ui:show("auto"); for _, r in app.ui.autoRows do if r.drop then app.ui:fillAuto(r.def, r.drop) end end
	app.ui:refreshAuto(); print("auto rows", app.ui.autoRows.eggs.note.Text, app.ui.autoRows.eggs.btn.Text, app.ui.autoRows.carts.btn.Text, app.ui.autoBtn.Text)
	app.ui:showHatch("basic", { { u = 997, id = "pebblepup", rarity = 1 } }, function() end)
	app.ui:refreshPets()
	print("autohatch", app.ui.petAutoLink.Text)
	app.state.autoBest = false
	app.ui:refreshPets(); app.ui.gearMissing = true; app.ui:refreshGear(); app.ui:refreshCrates(); app.ui:refreshSpin()
	app.state.flakes = 60; app.state.friends = 2
	app.ui:show("event"); app.ui:refreshEvent(); app.ui:show("friends"); app.ui:refreshFriends(); app.ui:favoritePrompt()
	print("event", app.ui.eventFlakes.Text, app.ui.eventOpenBtn.Text, app.ui.eventTimer.Text, #app.ui.eventCells)
	-- UPDATE 2: gift calendar + snow egg
	local gc = Config.GiftCalendar
	app.state.day = gc.firstDay + 3; app.state.giftCal = 1 + 4
	app.ui:refreshEvent()
	print("calendar", app.ui.calInfo.Text, app.ui:calendarReady(), #app.ui.calCells, app.ui.calCells[1].state.Text, app.ui.calCells[2].state.Text, app.ui.calCells[4].state.Text, app.ui.calCells[5].state.Text, app.ui.calCells[15].state.Text)
	app.ui:claimCalendar(1); app.ui:claimCalendar(9)
	app.state.day = gc.firstDay - 2; app.ui:refreshEvent(); print("calendar before", app.ui.calInfo.Text, app.ui:calendarReady())
	app.state.day = gc.closeDay + 1; app.ui:refreshEvent(); print("calendar after", app.ui.calInfo.Text, app.ui:calendarReady(), app.ui.calCells[3].state.Text)
	app.state.day = gc.firstDay + 14; app.state.giftCal = 2 ^ 15 - 1; app.ui:refreshEvent(); print("calendar done", app.ui.calInfo.Text, app.ui:calendarReady())
	print("snow egg", app.ui.eventEggBtn.Text, app.ui.eventEggOdds.Text)
	app.ui:show("pets"); app.ui:refreshPets()
	print("snow row", app.ui.eggRows.snow.odds.Text, app.ui.eggRows.snow.b1.Text, app.ui.eggRows.snow.b3.Text)
	app.ui:show("event")
	print("friends", app.ui.friendBonus.Text)
	print("autobest", app.ui.gearHead.Text, app.ui.gearSum.Text, app.ui.goalSum.Text, app.ui.spinLeft.Text)
	app.ui:show("relics"); app.ui:close("right"); app.ui:setTab("loot"); app.ui:setTab("loot"); assert(app.ui.tab == nil, "tab did not close")
	app.ui:setTab("shop"); app.ui:show("shop"); app.ui:close(); assert(next(app.ui.openSet) == nil, "close left something open")
end)
print("crate ui", ok5, err5, app.autoOpen)
runCoroutines(100)
print("UI SMOKE DONE")
