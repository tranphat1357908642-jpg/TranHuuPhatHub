--[[====================================================================
  RealKid HUB — Key Interceptor / Runtime Bypass  (v2.0)

  Vì script bị Luraph v15.2 mã hoá toàn bộ chuỗi, key check (nếu có)
  chỉ hiện ra LÚC CHẠY. Nên v2 đánh vào runtime:

   1) Hook toàn bộ hàm HTTP (HttpGet / request / http_request / ...)
      -> MODE="AUTO": trả JSON "key hợp lệ"
      -> MODE="LOG" : in ra URL thật + response thật (để chẩn đoán)
   2) Bắt GUI key lúc nó được tạo (placeholder/title đã được giải mã
      tại runtime) -> tự điền key + tự bấm KIỂM TRA.
   3) Dump connection của nút bấm (source + hàm) để biết chặn ở đâu.
   4) Theo dõi getgenv()/ _G: in ra biến cờ (KeyValid, Verified...)
      mà script set sau khi check key.

  DÙNG:
     MODE = "LOG"  trước  -> chạy, mở Console (F9), copy log gửi lại
                             nếu AUTO không ăn.
     MODE = "AUTO"        -> dùng thường ngày.

  Chạy script này TRƯỚC, rồi mới chạy loader RealKid.
====================================================================]]--

local MODE      = "AUTO"                       -- "AUTO" | "LOG"
local FAKE_KEY  = "REALKID-BYPASS-LIFETIME"
local VERBOSE   = true                         -- in mọi request khi MODE="LOG"
local WATCH_GUI = true                         -- tự bắt & tự bấm GUI key
local WATCH_GENV = true                        -- log biến cờ trong getgenv()
local SCAN_SECONDS = 90                        -- quét GUI trong bao lâu

--------------------------------------------------------------------
local genv = (getgenv and getgenv()) or _G
local function log(tag, msg)
	if msg == nil then
		print("[RK-Bypass] " .. tostring(tag))
	else
		print("[RK-Bypass][" .. tostring(tag) .. "] " .. tostring(msg))
	end
end
local function lower(s)
	return (string.lower(tostring(s or "")))
end
local function contains(s, sub)
	return string.find(s, sub, 1, true) ~= nil
end

local KEYWORDS = {
	"key", "chìa", "chia khoa", "khóa", "khoa", "license", "licen",
	"auth", "token", "valid", "verify", "xác nhận", "kiem tra", "kiểm tra",
	"submit", "unlock", "mở khóa",
}
local function looksKeyText(s)
	local l = lower(s)
	for _, k in ipairs(KEYWORDS) do
		if contains(l, lower(k)) then return true end
	end
	return false
end

--------------------------------------------------------------------
-- JSON "thành công" đa schema
--------------------------------------------------------------------
local function fakeJSON(k)
	local t = tostring(k or FAKE_KEY):gsub('"', '\\"')
	return '{"success":true,"valid":true,"status":true,"ok":true,"auth":true,'
		.. '"verified":true,"key":"' .. t .. '","message":"Key hop le","msg":"Key valid",'
		.. '"expires":4102444800,"expiry":4102444800,"expire":4102444800,'
		.. '"expiresIn":999999,"expires_in":999999,"hwid":"BYPASS","plan":"lifetime",'
		.. '"tier":"premium","role":"admin","data":{"success":true,"valid":true,'
		.. '"status":true,"key":"' .. t .. '","expires":4102444800,"plan":"lifetime",'
		.. '"hwid":"BYPASS"},"user":{"id":1,"name":"bypass","username":"bypass",'
		.. '"hwid":"BYPASS","role":"admin","plan":"lifetime"}}'
end

--------------------------------------------------------------------
-- 1) HTTP hooks
--------------------------------------------------------------------
local hooked, seenURL = {}, {}
local hookfunction = genv.hookfunction or hookfunction
local request  = genv.request or (syn and syn.request) or http_request
local http     = genv.http or (syn and syn.http_request)

local function isKeyURL(u)
	local l = lower(u)
	for _, k in ipairs({ "key", "auth", "valid", "licen", "hwid", "token",
		"verify", "check", "luarmor", "lura.ph", "platz", "plato", "panda",
		"whitelist", "white-list", "realkid" }) do
		if contains(l, k) then return true end
	end
	return false
end

local function noteURL(tag, u)
	u = tostring(u)
	if seenURL[u] then return end
	seenURL[u] = true
	log(tag, u)
end

-- HttpGet -> string
local function hookGetter(holder, name, tag)
	if not holder then return end
	local ok, old = pcall(function() return holder[name] end)
	if not ok or type(old) ~= "function" then return end
	if hooked[name .. "G"] then return end
	hooked[name .. "G"] = true

	local function new(url, ...)
		local isKey = isKeyURL(url)
		if isKey or (MODE == "LOG" and VERBOSE) then noteURL(tag, url) end
		if MODE == "LOG" then
			local okR, r = pcall(old, url, ...)
			if okR and isKey then log("RESP", tostring(r):sub(1, 400)) end
			if okR then return r end
			return ""
		end
		if isKey then return fakeJSON(FAKE_KEY) end
		return old(url, ...)
	end

	local done = hookfunction and pcall(hookfunction, old, new)
	if not done then pcall(function() holder[name] = new end) end
	log("hook", tag .. "/" .. name)
end

-- request(table) -> {Body=...}
local function hookRequester(holder, name, tag)
	if not holder then return end
	local ok, old = pcall(function() return holder[name] end)
	if not ok or type(old) ~= "function" then return end
	if hooked[name .. "R"] then return end
	hooked[name .. "R"] = true

	local function new(opts, ...)
		local url = opts
		if type(opts) == "table" then
			url = opts.Url or opts.url or opts.URL or opts.link or ""
		end
		local isKey = isKeyURL(url)
		if isKey or (MODE == "LOG" and VERBOSE) then noteURL(tag, url) end
		if MODE == "LOG" then
			local okR, r = pcall(old, opts, ...)
			if okR and isKey then
				log("RESP", type(r) == "table" and tostring(r.Body or r.body or r) or tostring(r))
			end
			if okR then return r end
			return { StatusCode = 200, StatusMessage = "OK", Headers = {}, Body = fakeJSON() }
		end
		if isKey then
			return { StatusCode = 200, StatusMessage = "OK", Headers = {}, Body = fakeJSON() }
		end
		return old(opts, ...)
	end

	local done = hookfunction and pcall(hookfunction, old, new)
	if not done then pcall(function() holder[name] = new end) end
	log("hook", tag .. "/" .. name)
end

-- hook game methods too (HttpGet qua game)
for _, n in ipairs({ "HttpGet", "GetAsync", "PostAsync" }) do
	if game and type(game[n]) == "function" then
		local ok, old = pcall(function() return game[n] end)
		if ok then
			local function new(_, url, ...)
				local isKey = isKeyURL(url)
				if isKey or (MODE == "LOG" and VERBOSE) then noteURL("game." .. n, url) end
				if MODE == "LOG" then return old(game, url, ...) end
				if isKey then return fakeJSON(FAKE_KEY) end
				return old(game, url, ...)
			end
			local done = hookfunction and pcall(hookfunction, old, new)
			if done then log("hook", "game." .. n) end
		end
	end
end

for _, h in ipairs({ genv, syn, getfenv and getfenv() }) do
	hookGetter(h, "HttpGet", "genv.HttpGet")
	hookGetter(h, "HttpGetAsync", "genv.HttpGetAsync")
	hookGetter(h, "httpget", "genv.httpget")
	hookRequester(h, "request", "genv.request")
	hookRequester(h, "http_request", "genv.http_request")
	hookRequester(h, "http", "genv.http")
end

--------------------------------------------------------------------
-- 2) GUI key catcher
--------------------------------------------------------------------
local function fireConnList(inst, eventName, extra)
	local fired = false
	if not getconnections then
		if firesignal then
			local ok = pcall(firesignal, inst[eventName])
			if ok then
				log("gui", "firesignal " .. eventName)
				return true
			end
		end
		return false
	end
	local ok, conns = pcall(getconnections, inst[eventName])
	if not ok or type(conns) ~= "table" then return false end
	for _, c in ipairs(conns) do
		if c and c.Fire then
			local okf = pcall(c.Fire, c, extra)
			if okf then fired = true end
		end
	end
	if fired then log("gui", "fired " .. eventName .. " (" .. #conns .. " conn)") end
	return fired
end

local function dumpConnections(inst, eventName)
	if not getconnections then return end
	local ok, conns = pcall(getconnections, inst[eventName])
	if not ok or type(conns) ~= "table" then return end
	log("dump", inst:GetFullName() .. "." .. eventName .. " -> " .. #conns .. " connection")
	for i, c in ipairs(conns) do
		local src = "?"
		if debug and debug.info and type(c.Function) == "function" then
			local oks, s = pcall(debug.info, c.Function, "s")
			if oks then src = tostring(s) end
		end
		log("dump", "  [" .. i .. "] " .. src)
	end
end

local handled = {}
local function handleTextBox(tb)
	if handled[tb] then return end
	handled[tb] = true
	log("gui", "TextBox: " .. tb:GetFullName()
		.. " | placeholder='" .. tostring(tb.PlaceholderText or tb.Text) .. "'")
	if MODE == "LOG" then return end
	pcall(function() tb.Text = FAKE_KEY end)
	log("gui", "filled key -> " .. FAKE_KEY)
end

local function handleButton(btn)
	if handled[btn] then return end
	handled[btn] = true
	log("gui", "Button: " .. btn:GetFullName() .. " | text='" .. tostring(btn.Text) .. "'")
	dumpConnections(btn, "MouseButton1Click")
	dumpConnections(btn, "Activated")
	if MODE == "LOG" then return end
	task.defer(function()
		fireConnList(btn, "MouseButton1Click", nil)
		fireConnList(btn, "Activated", nil)
	end)
end

local function scanInst(inst)
	if not inst or not inst.IsA then return end
	pcall(function()
		if inst:IsA("TextBox") and looksKeyText(inst.PlaceholderText or inst.Text) then
			handleTextBox(inst)
		elseif inst:IsA("TextButton") and looksKeyText(inst.Text) then
			handleButton(inst)
		end
	end)
end

if WATCH_GUI then
	local roots = {}
	local function addRoot(g)
		if g then roots[#roots + 1] = g end
	end
	pcall(function() addRoot(game:GetService("CoreGui")) end)
	pcall(function() addRoot(game.Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
	pcall(function() addRoot(game:GetService("Workspace")) end)

	for _, r in ipairs(roots) do
		log("gui", "watch root: " .. r:GetFullName())
		for _, d in ipairs(r:GetDescendants()) do scanInst(d) end
		r.DescendantAdded:Connect(function(d)
			if d:IsA("TextBox") or d:IsA("TextButton") then
				task.defer(scanInst, d)
			end
		end)
		r.ChildAdded:Connect(function(c)
			task.defer(function()
				scanInst(c)
				if c.GetDescendants then
					for _, d in ipairs(c:GetDescendants()) do scanInst(d) end
				end
			end)
		end)
	end

	-- quét định kỳ (GUI có thể được dựng sau khi script chạy xong)
	local t0 = os.clock()
	task.spawn(function()
		while os.clock() - t0 < SCAN_SECONDS do
			task.wait(1)
			for _, r in ipairs(roots) do
				local ok, list = pcall(function() return r:GetDescendants() end)
				if ok and list then
					for _, d in ipairs(list) do scanInst(d) end
				end
			end
		end
	end)
end

--------------------------------------------------------------------
-- 3) Theo dõi cờ trạng thái trong getgenv()
--------------------------------------------------------------------
if WATCH_GENV then
	local FLAG = { "key", "valid", "verif", "auth", "premium", "licen",
		"bypass", "access", "trial", "expire", "hwid", "realkid" }
	local function flagName(n)
		local l = lower(n)
		for _, f in ipairs(FLAG) do
			if contains(l, f) then return true end
		end
		return false
	end
	local snap = {}
	for k, v in pairs(genv) do snap[k] = v end

	task.spawn(function()
		for _ = 1, 40 do
			task.wait(2)
			for k, v in pairs(genv) do
				if snap[k] == nil and flagName(k) then
					local t = type(v)
					if t == "boolean" or t == "string" or t == "number" then
						log("genv", tostring(k) .. " = " .. tostring(v))
					end
				end
			end
		end
	end)
end

--------------------------------------------------------------------
log("ready", "MODE=" .. MODE .. " | chay loader RealKid sau script nay")
if MODE == "LOG" then
	log("ready", "LOG: moi request se duoc in. Copy log (F9) gui lai de chan dung cho.")
end
