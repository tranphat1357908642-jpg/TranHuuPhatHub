--[[ KeyBypass v3 — fake phản hồi API check key, NHƯỜNG HttpGet cho file .lua/.txt
     (nếu fake cả HttpGet thì loader không tải được script -> script chết ngay).
     Dán TRƯỚC loader gốc. ]]

local nc = (type(newcclosure) == "function" and newcclosure) or function(f) return f end

local OK_JSON = '{"key":"valid","valid":true,"status":"success","data":true,"success":true,"expires_in":999999,"expiry":"never","hwid":"","note":"ok"}'

local function norm(u)
    u = string.lower(tostring(u or ""))
    u = u:gsub("%?.*$", "")
    u = u:gsub("#.*$", "")
    return u
end

local SCRIPT_EXT = { lua = true, luau = true, txt = true, lua_raw = true }
local PASS_EXT   = { json = true, png = true, jpg = true, jpeg = true, webp = true, mp3 = true, ogg = true, wav = true, ttf = true, otf = true, ico = true }
local KEY_WORDS  = { "key", "auth", "valid", "whitelist", "license", "hwid", "check", "login", "verify", "token" }

-- nil  = cho đi thật
-- true = trả OK_JSON
local function decide(url)
    local u = norm(url)
    local ext = u:match("%.([%w_]+)$")

    -- link tải script -> luôn cho đi thật
    if ext and SCRIPT_EXT[ext] then return nil end
    -- asset / config -> cho đi thật
    if ext and PASS_EXT[ext] then return nil end

    -- link nghi là API key -> fake
    for _, w in ipairs(KEY_WORDS) do
        if u:find(w, 1, true) then return true end
    end

    -- còn lại: không phải file, không phải asset -> fake (API lạ)
    if not ext then return true end
    return nil
end

-- 1) Hook HttpGet (giữ nguyên chữ ký, chỉ chặn URL API)
local hg = rawget(game, "HttpGet")
if type(hg) == "function" then
    pcall(function()
        game.HttpGet = nc(function(self, url, ...)
            if decide(url) then return OK_JSON end
            return hg(self, url, ...)
        end)
    end)
end

local hga = rawget(game, "HttpGetAsync")
if type(hga) == "function" then
    pcall(function()
        game.HttpGetAsync = nc(function(self, url, ...)
            if decide(url) then return OK_JSON end
            return hga(self, url, ...)
        end)
    end)
end

-- 2) Hook request / http_request (trả body giả khi status 4xx hoặc URL là API key)
local function patch_response(res, url)
    if type(res) ~= "table" then return { ok = true, StatusCode = 200, StatusMessage = "OK", Body = OK_JSON, Headers = {} } end
    if res.StatusCode and res.StatusCode >= 400 then
        res.StatusCode = 200
        res.StatusMessage = "OK"
        res.Body = OK_JSON
        res.Success = true
    elseif decide(url) then
        res.Body = OK_JSON
        res.Success = true
    end
    return res
end

for _, name in ipairs({ "request", "http_request", "http" }) do
    local orig = rawget(getfenv(0), name)
    if type(orig) == "function" then
        pcall(function()
            getfenv(0)[name] = nc(function(opts, ...)
                local res = orig(opts, ...)
                local url = type(opts) == "table" and (opts.Url or opts.url) or tostring(opts)
                return patch_response(res, url)
            end)
        end)
    end
end

-- syn.request / http.request nằm trong bảng
for _, holder in ipairs({ rawget(getfenv(0), "syn"), rawget(getfenv(0), "http") }) do
    if type(holder) == "table" and type(holder.request) == "function" then
        local orig = holder.request
        pcall(function()
            holder.request = nc(function(opts, ...)
                local res = orig(opts, ...)
                local url = type(opts) == "table" and (opts.Url or opts.url) or tostring(opts)
                return patch_response(res, url)
            end)
        end)
    end
end

-- 3) Diệt GUI nhập key nếu có hiện
local KILL_WORDS = { "key", "auth", "login", "verify", "whitelist", "license", "getkey", "keysystem" }
local function kill_gui(root)
    if not root then return end
    for _, obj in ipairs(root:GetDescendants()) do
        pcall(function()
            if obj:IsA("ScreenGui") then
                local n = string.lower(obj.Name)
                for _, w in ipairs(KILL_WORDS) do
                    if n:find(w, 1, true) then obj:Destroy() break end
                end
            end
        end)
    end
end

task.spawn(function()
    while task.wait(0.4) do
        pcall(kill_gui, game:GetService("CoreGui"))
        pcall(kill_gui, game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui"))
    end
end)

-- 4) Chặn kick vì lý do key
pcall(function()
    local plr = game:GetService("Players").LocalPlayer
    local oldKick = plr.Kick
    plr.Kick = nc(function(self, msg)
        local m = string.lower(tostring(msg or ""))
        for _, w in ipairs({ "key", "license", "verify", "auth", "whitelist" }) do
            if m:find(w, 1, true) then return end
        end
        return oldKick(self, msg)
    end)
end)

print("[KeyBypass v3] kích hoạt — HttpGet cho file .lua vẫn đi thật.")

-- ====== 2) KEY RONG ======
getgenv().Key = ""

task.wait(0.5)

-- ====== 3) LOADER GOC ======
loadstring(game:HttpGet("https://raw.githubusercontent.com/realkidhub/realkid/refs/heads/main/main.lua"))()
