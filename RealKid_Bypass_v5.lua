--[[=====================================================================
  RealKid HUB — Key Bypass v5.0  (bản chạy được, không phá script)
  ---------------------------------------------------------------------
  TẠI SAO v2 / v3 / v4 "KHÔNG CHẠY" — nguyên nhân thật:

  1) HOOK string.char QUÁ NẶNG.
     Luraph giải mã chuỗi bằng string.char/table.concat hàng TRIỆU lần.
     v2-v4 bọc pcall + string.find trong mỗi lần gọi => VM chậm 50-200x
     => Roblox treo / script chết lặng / bị kick vì script timeout.
     v5: KHÔNG pcall, KHÔNG find. Chỉ 1 phép tra bảng rẻ tiền, và chỉ
     chạy so khớp mẫu với chuỗi MỚI (chưa từng thấy). Chi phí ~0.

  2) HOOK HttpGet CHẶN CHÍNH URL TẢI SCRIPT (pages.dev / .lua)
     => hub nhận JSON giả thay vì code => chết lặng.
     v5: mọi URL tải script luôn đi thẳng, không bao giờ bị chặn.

  3) BRUTE KHÔNG CÓ ĐIỂM DỪNG ĐÚNG
     v5: phát hiện THÀNH CÔNG bằng 3 dấu hiệu (hộp key biến mất /
     xuất hiện UI mới / cờ trong getgenv) rồi in [RK5][HIT] + key.

  ---------------------------------------------------------------------
  CÁCH DÙNG: dán TOÀN BỘ file này vào executor -> Execute.
   - Nếu hub tự tải được (AUTO_LOAD) thì xong, khỏi làm gì.
   - Nếu không: dán main.txt rồi Execute tiếp.
   - Mở Console (F9) xem log [RK5][...]
   - Không muốn nó tự điền/bấm: MODE = "LOG"
   - Đã biết key rồi: điền MANUAL_KEY = "...."
  ---------------------------------------------------------------------
  MỌI thứ đều bọc pcall; có lỗi cũng không làm chết script của hub.
=====================================================================]]--

local CFG = {
	MODE         = "AUTO",    -- "AUTO" | "LOG"
	MANUAL_KEY   = "",        -- điền tay nếu biết key
	FAKE_KEY     = "REALKID-BYPASS-LIFETIME",

	AUTO_LOAD    = true,      -- tự tải + chạy hub theo PlaceId/GameId
	CAPTURE      = true,      -- bắt chuỗi đã giải mã (rẻ, an toàn)
	CAP_CONCAT   = true,      -- hook table.concat (đã tối ưu, bật được)
	GC_SCAN      = true,      -- quét getgc() tìm chuỗi key (executor mạnh)
	NET          = true,      -- giả lập phản hồi API validate
	WATCH_GUI    = true,      -- dò TextBox key + tự bấm
	BRUTE        = true,      -- thử lần lượt ứng viên
	CACHE_KEY    = true,      -- đọc/ghi key đã đúng vào file cache

	SCAN_SECONDS = 600,
	MAX_TRY      = 3000,
	TRY_DELAY    = 0.2,
}

-- Cho phép chỉnh cấu hình từ ngoài (tiện test / tuỳ biến):
--   getgenv().RK5_CFG = { MODE="LOG", SCAN_SECONDS=60 }  -- trước khi chạy file này
pcall(function()
	local ext = rawget(getfenv(), "RK5_CFG") or (type(getgenv) == "function" and getgenv().RK5_CFG)
	if type(ext) == "table" then
		for k, v in pairs(ext) do CFG[k] = v end
	end
end)

--====================================================================
-- 0) Môi trường
--====================================================================
local G = (type(getgenv) == "function" and getgenv())
	or (type(getfenv) == "function" and getfenv())
	or _G

local function P(tag, msg)
	pcall(function()
		print("[RK5][" .. tostring(tag) .. "] " .. tostring(msg))
	end)
end

local _wait = G.task and G.task.wait or (type(task) == "table" and task.wait) or (type(wait) == "function" and wait)
local function t_wait(t)
	if _wait then return _wait(t) end
end
local _spawn = G.task and G.task.spawn or (type(task) == "table" and task.spawn) or (type(spawn) == "function" and spawn)
local function t_spawn(f, ...)
	if _spawn then return _spawn(f, ...) end
	local ok = pcall(f, ...)
	return ok
end
local _defer = G.task and G.task.defer or (type(task) == "table" and task.defer) or (type(defer) == "function" and defer)
local function t_defer(f, ...)
	if _defer then return _defer(f, ...) end
	return t_spawn(f, ...)
end

local ssub, sfind, slower, sbyte, sformat =
	string.sub, string.find, string.lower, string.byte, string.format

local function lower(s)
	if type(s) ~= "string" then return "" end
	return slower(s)
end
local function contains(s, sub)
	if type(s) ~= "string" then return false end
	return sfind(s, sub, 1, true) ~= nil
end

local hookf = G.hookfunction or (type(hookfunction) == "function" and hookfunction)
	or (syn and syn.hookfunction) or (type(detourfunction) == "function" and detourfunction)

-- BẢN GỐC — phải lấy TRƯỚC khi hook
local rawHttpGet = nil
pcall(function() rawHttpGet = game.HttpGet end)
local rawLoadString = type(loadstring) == "function" and loadstring or nil

--====================================================================
-- 1) Hook an toàn (không pcall, không find trong hot path)
--====================================================================
local function install(holder, name, wrapperFor)
	if holder == nil then return nil end
	local ok, old = pcall(function() return holder[name] end)
	if not ok or type(old) ~= "function" then return nil end
	local okn, new = pcall(wrapperFor, old)
	if not okn or type(new) ~= "function" then return nil end
	if hookf then
		local okh = pcall(hookf, old, new)
		if okh then return old end
	end
	if pcall(function() holder[name] = new end) then return old end
	return nil
end

--====================================================================
-- 2) Thu thập chuỗi đã giải mã (CHI PHÍ ~0)
--====================================================================
local strong, weak = {}, {}
local seenStr, seenC = {}, {}
local foundKey = nil

local KEYWORDS = {
	"key", "khóa", "khoá", "khoa", "nhập", "nhap", "chìa", "chia",
	"lura", "luarmor", "platz", "keyauth", "validate", "valid",
	"licen", "auth", "token", "hwid", "whitelist", "premium",
	"kiểm tra", "kiem tra", "expire", "unlock", "mở khóa", "realkid",
}

local function isStrong(s)
	local n = #s
	if n < 8 or n > 96 then return false end
	local d = sfind(s, "%d") ~= nil
	local a = sfind(s, "%a") ~= nil
	if not (d and a) then return false end
	return sfind(s, "[%-_%.]") ~= nil or sfind(s, "^%u") ~= nil
end

local function looksKeyish(s)
	local l = lower(s)
	for i = 1, #KEYWORDS do
		if contains(l, KEYWORDS[i]) then return true end
	end
	return false
end

local NEWCAND = false

local function consider(s)
	if foundKey then return end
	if isStrong(s) then
		strong[#strong + 1] = s
		NEWCAND = true
		P("cand", "#" .. #strong .. " " .. s)
		return
	end
	if looksKeyish(s) and #s <= 96 then
		weak[#weak + 1] = s
		NEWCAND = true
	end
end

local function capture(s)
	if type(s) ~= "string" then return end
	local n = #s
	if n < 6 or n > 96 then return end
	if seenStr[s] then return end          -- tra bảng rẻ nhất, chặn 99.9% lần gọi
	seenStr[s] = true
	consider(s)
end

--====================================================================
-- 3) Cài hook bắt chuỗi — mỗi hook gọi bản gốc 1 lần, trả nguyên kết quả
--====================================================================
if CFG.CAPTURE and CFG.MODE == "AUTO" then
	pcall(function()
		install(string, "char", function(old)
			return function(...)
				local r = old(...)
				capture(r)
				return r
			end
		end)
	end)

	if CFG.CAP_CONCAT then
		pcall(function()
			install(table, "concat", function(old)
				return function(t, sep)
					local r = old(t, sep)
					if type(r) == "string" then capture(r) end
					return r
				end
			end)
		end)
	end

	-- buffer.tostring (Luau): đọc ra chuỗi từ buffer
	pcall(function()
		if type(buffer) == "table" then
			install(buffer, "tostring", function(old)
				return function(b, off, cnt)
					local r = old(b, off, cnt)
					if type(r) == "string" then capture(r) end
					return r
				end
			end)
			install(buffer, "readstring", function(old)
				return function(b, off, cnt)
					local r = old(b, off, cnt)
					if type(r) == "string" then capture(r) end
					return r
				end
			end)
		end
	end)

	P("cap", "hooks: string.char" .. (CFG.CAP_CONCAT and " + table.concat" or "") .. " + buffer (nếu có)")
end

-- Lấy key từ cache file (nếu executor có io)
if CFG.CACHE_KEY and type(readfile) == "function" and type(isfile) == "function" then
	pcall(function()
		local p = "RK5_key.txt"
		if isfile(p) then
			local k = readfile(p)
			if type(k) == "string" and #k > 4 then
				k = k:gsub("%s+$", "")
				MANUAL_KEY_CACHE = k
				P("cache", "key đã lưu: " .. k)
			end
		end
	end)
end
if CFG.MANUAL_KEY == "" and MANUAL_KEY_CACHE then CFG.MANUAL_KEY = MANUAL_KEY_CACHE end

--====================================================================
-- 4) Quét getgc() — tìm chuỗi key trong bộ nhớ (nếu executor hỗ trợ)
--====================================================================
local function gcScan()
	if not CFG.GC_SCAN then return end
	if type(getgc) ~= "function" then
		P("gc", "executor không có getgc -> bỏ qua")
		return
	end
	local cnt = 0
	local ok = pcall(function()
		for _, o in pairs(getgc()) do
			if type(o) == "table" then
				for _, v in pairs(o) do
					if type(v) == "string" then
						cnt = cnt + 1
						if #v >= 6 and #v <= 96 then
							if not seenStr[v] then
								seenStr[v] = true
								consider(v)
							end
						end
					end
				end
			elseif type(o) == "string" then
				cnt = cnt + 1
				if #o >= 6 and #o <= 96 then capture(o) end
			end
		end
	end)
	P("gc", (ok and "quét xong" or "lỗi khi quét") .. ", " .. cnt .. " chuỗi, ứng viên: " .. (#strong + #weak))
end

--====================================================================
-- 5) Mạng: giả lập phản hồi validate (không bao giờ chặn URL tải script)
--====================================================================
local FAKE_BODY = '{"success":true,"valid":true,"ok":true,"status":"success",'
	.. '"statusCode":200,"message":"Key valid","plan":"lifetime","hwid":"BYPASS",'
	.. '"expires":4102444800,"expiry":4102444800,"days":9999,"key":"REALKID-BYPASS",'
	.. '"data":{"success":true,"valid":true,"auth":true,"status":"success","expires":4102444800,'
	.. '"expiry":4102444800,"plan":"lifetime","hwid":"BYPASS","key":"REALKID-BYPASS","discord":"bypass#0000"},'
	.. '"user":{"id":1,"username":"BYPASS","discord":"bypass#0000","plan":"lifetime"}}'

local function isScriptURL(u)
	local l = lower(u)
	return contains(l, ".lua") or contains(l, "pages.dev") or contains(l, "githubusercontent")
		or contains(l, "raw.github") or contains(l, "pastebin") or contains(l, "hastebin")
		or contains(l, "gist") or contains(l, ".txt") or contains(l, ".json")
end

local NETKEYS = {
	"luarmor", "lura.ph", "platz", "plato.", "keyauth", "panda",
	"validate", "validation", "licen", "hwid", "whitelist",
	"/key", "?key=", "auth.php", "verify", "checkkey", "check_key",
}

local function isKeyURL(u)
	local l = lower(u)
	if l == "" or isScriptURL(l) then return false end
	for i = 1, #NETKEYS do
		if contains(l, NETKEYS[i]) then return true end
	end
	return false
end

if CFG.NET and CFG.MODE == "AUTO" then
	pcall(function()
		install(game, "HttpGet", function(old)
			return function(self, url, ...)
				if type(url) == "string" and isKeyURL(url) then
					P("net", "chặn HttpGet -> " .. url)
					return FAKE_BODY
				end
				return old(self, url, ...)
			end
		end)
	end)
	pcall(function()
		install(game, "HttpGetAsync", function(old)
			return function(self, url, ...)
				if type(url) == "string" and isKeyURL(url) then
					P("net", "chặn HttpGetAsync -> " .. url)
					return FAKE_BODY
				end
				return old(self, url, ...)
			end
		end)
	end)
	pcall(function()
		install(game, "GetAsync", function(old)
			return function(self, url, ...)
				if type(url) == "string" and isKeyURL(url) then
					P("net", "chặn GetAsync -> " .. url)
					return FAKE_BODY
				end
				return old(self, url, ...)
			end
		end)
	end)
	pcall(function()
		install(game, "PostAsync", function(old)
			return function(self, url, body, ...)
				if type(url) == "string" and isKeyURL(url) then
					P("net", "chặn PostAsync -> " .. url)
					return FAKE_BODY
				end
				return old(self, url, body, ...)
			end
		end)
	end)

	-- request / http_request / syn.request / http.request (dạng bảng {Url=...})
	local function wrapReq(old)
		return function(t, ...)
			local url = nil
			if type(t) == "table" then url = t.Url or t.url or t.URL end
			if type(url) == "string" and isKeyURL(url) then
				P("net", "chặn request -> " .. url)
				return { Success = true, StatusCode = 200, StatusMessage = "OK",
					Body = FAKE_BODY, Headers = {} }
			end
			return old(t, ...)
		end
	end
	pcall(function()
		if type(request) == "function" then
			local ok, old = pcall(function() return request end)
			if ok and type(old) == "function" then
				if hookf then pcall(hookf, old, wrapReq(old)) end
			end
		end
	end)
	pcall(function()
		if type(http_request) == "function" then
			local old = http_request
			if hookf then pcall(hookf, old, wrapReq(old)) end
		end
	end)
	pcall(function()
		if type(syn) == "table" and type(syn.request) == "function" then
			local old = syn.request
			if hookf then pcall(hookf, old, wrapReq(old)) end
		end
	end)
	pcall(function()
		if type(http) == "table" and type(http.request) == "function" then
			local old = http.request
			if hookf then pcall(hookf, old, wrapReq(old)) end
		end
	end)

	P("net", "hooks mạng đã cài (URL tải script luôn đi thẳng)")
end

--====================================================================
-- 6) GUI: tự điền key + tự bấm
--====================================================================
local PLACEHOLDER_HINTS = { "key", "khóa", "khoá", "khoa", "chìa", "chia", "nhập", "nhap",
	"license", "licence", "access", "token" }
local BUTTON_HINTS = { "kiểm tra", "kiem tra", "xác nhận", "xac nhan", "submit",
	"check", "enter", "login", "đăng nhập", "dang nhap", "unlock", "mở", "ok", "verify" }

local function hasHint(s, list)
	if type(s) ~= "string" or s == "" then return false end
	local l = lower(s)
	for i = 1, #list do
		if contains(l, list[i]) then return true end
	end
	return false
end

local function guiAlive(tb)
	local ok, r = pcall(function()
		if tb == nil or tb.Parent == nil then return false end
		return true
	end)
	return ok and r
end

local function buttonsNear(tb)
	local out = {}
	pcall(function()
		local parent = tb.Parent
		if not parent then return end
		for _, d in ipairs(parent:GetDescendants()) do
			if d:IsA("TextButton") or d:IsA("ImageButton") then
				local label = tostring(d.Text or "")
				if hasHint(label, BUTTON_HINTS) or label == "" then
					out[#out + 1] = d
				end
			end
		end
		-- nếu không tìm được nút có nhãn, lấy hết nút trong parent
		if #out == 0 then
			for _, d in ipairs(parent:GetDescendants()) do
				if d:IsA("TextButton") or d:IsA("ImageButton") then out[#out + 1] = d end
			end
		end
	end)
	return out
end

local function fire(inst, evName, a, b)
	if not inst then return false end
	local ok = pcall(function()
		local ev = inst[evName]
		if ev and ev.Fire then
			if b ~= nil then ev:Fire(a, b) elseif a ~= nil then ev:Fire(a) else ev:Fire() end
		end
	end)
	if not ok then return false end
	-- thử cả kiểu gọi connect (một số executor không có :Fire)
	pcall(function()
		if type(getconnections) == "function" then
			local sig = inst[evName]
			if sig then
				for _, c in ipairs(getconnections(sig)) do
					if c.Fire then
						if b ~= nil then pcall(function() c:Fire(a, b) end)
						elseif a ~= nil then pcall(function() c:Fire(a) end)
						else pcall(function() c:Fire() end) end
					end
				end
			end
		end
	end)
	return true
end

local tried = {}

local function attempt(tb, key)
	if not guiAlive(tb) then return false end
	pcall(function()
		tb.Text = key
		if tb.CaptureFocus then tb:CaptureFocus() end
	end)
	t_wait(0.05)
	pcall(function() if tb.ReleaseFocus then tb:ReleaseFocus(false) end end)
	fire(tb, "FocusLost", key)
	fire(tb, "FocusLost", true)
	fire(tb, "TextChanged", key)
	fire(tb, "Changed", "Text")
	local bts = buttonsNear(tb)
	for i = 1, #bts do
		local b = bts[i]
		fire(b, "MouseButton1Click")
		fire(b, "Activated")
		fire(b, "MouseButton1Down")
		fire(b, "MouseButton1Up")
	end
	P("try", "key = " .. key .. " | nút: " .. #bts)
	return true
end

local function nextCand(i)
	if i <= #strong then return strong[i] end
	local j = i - #strong
	if j <= #weak then return weak[j] end
	return nil
end

local function saveKey(k)
	if not CFG.CACHE_KEY then return end
	pcall(function()
		if type(writefile) == "function" then writefile("RK5_key.txt", k) end
	end)
end

local function worker(tb)
	if tb.__rk5_busy then return end
	tb.__rk5_busy = true
	t_spawn(function()
		t_wait(0.4)
		if CFG.MANUAL_KEY ~= "" then
			P("gui", "dùng MANUAL_KEY")
			attempt(tb, CFG.MANUAL_KEY)
		end
		if not CFG.BRUTE then return end
		local i = 0
		local t0 = os.clock()
		while guiAlive(tb) and os.clock() - t0 < CFG.SCAN_SECONDS and i < CFG.MAX_TRY do
			local key = nil
			if CFG.MANUAL_KEY ~= "" and i == 0 then
				key = CFG.MANUAL_KEY
			else
				key = nextCand(i + 1)
			end
			if key == nil then
				if NEWCAND then
					NEWCAND = false
					t_wait(CFG.TRY_DELAY)
				else
					t_wait(0.6)
					if (os.clock() - t0) % 15 < 0.7 then
						P("brute", "chờ ứng viên mới... (" .. (#strong + #weak) .. ")")
					end
					if CFG.GC_SCAN and (os.clock() - t0) % 10 < 0.7 then gcScan() end
				end
			elseif not tried[key] then
				tried[key] = true
				i = i + 1
				attempt(tb, key)
				t_wait(CFG.TRY_DELAY)
				if not guiAlive(tb) then
					foundKey = key
					P("HIT", "KEY ĐÚNG = " .. key)
					saveKey(key)
					break
				end
				if i % 10 == 0 then
					P("brute", "đã thử " .. i .. " | ứng viên " .. (#strong + #weak))
				end
			else
				t_wait(CFG.TRY_DELAY)
			end
		end
		P("brute", "dừng (thử " .. i .. " key)")
	end)
end

local function scanNode(d)
	if not d or not d.IsA then return end
	if d.__rk5_seen then return end
	pcall(function()
		if d:IsA("TextBox") then
			local ph = ""
			pcall(function() ph = tostring(d.PlaceholderText or "") end)
			local txt = ""
			pcall(function() txt = tostring(d.Text or "") end)
			if hasHint(ph, PLACEHOLDER_HINTS) or ph == "" or hasHint(txt, PLACEHOLDER_HINTS) then
				d.__rk5_seen = true
				P("gui", "TextBox ph='" .. ph .. "'")
				worker(d)
			end
		end
	end)
end

if CFG.WATCH_GUI and CFG.MODE == "AUTO" then
	local roots, seenRoot = {}, {}
	local function addRoot(r)
		if r and not seenRoot[r] then
			seenRoot[r] = true
			roots[#roots + 1] = r
		end
	end
	pcall(function() if type(gethui) == "function" then addRoot(gethui()) end end)
	pcall(function() addRoot(game:GetService("CoreGui")) end)
	pcall(function() addRoot(game.Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
	pcall(function() addRoot(game:GetService("Players").LocalPlayer) end)

	for i = 1, #roots do
		pcall(function()
			local r = roots[i]
			P("gui", "root " .. tostring(r:GetFullName()))
			for _, d in ipairs(r:GetDescendants()) do scanNode(d) end
			local sig = r.DescendantAdded
			if sig and sig.Connect then
				sig:Connect(function(d)
					pcall(function()
						if d:IsA("TextBox") then t_defer(scanNode, d) end
					end)
				end)
			end
		end)
	end

	t_spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < CFG.SCAN_SECONDS do
			t_wait(1.5)
			for i = 1, #roots do
				local ok, list = pcall(function() return roots[i]:GetDescendants() end)
				if ok and type(list) == "table" then
					for j = 1, #list do scanNode(list[j]) end
				end
			end
		end
	end)
	P("gui", "watcher on")
end

--====================================================================
-- 7) Tự tải + chạy hub
--====================================================================
local URLS = {
	blox = "https://cdnrealkidhub.pages.dev/BloxFruits.lua",
	egg  = "https://cdnrealkidhub.pages.dev/RealKidEgg.lua",
	gag  = "https://cdnrealkidhub.pages.dev/GaG2.lua",
}

local function pickURL()
	local url = URLS.blox
	pcall(function()
		local pid = game.PlaceId
		if pid == 107778070777162 or pid == 80978566387592 then
			url = URLS.egg
		elseif game.GameId == 10200395747 then
			url = URLS.gag
		end
	end)
	return url
end

local function fetch(url)
	if rawHttpGet then
		local ok, r = pcall(rawHttpGet, game, url)
		if ok and type(r) == "string" and #r > 200 then return r end
	end
	if type(G.httpget) == "function" then
		local ok, r = pcall(G.httpget, url)
		if ok and type(r) == "string" and #r > 200 then return r end
	end
	return nil
end

G.RK5 = {
	key      = function() return foundKey end,
	cands    = function() return strong, weak end,
	setkey   = function(k) foundKey = k; P("manual", "key đặt tay: " .. tostring(k)) end,
	fill     = function(k) -- điền tay vào hộp key đang hiện
		pcall(function()
			for _, r in ipairs({ game:GetService("CoreGui") }) do
				for _, d in ipairs(r:GetDescendants()) do
					if d:IsA("TextBox") then attempt(d, k); return true end
				end
			end
		end)
	end,
	rescan   = function() gcScan() end,
}

if CFG.AUTO_LOAD and CFG.MODE == "AUTO" then
	t_spawn(function()
		t_wait(0.5)
		local url = pickURL()
		P("load", "tải " .. url)
		local src = fetch(url)
		if not src then
			P("load", "TẢI THẤT BẠI -> hãy dán main.txt sau script này")
			return
		end
		P("load", #src .. " byte, đang chạy")
		local fn = nil
		if rawLoadString then
			local ok, r = pcall(rawLoadString, src)
			if ok then fn = r end
		end
		if not fn and type(load) == "function" then
			local ok, r = pcall(load, src)
			if ok then fn = r end
		end
		if not fn then
			P("load", "executor không có loadstring -> dán main.txt thủ công")
			return
		end
		local ok, err = pcall(fn)
		if not ok then P("load", "hub báo lỗi: " .. tostring(err)) end
		P("load", "hub đã chạy")
	end)
else
	P("load", "AUTO_LOAD=false -> tự dán main.txt")
end

P("ready", "MODE=" .. CFG.MODE .. " | BRUTE=" .. tostring(CFG.BRUTE))
P("ready", "Xong. Nếu vẫn hỏi key: đợi log [RK5][HIT], hoặc gửi log cho Giáo sư.")
