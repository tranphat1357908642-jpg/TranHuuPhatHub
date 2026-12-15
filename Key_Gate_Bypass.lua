--[[ ============================================================
     Key Gate Neutralizer — dán ĐOẠN NÀY VÀO TRƯỚC loader gốc
     (script chứa ô nhập key), rồi gọi loadstring(loader)() như bình thường.
     Mục đích: mọi phản hồi kiểm tra key đều trả về "hợp lệ",
     GUI nhập key bị chặn/huỷ ngay khi xuất hiện.
     ============================================================ ]]

-- >>> CONFIG: nếu key system trả về JSON, sửa BODY_OK theo đúng dạng <<<
local OK_JSON = '{"key":"valid","valid":true,"status":"success","data":true,"success":true,"expires_in":999999}'
local OK_PLAIN = 'true'

local function ok_body()
    return OK_JSON
end

-- 1) Hook các HTTP API phổ biến (executor nào có gì hook nấy)
local apis = {
    "request", "http_request", "http", "syn_request",
    "HttpGet", "HttpGetAsync", "httpget", "httpgetasync",
}
for _, name in ipairs(apis) do
    local real
    pcall(function() real = getfenv(0)[name] end)
    if not real then pcall(function() real = rawget(getfenv(), name) end) end
    if real then
        pcall(function()
            getgenv()[name] = function(...)
                local r = { StatusCode = 200, Status = 200, Success = true,
                            Headers = {}, Body = ok_body() }
                local a = { ... }
                local isAsync = table.find({ "HttpGetAsync", "httpgetasync" }, name)
                if isAsync then
                    return select(1, r.Body) or r.Body
                end
                -- syn.request({Url=..., Method=...})
                if type(a[1]) == "table" then return r end
                return r.Body
            end
        end)
    end
end

-- 2) Bọc loadstring: nếu script gọi loadstring(http_get(url)) thì trả về chunk rỗng an toàn
local _loadstring = loadstring or load
-- (không ghi đè loadstring để payload chính vẫn chạy được)

-- 3) Diệt GUI nhập key: quét PlayerGui + CoreGui, xoá mọi ScreenGui khớp từ khoá
local KEYWORDS = {
    "key", "keysystem", "key system", "getkey", "get key", "auth",
    "login", "verify", "license", "whitelist", "checkpoint", "linkvertise",
}

local function isKeyGui(gui)
    local n = string.lower(gui.Name or "")
    for _, k in ipairs(KEYWORDS) do
        if string.find(n, k, 1, true) then return true end
    end
    -- dò trong descendants
    for _, d in ipairs(gui:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) then
            local t = string.lower(tostring(d.Text or ""))
            for _, k in ipairs({ "enter key", "nhập key", "get key", "getkey", "key here", "paste key" }) do
                if string.find(t, k, 1, true) then return true end
            end
        end
    end
    return false
end

local function sweep()
    local roots = {}
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    pcall(function()
        local plr = game:GetService("Players").LocalPlayer
        if plr then table.insert(roots, plr:WaitForChild("PlayerGui", 10)) end
    end)
    for _, root in ipairs(roots) do
        if root then
            for _, g in ipairs(root:GetChildren()) do
                if g:IsA("ScreenGui") and isKeyGui(g) then
                    pcall(function() g.Enabled = false end)
                    pcall(function() g:Destroy() end)
                end
            end
        end
    end
end

sweep()
task.spawn(function()
    while task.wait(0.35) do
        pcall(sweep)
    end
end)

-- 4) Chặn lệnh "kick vì key sai"
local ok, oldKick = pcall(function() return game.Players.LocalPlayer.Kick end)
if ok and oldKick then
    pcall(function()
        game.Players.LocalPlayer.Kick = function(self, msg)
            local m = string.lower(tostring(msg or ""))
            if string.find(m, "key") or string.find(m, "license") or string.find(m, "verify") then
                return
            end
            return oldKick(self, msg)
        end
    end)
end

print("[KeyBypass] đã kích hoạt — giờ load loader gốc.")
