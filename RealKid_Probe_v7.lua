--[[====================================================================
  RealKid_Probe_v7.lua        --  "khong the vang game"  --
  Muc dich: KHONG hook, KHONG getgc, KHONG getconnections trong vong lap.
            Chi QUAN SAT va IN RA man hinh cho biet hub dang lam gi.
  Dung khi v5/v6 "khong chay" -> can du lieu that de biet tac o dau.
====================================================================]]--

local CFG = {
  INTERVAL   = 0.60,        -- giay / lan quet
  DURATION   = 240,         -- tu tat sau 4 phut
  MAXLINES   = 60,          -- so dong toi da moi lan quet
  AUTO_FILL  = true,        -- tu dien vao o nhap key
  AUTO_CLICK = true,        -- tu bam nut xac nhan
  MANUAL_KEY = "",          -- da biet key thi dien vao day
  DUMP_FILE  = true,        -- ghi bao cao ra file (neu executor ho tro)
  VERBOSE    = false,       -- true = in CA TextLabel/Frame (rat nhieu dong)
}

-- cho phep chinh tu ngoai: getgenv().RK7_CFG = {...} truoc khi Execute
local env = (typeof(getgenv) == "function" and getgenv()) or _G
if type(env.RK7_CFG) == "table" then
  for k, v in pairs(env.RK7_CFG) do CFG[k] = v end
end

local T0 = os.clock()
local function P(tag, msg)
  print("[RK7][" .. tostring(tag) .. "] " .. tostring(msg))
end

-- ================= doc property an toan =================
local function sp(o, prop)
  local ok, v = pcall(function() return o[prop] end)
  if ok then return v end
  return nil
end
local function ss(v)
  if v == nil then return "" end
  return tostring(v)
end

-- ================= cac goc can quet =================
local LIST = {}
local seenRoot = {}
local function addRoot(o, label)
  if not o then return end
  local id = tostring(o)
  if seenRoot[id] then return end
  seenRoot[id] = true
  LIST[#LIST + 1] = { obj = o, label = label }
end

local function buildRoots()
  LIST = {}; seenRoot = {}
  pcall(function() if gethui then addRoot(gethui(), "gethui") end end)
  pcall(function() addRoot(game:GetService("CoreGui"), "CoreGui") end)
  pcall(function()
    local plr = game:GetService("Players").LocalPlayer
    if plr then addRoot(plr:FindFirstChild("PlayerGui"), "PlayerGui") end
  end)
  pcall(function() addRoot(workspace, "Workspace") end)
end

-- ================= phan loai "co phai o nhap key" =================
local HINT = {
  "key", "khoa", "khóa", "chìa", "chia", "nhap", "nhập", "enter", "input",
  "license", "licen", "token", "activate", "kich hoat", "kích hoạt",
}
local function hasHint(s)
  if s == nil then return false end
  s = string.lower(tostring(s))
  for _, h in ipairs(HINT) do
    if string.find(s, h, 1, true) then return true end
  end
  return false
end

local BTN_HINT = {
  "kiem tra", "kiểm tra", "xac nhan", "xác nhận", "submit", "confirm",
  "check", "verify", "login", "dang nhap", "đăng nhập", "unlock", "mo khoa",
  "mở khóa", "enter", "ok", "continue", "tiep tuc", "kích hoạt", "kich hoat",
}
local function isSubmitBtn(s)
  if s == nil then return false end
  s = string.lower(tostring(s))
  for _, h in ipairs(BTN_HINT) do
    if string.find(s, h, 1, true) then return true end
  end
  return false
end

-- ================= hanh dong =================
local function setText(tb, val)
  local ok1 = pcall(function() tb.Text = val end)
  local ok2 = pcall(function() if tb.SetText then tb:SetText(val) end end)
  return ok1 or ok2
end

local function fireBtn(btn)
  local clicked = false
  pcall(function()
    if getconnections then
      local sig = btn.MouseButton1Click
      if sig then
        for _, c in ipairs(getconnections(sig)) do
          pcall(function() c:Fire() end)
          clicked = true
        end
      end
    end
  end)
  if not clicked then
    pcall(function() btn:FireMouseButton1Click() end)
    pcall(function() firesignal(btn.MouseButton1Click) end)
    pcall(function() btn.MouseButton1Click:Fire() end)
    clicked = true
  end
  return clicked
end

-- ================= quet =================
local seenInst = {}
local filledFor = {}
local clicks = 0
local scanCount = 0

local function pathOf(o)
  local parts, cur, depth = {}, o, 0
  while cur and depth < 4 do
    local nm = sp(cur, "Name") or "?"
    local cl = sp(cur, "ClassName") or "?"
    table.insert(parts, 1, tostring(nm) .. "<" .. tostring(cl) .. ">")
    cur = sp(cur, "Parent")
    depth = depth + 1
  end
  return table.concat(parts, " / ")
end

local function scanOnce()
  buildRoots()
  scanCount = scanCount + 1
  local total, lines, boxes, btns = 0, 0, 0, 0

  for _, r in ipairs(LIST) do
    local ok, desc = pcall(function() return r.obj:GetDescendants() end)
    if ok and desc then
      for _, d in ipairs(desc) do
        total = total + 1
        local cls = sp(d, "ClassName") or "?"
        local id = tostring(d)
        local isNew = not seenInst[id]
        seenInst[id] = true

        if cls == "TextBox" then
          boxes = boxes + 1
          local ph = ss(sp(d, "PlaceholderText"))
          local tx = ss(sp(d, "Text"))
          local vis = sp(d, "Visible")
          if lines < CFG.MAXLINES and (isNew or CFG.VERBOSE) then
            lines = lines + 1
            P("BOX", "#" .. boxes .. " ph='" .. ph .. "' text='" .. tx ..
              "' vis=" .. ss(vis) .. " @" .. r.label .. " :: " .. pathOf(d))
          end
          -- ==== tu dien ====
          if CFG.AUTO_FILL and not filledFor[id] then
            local key = CFG.MANUAL_KEY
            if key == "" then key = "RK7-TEST-KEY-0001" end
            filledFor[id] = true
            local okf = setText(d, key)
            P("FILL", (okf and "OK" or "FAIL") .. " -> " .. key .. "  (o ph='" .. ph .. "')")
          end
        elseif cls == "TextButton" or cls == "ImageButton" then
          btns = btns + 1
          local tx  = ss(sp(d, "Text"))
          local nm  = ss(sp(d, "Name"))
          local vis = sp(d, "Visible")
          if lines < CFG.MAXLINES and (isNew or CFG.VERBOSE) then
            lines = lines + 1
            P("BTN", "#" .. btns .. " name='" .. nm .. "' text='" .. tx ..
              "' vis=" .. ss(vis) .. " @" .. r.label)
          end
          if CFG.AUTO_CLICK and (isSubmitBtn(tx) or isSubmitBtn(nm)) then
            if not seenInst[id .. ":clicked"] then
              seenInst[id .. ":clicked"] = true
              local okc = fireBtn(d)
              clicks = clicks + 1
              P("CLICK", "#" .. clicks .. " '" .. (tx ~= "" and tx or nm) .. "' -> " .. tostring(okc))
            end
          end
        else
          local tx = ss(sp(d, "Text"))
          if lines < CFG.MAXLINES and isNew and hasHint(tx) and #tx > 2 then
            lines = lines + 1
            P("TXT", "'" .. tx .. "' <" .. cls .. ">")
          end
          if lines < CFG.MAXLINES and isNew and CFG.VERBOSE then
            lines = lines + 1
            P("OBJ", cls .. " '" .. ss(sp(d, "Name")) .. "' @" .. r.label)
          end
        end
      end
    end
  end

  if scanCount == 1 or scanCount % 10 == 0 then
    P("scan", "#" .. scanCount .. " tong=" .. total .. " TextBox=" .. boxes ..
      " Button=" .. btns .. " filled=" .. tostring(next(filledFor) ~= nil) ..
      " t=" .. string.format("%.1f", os.clock() - T0) .. "s")
  end
  if boxes == 0 and scanCount == 3 then
    P("warn", "KHONG thay TextBox nao. GUI co the ve bang Drawing/ImGui/ViewportFrame,")
    P("warn", "hoac hub chua mo man hinh nhap key (script khong chay duoc).")
  end
end

-- ================= bao cao day du (go tay) =================
local function report()
  buildRoots()
  local out = {}
  out[#out + 1] = "=== RealKid Probe v7 report ==="
  out[#out + 1] = "time=" .. tostring(os.date and os.date("%H:%M:%S") or "")
  for _, r in ipairs(LIST) do
    local ok, desc = pcall(function() return r.obj:GetDescendants() end)
    if ok and desc then
      out[#out + 1] = "-- " .. r.label .. " : " .. #desc .. " instances"
      local n = 0
      for _, d in ipairs(desc) do
        local cls = sp(d, "ClassName") or "?"
        local tx, ph = ss(sp(d, "Text")), ss(sp(d, "PlaceholderText"))
        if n < 300 and (tx ~= "" or ph ~= "" or cls == "TextBox") then
          n = n + 1
          out[#out + 1] = string.format("  %-14s name=%-24s text=%-30s ph=%s",
            cls, ss(sp(d, "Name")), tx:sub(1, 30), ph:sub(1, 30))
        end
      end
    else
      out[#out + 1] = "-- " .. r.label .. " : KHONG doc duoc (executor chan)"
    end
  end
  local txt = table.concat(out, "\n")
  print(txt)
  if CFG.DUMP_FILE and writefile then
    pcall(function() writefile("RK7_report.txt", txt) end)
    P("dump", "da ghi RK7_report.txt")
  end
  if setclipboard then
    pcall(function() setclipboard(txt) end)
    P("dump", "da copy vao clipboard -> chi can Ctrl+V gui Giao su")
  end
  return txt
end

-- ================= thong tin moi truong =================
local function envInfo()
  P("env", "executor genv=" .. tostring(env ~= _G and "getgenv" or "_G"))
  P("env", "Drawing=" .. tostring((env.Drawing or Drawing) ~= nil)
        .. " getconnections=" .. tostring(getconnections ~= nil)
        .. " firesignal=" .. tostring(firesignal ~= nil)
        .. " gethui=" .. tostring(gethui ~= nil)
        .. " writefile=" .. tostring(writefile ~= nil))
  pcall(function()
    local plr = game:GetService("Players").LocalPlayer
    local pg = plr and plr:FindFirstChild("PlayerGui")
    if pg then
      local names = {}
      for _, c in ipairs(pg:GetChildren()) do names[#names + 1] = c.Name .. "<" .. c.ClassName .. ">" end
      P("PlayerGui", table.concat(names, ", "):sub(1, 400))
    end
  end)
end

-- ================= API tay =================
env.RK7 = setmetatable({
  fill = function(k) CFG.MANUAL_KEY = tostring(k or ""); filledFor = {}; P("api", "fill=" .. CFG.MANUAL_KEY) end,
  report = report,
  scan = scanOnce,
  click = function()
    for _, r in ipairs(LIST) do
      local ok, desc = pcall(function() return r.obj:GetDescendants() end)
      if ok and desc then
        for _, d in ipairs(desc) do
          local cls = sp(d, "ClassName")
          if cls == "TextButton" or cls == "ImageButton" then
            if isSubmitBtn(sp(d, "Text")) or isSubmitBtn(sp(d, "Name")) then fireBtn(d) end
          end
        end
      end
    end
  end,
  status = function()
    P("status", "scan=" .. scanCount .. " clicks=" .. clicks ..
      " t=" .. string.format("%.1f", os.clock() - T0) .. "s")
  end,
}, { __index = function() return nil end })

-- ================= khoi dong =================
envInfo()
P("ready", "che do: AUTO_FILL=" .. tostring(CFG.AUTO_FILL) ..
  " AUTO_CLICK=" .. tostring(CFG.AUTO_CLICK) ..
  " MANUAL_KEY='" .. tostring(CFG.MANUAL_KEY) .. "'")
P("ready", "dang cho man hinh nhap key xuat hien... (F9 de xem)")
P("ready", "go tay: RK7.report()  |  RK7.fill('KEY')  |  RK7.status()")

if getgenv then pcall(function() getgenv().RK7 = env.RK7 end) end

local function loop()
  local t0 = os.clock()
  while os.clock() - t0 < CFG.DURATION do
    local ok, err = pcall(scanOnce)
    if not ok then P("err", tostring(err):sub(1, 200)) end
    if task and task.wait then task.wait(CFG.INTERVAL) else wait(CFG.INTERVAL) end
  end
  P("done", "het " .. CFG.DURATION .. "s. Go RK7.report() de lay bao cao.")
end

if task and task.spawn then task.spawn(loop) else spawn(loop) end
