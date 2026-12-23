local Stats = require({ __module = "Stats" })
local Config = require({ __module = "Config" })
local fails = 0
local function check(name, ok) if not ok then fails += 1 end print(ok and "ok  " or "FAIL", name) end
STATE.settings = { muted = false, autoDrop = true, autoBuy = true, autoCarts = false }
local hadAuto = Stats.derive(STATE, STATE.passes).autoBuy
MAINFN({ Parent = client })
local app = APP
check("app built", app.ui ~= nil and app.board ~= nil)
check("auto drop on when unlocked", app.auto == Stats.derive(STATE, STATE.passes).autoDrop)
check("auto buy follows saved choice + unlock", app.autoBuy == (hadAuto and true or false))
for i = 1, 60 do STEP(1 / 30); runCoroutines(1) end
check("music picked for the zone", string.find(MUSIC.SoundId, "%d%d%d%d") ~= nil); print("    ", MUSIC.SoundId)
-- every sound plays
local t0 = os.clock(); while os.clock() - t0 < 0.5 do end -- (sounds have a short minimum gap)
for name in Config.Sounds do local n = #PLAYED; app:sound(name, 0.05); check("sound " .. name, app.settings.dropSounds == false and name == "drop" or #PLAYED == n + 1) end
runCoroutines(40)
app:setMuted(true); local n = #PLAYED; app:sound("golem", 0); check("mute", #PLAYED == n and MUSIC.Volume == 0); app:setMuted(false)
-- a broken connection must not jam buttons
BROKEN.HatchEgg, BROKEN.UseSkill, BROKEN.Dig = true, true, true
app:hatchEgg("basic", 1); check("hatch not stuck", app.hatching ~= true)
local sk; for _, id in STATE.loadout do if id ~= "" and id ~= "punch" then sk = id break end end
if sk then app.cooldownEnd[sk] = 0; app:useSkill(sk); check("skill not stuck", app:skillRemaining(sk) == 0) end
app:dig()
-- questions can be refused
app.ui.popup.Visible = false; app.ui.popupQueue = {}
CALLS = {}
app.state.zone = #Config.Zones; app:rebirth()
check("rebirth asks", app.ui.popup.Visible and app.ui.popupNo.Visible and not table.find(CALLS, "Rebirth"))
KEY({ KeyCode = Enum.KeyCode.Q }, false); app.ui.popupCancel()
check("rebirth refused", not app.ui.popup.Visible and not table.find(CALLS, "Rebirth"))
-- welcome-back + news wait in line
HANDLERS.Welcome(1000, 4000, false); app.ui:showPopup("NEWS", "x", "OK")
check("popups queue", app.ui.popup.Visible and #app.ui.popupQueue == 1)
-- the toggles are saved
FIRED.SaveSettings = nil
app:setToggle("autoCarts", true); check("toggle kept", app.autoCarts and app.settings.autoCarts)
-- losing the perk switches auto buy off, getting it back restores the choice
app.settings.autoBuy = true
local st2 = table.clone(STATE); st2.perks = {}; st2.passes = {}; st2.bestZone, st2.zone, st2.rebirths, st2.ascensions = 1, 1, 0, 0; st2.perks = table.clone(STATE.perks or {}); for k in st2.perks do st2.perks[k] = 0 end
HANDLERS.State(st2); check("locked perk = off", app.autoBuy == false and app.settings.autoBuy == true)
for name, f in HANDLERS do if name == "Notify" then f("HELLO") elseif name == "LevelUp" then f(3, 5) end end
for i = 1, 120 do STEP(1 / 30); runCoroutines(1) end
print(fails == 0 and "MAIN CLIENT OK" or ("MAIN CLIENT FAILS " .. fails))
