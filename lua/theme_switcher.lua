-- 主题菜单：按快捷键弹出主题列表，像切换方案一样切换皮肤。
-- 用法：在方案的 engine/processors 最前面加一行  - lua_processor@*theme_switcher
-- 名单、配色和快捷键在 lua/theme_palettes.lua。
--
-- Rime 内核不管皮肤，所以按前端分别处理：
--   Fcitx5   生成皮肤文件，改 classicui.conf 的 Theme，通知 Fcitx5 重载（不用重新部署）
--   鼠须管   把配色写进 theme_local.yaml，触发重新部署
--   小狼毫   同上
-- theme_local.yaml 只属于本机，不入库；由 squirrel.yaml / weasel.yaml 的 __patch 引用。

local conf = require("theme_palettes")

local M = {}

local LOCAL_FILE = "theme_local.yaml"
local FCITX_PREFIX = "rime-"

-- ---------------------------------------------------------------- 文件与命令

local function read_file(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

local function write_file(path, text)
    local f = io.open(path, "wb")
    if not f then return false end
    local ok = f:write(text)
    f:close()
    return ok and true or false
end

local function sh_quote(s)
    return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function env_dir(name, fallback)
    local dir = os.getenv(name)
    if dir and dir ~= "" then return dir end
    return (os.getenv("HOME") or "") .. fallback
end

local function frontend()
    local name = rime_api.get_distribution_code_name()
    if name == "Squirrel" then return "squirrel" end
    if name == "Weasel" then return "weasel" end
    if name == "fcitx-rime" then return "fcitx5" end
    return nil
end

-- ---------------------------------------------------------------- 鼠须管 / 小狼毫

-- #RRGGBB -> 0xBBGGRR（两个前端的默认颜色顺序）
local function bgr(hex)
    local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
    return "0x" .. b .. g .. r
end

local function local_paths()
    local paths = { rime_api.get_user_data_dir() .. "/" .. LOCAL_FILE }
    -- Windows 的 io.open 不认 UTF-8 路径，用户名是中文时改用环境变量里的路径
    local appdata = os.getenv("APPDATA")
    if appdata then paths[2] = appdata .. "\\Rime\\" .. LOCAL_FILE end
    return paths
end

local function read_local()
    for _, path in ipairs(local_paths()) do
        local s = read_file(path)
        if s then return s end
    end
    return ""
end

local function write_local(text)
    for _, path in ipairs(local_paths()) do
        if write_file(path, text) then return true end
    end
    return false
end

local function scheme_yaml(theme, id)
    local lines = {}
    local function add(key, color)
        lines[#lines + 1] = "    " .. key .. ": " .. bgr(color)
    end
    add("back_color", theme.back)
    add("border_color", theme.border)
    add("text_color", theme.text)
    add("hilited_text_color", theme.hl_preedit)
    add("hilited_back_color", theme.back)
    add("candidate_text_color", theme.cand)
    add("label_color", theme.label)
    add("comment_text_color", theme.comment)
    add("hilited_candidate_back_color", theme.hl_back or theme.back)
    add("hilited_candidate_text_color", theme.hl_cand)
    add("hilited_label_color", theme.hl_label)           -- 小狼毫
    add("hilited_candidate_label_color", theme.hl_label) -- 鼠须管
    add("hilited_comment_text_color", theme.hl_comment)
    return '  "preset_color_schemes/' .. id .. '":\n'
        .. '    name: "' .. theme.name .. '"\n'
        .. table.concat(lines, "\n") .. "\n"
end

local function local_yaml(fe, theme)
    local head = "# 由 lua/theme_switcher.lua 自动生成，只属于本机，不要提交。\n"
    if not theme then return head .. "current: default\n" end
    local native = theme.native and theme.native[fe]
    local id = native or ("menu_" .. theme.id)
    local out = head .. "current: " .. theme.id .. "\n" .. fe .. ":\n"
    if not native then out = out .. scheme_yaml(theme, id) end
    -- 亮暗两个都写，选定后不再随系统深色模式变化；选「默认」恢复
    return out .. '  "style/color_scheme": ' .. id .. "\n"
        .. '  "style/color_scheme_dark": ' .. id .. "\n"
end

local function redeploy(fe)
    if fe == "squirrel" then
        os.execute("'/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel' --reload >/dev/null 2>&1 &")
    else
        -- shared_data_dir 是 <安装目录>\data，部署程序在上一级
        local root = rime_api.get_shared_data_dir():gsub("[/\\]+$", ""):gsub("[/\\][^/\\]+$", "")
        os.execute('start "" "' .. root:gsub("/", "\\") .. '\\WeaselDeployer.exe" /deploy')
    end
end

-- ---------------------------------------------------------------- Fcitx5

local function config_file()
    return env_dir("XDG_CONFIG_HOME", "/.config") .. "/fcitx5/conf/classicui.conf"
end

local function themes_dir()
    return env_dir("XDG_DATA_HOME", "/.local/share") .. "/fcitx5/themes"
end

local function svg(size, body)
    return string.format('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>\n',
        size, size, body)
end

local function rounded_svg(size, radius, fill, stroke)
    local inset = stroke and 0.5 or 0
    local side = size - 2 * inset
    return svg(size, string.format('<rect x="%g" y="%g" width="%g" height="%g" rx="%d" fill="%s"%s/>',
        inset, inset, side, side, radius, fill, stroke and (' stroke="' .. stroke .. '"') or ""))
end

local function arrow_svg(points, color)
    return svg(16, '<polyline points="' .. points .. '" fill="none" stroke="' .. color
        .. '" stroke-width="1.5"/>')
end

local function section(name, ...)
    return "[" .. name .. "]\n" .. table.concat({ ... }, "\n") .. "\n\n"
end

local function margin(name, n)
    return section(name, "Left=" .. n, "Right=" .. n, "Top=" .. n, "Bottom=" .. n)
end

local function fcitx_theme_conf(theme)
    return table.concat({
        "# 由 Rime 的 lua/theme_switcher.lua 自动生成\n",
        section("Metadata", "Name=Rime " .. theme.id, "Name[zh_CN]=Rime " .. theme.name,
            "Version=1", "Author=shareurRime", "ScaleWithDPI=True"),
        section("InputPanel",
            "NormalColor=" .. theme.cand,
            "HighlightCandidateColor=" .. theme.hl_cand,
            "CandidateLabelColor=" .. theme.label,
            "HighlightCandidateLabelColor=" .. theme.hl_label,
            "CandidateCommentColor=" .. theme.comment,
            "HighlightCandidateCommentColor=" .. theme.hl_comment,
            "HighlightColor=" .. theme.hl_preedit,
            "HighlightBackgroundColor=" .. theme.back,
            'PageButtonAlignment="Last Candidate"'),
        margin("InputPanel/TextMargin", 6),
        margin("InputPanel/ContentMargin", 4),
        section("InputPanel/Background", "Image=panel.svg"),
        margin("InputPanel/Background/Margin", 8),
        section("InputPanel/Highlight", "Image=highlight.svg"),
        margin("InputPanel/Highlight/Margin", 6),
        section("InputPanel/PrevPage", "Image=prev.svg"),
        margin("InputPanel/PrevPage/ClickMargin", 4),
        section("InputPanel/NextPage", "Image=next.svg"),
        margin("InputPanel/NextPage/ClickMargin", 4),
        section("Menu", "NormalColor=" .. theme.cand, "HighlightCandidateColor=" .. theme.hl_cand),
        section("Menu/Background", "Image=panel.svg"),
        margin("Menu/Background/Margin", 8),
        margin("Menu/ContentMargin", 4),
        section("Menu/Highlight", "Image=highlight.svg"),
        margin("Menu/Highlight/Margin", 6),
        section("Menu/Separator", "Color=" .. theme.border),
        section("Menu/CheckBox", "Image=radio.svg"),
        section("Menu/SubMenu", "Image=next.svg"),
        margin("Menu/TextMargin", 6),
    })
end

local function write_fcitx_theme(theme)
    local dir = themes_dir() .. "/" .. FCITX_PREFIX .. theme.id
    os.execute("mkdir -p " .. sh_quote(dir))
    local files = {
        ["panel.svg"] = rounded_svg(32, 7, theme.back, theme.border),
        ["highlight.svg"] = rounded_svg(24, 5, theme.hl_back or theme.back),
        ["prev.svg"] = arrow_svg("10,4 6,8 10,12", theme.label),
        ["next.svg"] = arrow_svg("6,4 10,8 6,12", theme.label),
        ["radio.svg"] = svg(16, '<circle cx="8" cy="8" r="3" fill="' .. theme.hl_cand .. '"/>'),
        ["theme.conf"] = fcitx_theme_conf(theme),
    }
    for name, text in pairs(files) do
        if not write_file(dir .. "/" .. name, text) then return false end
    end
    return true
end

local function fcitx_default()
    local name = conf.fcitx5_default
    for _, dir in ipairs({ themes_dir(), "/usr/share/fcitx5/themes" }) do
        if read_file(dir .. "/" .. name .. "/theme.conf") then return name end
    end
    return "default"
end

local function apply_fcitx(theme)
    if theme and not write_fcitx_theme(theme) then return false end
    local name = theme and (FCITX_PREFIX .. theme.id) or fcitx_default()
    local text = read_file(config_file()) or ""
    if text ~= "" and text:sub(-1) ~= "\n" then text = text .. "\n" end
    local lines, found = {}, false
    for line in text:gmatch("(.-)\n") do
        local is_theme = line:match("^Theme=") ~= nil
        found = found or is_theme
        lines[#lines + 1] = is_theme and ("Theme=" .. name) or line
    end
    if not found then table.insert(lines, 1, "Theme=" .. name) end
    if not write_file(config_file(), table.concat(lines, "\n") .. "\n") then return false end
    -- 必须放后台：Fcitx5 此刻正在处理这次按键，等它回应会互相卡住
    os.execute("busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1"
        .. " ReloadAddonConfig s classicui >/dev/null 2>&1 &")
    return true
end

-- ---------------------------------------------------------------- 当前主题与切换

local function current_id(fe)
    if fe == "fcitx5" then
        local name = ("\n" .. (read_file(config_file()) or "")):match("\nTheme=([^\r\n]*)") or ""
        if name:sub(1, #FCITX_PREFIX) ~= FCITX_PREFIX then return "default" end
        return name:sub(#FCITX_PREFIX + 1)
    end
    return read_local():match("\ncurrent: ([%w_]+)") or "default"
end

-- index 是菜单序号：0 为「默认」，其余对应 conf.themes
local function apply(fe, index)
    local theme = conf.themes[index]
    local ok
    if fe == "fcitx5" then
        ok = apply_fcitx(theme)
    else
        ok = write_local(local_yaml(fe, theme))
        if ok then redeploy(fe) end
    end
    if not ok then log.error("theme_switcher: 无法写入主题配置") end
end

-- ---------------------------------------------------------------- 菜单

local function menu_segment(fe)
    local current = current_id(fe)
    local selected = 0
    for i, theme in ipairs(conf.themes) do
        if theme.id == current then selected = i end
    end
    local seg = Segment(0, 0)
    seg.menu = Menu()
    seg.menu:add_translation(Translation(function()
        yield(Candidate("theme", 0, 0, "默认", selected == 0 and "✓" or ""))
        for i, theme in ipairs(conf.themes) do
            yield(Candidate("theme", 0, 0, theme.name, selected == i and "✓" or ""))
        end
    end))
    seg.menu:prepare(#conf.themes + 1)
    seg.prompt = conf.caption
    seg.selected_index = selected
    return seg
end

local function open_segment(context)
    local composition = context.composition
    if composition:empty() then return nil end
    local seg = composition:back()
    if seg.prompt == conf.caption then return seg end
    return nil
end

local STEP = {
    Down = 1, Right = 1, Tab = 1,
    Up = -1, Left = -1, ["Shift+Tab"] = -1, ["Shift+ISO_Left_Tab"] = -1,
}
-- librime 里 Page_Down / Page_Up 的名字是 Next / Prior
local PAGE = {
    Next = 1, Page_Down = 1, equal = 1,
    Prior = -1, Page_Up = -1, minus = -1,
}
local CONFIRM = { space = true, Return = true, KP_Enter = true }
local CLOSE = { Escape = true, BackSpace = true }

function M.init(env)
    env.fe = frontend()
    if not env.fe then return end
    local notifier = env.engine.context.select_notifier
    -- 鼠标点选时，引擎默认会把候选文字（主题名）上屏。
    -- 组 0 先于引擎执行：记下选了什么，并清空菜单，让引擎没有文字可上屏。
    env.before_select = notifier:connect(function(ctx)
        local seg = open_segment(ctx)
        if not seg then return end
        env.picked = seg.selected_index
        seg.menu = Menu()
        seg.selected_index = 0
    end, 0)
    -- 不分组的在引擎之后执行：收起菜单，再切换
    env.after_select = notifier:connect(function(ctx)
        local picked = env.picked
        if not picked then return end
        env.picked = nil
        if ctx:is_composing() then ctx:clear() end
        apply(env.fe, picked)
    end)
end

function M.fini(env)
    if env.before_select then env.before_select:disconnect() end
    if env.after_select then env.after_select:disconnect() end
end

-- 返回值：0 交还给应用，1 已处理，2 交给后面的处理器
function M.func(key, env)
    if not env.fe then return 2 end
    local context = env.engine.context
    local seg = open_segment(context)
    local repr = key:repr()

    if not seg then
        if key:release() or repr ~= conf.hotkey then return 2 end
        context:clear()
        context.composition:push_back(menu_segment(env.fe))
        return 1
    end

    -- 松键和单独的修饰键还给应用，避免应用以为 Ctrl 一直按着
    if key:release() or repr:match("Control_[LR]$") or repr:match("Shift_[LR]$")
        or repr:match("Alt_[LR]$") or repr:match("Super_[LR]$") then
        return 0
    end

    local count = #conf.themes + 1
    local index = seg.selected_index
    local size = env.engine.schema.page_size
    local page_start = index // size * size

    if repr == conf.hotkey then
        seg.selected_index = (index + 1) % count
    elseif STEP[repr] then
        seg.selected_index = (index + STEP[repr]) % count
    elseif PAGE[repr] then
        local target = page_start + PAGE[repr] * size
        if target >= 0 and target < count then seg.selected_index = target end
    elseif CONFIRM[repr] then
        context:clear()
        apply(env.fe, index)
    elseif CLOSE[repr] then
        context:clear()
    else
        local digit = tonumber(repr:match("^(%d)$") or repr:match("^KP_(%d)$"))
        if not digit then
            -- 其他按键：收起菜单，按正常输入处理
            context:clear()
            return 2
        end
        local offset = (digit + 9) % 10
        local target = page_start + offset
        if offset < size and target < count then
            context:clear()
            apply(env.fe, target)
        end
    end
    return 1
end

return M
