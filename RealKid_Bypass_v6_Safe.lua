--[[=============================================================
  RealKid HUB - GUI Assist v6 "SAFE"
  ---------------------------------------------------------------
  v5 lam vang game. Nguyen nhan: hook string.char / table.concat
  / buffer trong mot VM Luraph -> de quy + tran stack / CPU.
  Ban v6 KHONG hook bat ky ham nao cua engine.
  Chi lam 1 viec: thay hop nhap key -> tu dien -> tu bam nut.
  Moi thu boc pcall, vong lap 0.35s, khong getgc, khong getconnections.
=============================================================]]

local G = (getgenv and getgenv()) or _G

local CFG = {
  MODE       = "AUTO",   -- "AUTO" = dien + bam | "LOG" = chi phat hien, khong dien
  MANUAL_KEY = "",       -- da biet key thi dien vao day
  CANDIDATES = {},       -- danh sach key thu lan luot (neu co)
  TRY_DELAY  = 0.9,      -- giay giua moi lan thu
  MAX_TRIES  = 40,       -- dung han sau N lan (0 = khong gioi han)
  SCAN_SECONDS = 300,    -- tu tat sau N giay
  CLICK      = true,     -- tu bam nut
}
if type(G.RK6_CFG) == "table" then
  for k, v in pairs(G.RK6_CFG) do CFG[k] = v end
end

--=========================== helpers ===========================
local function log(tag, msg)
  print(string.format("[RK6][%s] %s", tostring(tag), tostring(msg)))
end

local function svc(name)
  local s
  pcall(function() s = game:GetService(name) end)
  return s
end

local Players   = svc("Players")
local CoreGui   = svc("CoreGui")
local Workspace = svc("Workspace")

local function flatten(list)
  local out = {}
  for _, v in ipairs(list or {}) do
    if type(v) == "string" and v ~= "" then table.insert(out, v) end
  end
  return out
end

local queue = flatten(CFG.CANDIDATES)
if type(CFG.MANUAL_KEY) == "string" and CFG.MANUAL_KEY ~= "" then
  table.insert(queue, 1, CFG.MANUAL_KEY)
end

local qIndex, tries, done = 1, 0, false
local seenBox = setmetatable({}, { __mode = "k" })
local lastTry = 0

local function nextKey()
  if #queue == 0 then return nil end
  if qIndex > #queue then
    if CFG.MAX_TRIES > 0 and tries >= CFG.MAX_TRIES then return nil end
    qIndex = 1
  end
  local k = queue[qIndex]
  qIndex = qIndex + 1
  return k
end

--=========================== detect ============================
local HINT_BOX = {
  "key", "keys", "khóa", "khoa", "chìa", "chia", "khoa1",
  "nhập", "nhap", "license", "lifetime", "mã", "ma:",
  "discord", "token",
}
local HINT_BTN = {
  "kiểm tra", "kiem tra", "xác nhận", "xac nhan", "submit",
  "check", "enter", "nhập", "kich hoat", "kích hoạt",
  "mở khóa", "mo khoa", "unlock", "activate", "continue", "ok", "go",
}

local function lower(s)
  if type(s) ~= "string" then return "" end
  local ok, r = pcall(string.lower, s)
  if ok and type(r) == "string" then return r end
  return ""
end

local function hasHint(s, list)
  local l = lower(s)
  if l == "" then return false end
  for i = 1, #list do
    if string.find(l, list[i], 1, true) then return true end
  end
  return false
end

local function isKeyBox(inst)
  if not inst or inst.ClassName ~= "TextBox" then return false end
  local ph = ""
  pcall(function() ph = tostring(inst.PlaceholderText or "") end)
  if hasHint(ph, HINT_BOX) then return true end
  local nm = ""
  pcall(function() nm = tostring(inst.Name or "") end)
  if hasHint(nm, HINT_BOX) then return true end
  return false
end

local function isSubmit(inst)
  if not inst then return false end
  local cls = inst.ClassName
  if cls ~= "TextButton" and cls ~= "ImageButton" then return false end
  local txt = ""
  pcall(function() txt = tostring(inst.Text or "") end)
  if hasHint(txt, HINT_BTN) then return true end
  local nm = ""
  pcall(function() nm = tostring(inst.Name or "") end)
  if hasHint(nm, HINT_BTN) then return true end
  return false
end

local function findBoxes(root)
  local out = {}
  if not root then return out end
  pcall(function()
    for _, d in ipairs(root:GetDescendants()) do
      if d.ClassName == "TextBox" and isKeyBox(d) then
        table.insert(out, d)
      end
    end
  end)
  return out
end

local function findButtonFor(box)
  -- khong dung getgc / getconnections (ton CPU, co the lam vang game)
  local node = box
  for _ = 1, 3 do
    local parent
    pcall(function() parent = node.Parent end)
    if not parent then break end
    local found
    pcall(function()
      for _, d in ipairs(parent:GetChildren()) do
        if isSubmit(d) then found = d; break end
      end
    end)
    if not found then
      pcall(function()
        for _, d in ipairs(parent:GetDescendants()) do
          if isSubmit(d) then found = d; break end
        end
      end)
    end
    if found then return found end
    node = parent
  end
  return nil
end

--=========================== actions ===========================
local function fireButton(btn)
  if not btn then return false end
  local okAny = false
  pcall(function()
    btn.MouseButton1Click:Fire()
    okAny = true
  end)
  pcall(function()
    btn.Activated:Fire()
    okAny = true
  end)
  return okAny
end

local function fillBox(box, key)
  if not box or not key then return false end
  local ok = pcall(function() box.Text = key end)
  if not ok then return false end
  pcall(function() box:CaptureFocus() end)
  pcall(function()
    box.CursorPosition = -1
  end)
  return true
end

--=========================== main loop ==========================
local viewers = {}
pcall(function() if CoreGui then table.insert(viewers, CoreGui) end end)
pcall(function()
  local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
  if pg then table.insert(viewers, pg) end
end)
pcall(function() if Workspace then table.insert(viewers, Workspace) end end)

log("cfg", string.format("MODE=%s | CANDIDATES=%d | CLICK=%s", tostring(CFG.MODE), #queue, tostring(CFG.CLICK)))
log("net", "KHONG hook string/table/buffer/http -> khong the lam cham hay treo VM")

local t0 = os.clock()

local function tick()
  if done then return end
  local now = os.clock()
  if CFG.SCAN_SECONDS and CFG.SCAN_SECONDS > 0 and (now - t0) > CFG.SCAN_SECONDS then
    done = true
    log("stop", "het thoi gian quan sat (SCAN_SECONDS)")
    return
  end

  for i = 1, #viewers do
    local boxes = findBoxes(viewers[i])
    for j = 1, #boxes do
      local box = boxes[j]
      if not seenBox[box] then
        seenBox[box] = true
        local ph = ""
        pcall(function() ph = tostring(box.PlaceholderText or "") end)
        log("gui", string.format("TextBox ph='%s' (parent=%s)", ph, tostring(box.Parent and box.Parent.Name)))
        local btn = findButtonFor(box)
        if btn then
          log("gui", string.format("nut submit = '%s'", tostring(btn.Text)))
        else
          log("gui", "khong tim thay nut submit -> chi dien, dong chi tu Enter")
        end
      end

      if CFG.MODE == "AUTO" and queue[1] and (now - lastTry) >= CFG.TRY_DELAY then
        local key = nextKey()
        if key then
          lastTry = now
          tries = tries + 1
          local okFill = fillBox(box, key)
          log("try", string.format("#%d key='%s' fill=%s", tries, tostring(key), tostring(okFill)))
          if CFG.CLICK then
            local btn = findButtonFor(box)
            if btn then
              local okFire = fireButton(btn)
              log("try", string.format("click=%s", tostring(okFire)))
            end
          end
          if CFG.MODE == "LOG" then
            log("log", "MODE=LOG -> khong dien key that")
          end
        else
          if tries > 0 and (now - lastTry) > CFG.TRY_DELAY then
            log("stop", "het danh sach key de thu (hoac cham MAX_TRIES)")
            done = true
            return
          end
        end
      end
    end
  end
end

local function loop()
  while not done do
    pcall(tick)
    if task and task.wait then task.wait(0.35) else wait(0.35) end
  end
end

if task and task.spawn then
  task.spawn(loop)
else
  spawn(loop)
end

--=========================== API tay ===========================
G.RK6 = {
  fill = function(key)
    for i = 1, #viewers do
      for _, box in ipairs(findBoxes(viewers[i])) do
        if fillBox(box, key) then log("manual", "da dien " .. tostring(key)) return true end
      end
    end
    return false
  end,
  click = function()
    for i = 1, #viewers do
      for _, box in ipairs(findBoxes(viewers[i])) do
        local btn = findButtonFor(box)
        if btn then return fireButton(btn) end
      end
    end
    return false
  end,
  addkeys = function(list)
    for _, k in ipairs(list or {}) do
      if type(k) == "string" and k ~= "" then table.insert(queue, k) end
    end
    done = false
    log("api", "them " .. tostring(#(list or {})) .. " key vao hang doi")
  end,
  rescan = function() seenBox = setmetatable({}, { __mode = "k" }) end,
  stop = function() done = true log("api", "da dung") end,
  status = function()
    log("api", string.format("tries=%d queue=%d done=%s", tries, #queue, tostring(done)))
  end,
}

log("ready", "v6 SAFE da chay. Khong hook engine.")
log("ready", "Neu van vang game -> do hub/executor, khong phai file nay. Gui Giao su log F9.")
