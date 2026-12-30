-- 主题菜单的名单与配色，由 theme_switcher.lua 读取。改完重新部署即可。
--
-- 颜色一律写成网页常用的 #RRGGBB；脚本会转换成各前端自己的格式。
-- native：该前端的 yaml 里已有同款配色时，直接用它的名字，不再另外生成。
--   squirrel -> squirrel.yaml / squirrel.custom.yaml 的 preset_color_schemes
--   weasel   -> weasel.yaml / weasel.custom.yaml 的 preset_color_schemes
-- Linux（Fcitx5）没有自带的同款，总是由下面的颜色生成。
--
-- 颜色字段：
--   back / border                     候选框背景、边框
--   text / hl_preedit                 编码区文字、编码区高亮文字
--   cand / label / comment            普通候选的文字、序号、注释
--   hl_back                           选中候选的底色（不写表示不加底色）
--   hl_cand / hl_label / hl_comment   选中候选的文字、序号、注释

return {
    hotkey = "Control+9",
    caption = "【 主题 】",

    -- 菜单第一项「默认」在 Linux 上对应的 Fcitx5 皮肤；没安装时退回 Fcitx5 自带的 default。
    -- macOS / Windows 上的「默认」就是 squirrel / weasel 配置文件里写的配色。
    fcitx5_default = "breeze-translucent-dark-purple",

    themes = {
        {
            id = "solarized_light",
            name = "Solarized 亮色",
            native = { squirrel = "solarized_light" },
            back = "#FBF6E5", border = "#E4DDC8",
            text = "#7C8788", hl_preedit = "#AE8B2C",
            cand = "#005E59", label = "#0764A3", comment = "#475900",
            hl_back = "#EDE8D7", hl_cand = "#CB4239", hl_label = "#C66625", hl_comment = "#C24481",
        },
        {
            id = "solarized_dark",
            name = "Solarized 暗色",
            native = { squirrel = "solarized_dark" },
            back = "#0A2A35", border = "#001F2A",
            text = "#8C9BA1", hl_preedit = "#8D90DA",
            cand = "#FF8973", label = "#F48D47", comment = "#FF8AC3",
            hl_back = "#163540", hl_cand = "#529F98", hl_label = "#4789CC", hl_comment = "#899928",
        },
        {
            id = "roseo_maple",
            name = "玫枫",
            native = { squirrel = "roseo_maple" },
            back = "#F6F4F4", border = "#FFFFFF",
            text = "#938E8E", hl_preedit = "#938E8E",
            cand = "#222222", label = "#AAAAAA", comment = "#61C45A",
            hl_back = "#F9EDED", hl_cand = "#FA114F", hl_label = "#FA114F", hl_comment = "#389CF1",
        },
        {
            id = "calm",
            name = "安静",
            native = { squirrel = "calm" },
            back = "#F4EFEF", border = "#938E8E",
            text = "#938E8E", hl_preedit = "#938E8E",
            cand = "#888888", label = "#938E8E", comment = "#61C45A",
            hl_cand = "#000000", hl_label = "#888888", hl_comment = "#389CF1",
        },
        {
            id = "white_aqua",
            name = "WhiteAqua",
            native = { weasel = "WhiteAqua" },
            back = "#FFFFFF", border = "#D6D6D6",
            text = "#000000", hl_preedit = "#000000",
            cand = "#000000", label = "#808080", comment = "#27CCBB",
            hl_back = "#23AD9B", hl_cand = "#FFFFFF", hl_label = "#FFFFFF", hl_comment = "#FFFFFF",
        },
        {
            id = "nord",
            name = "Nord",
            native = { weasel = "nord" },
            back = "#ECEFF4", border = "#D8DEE9",
            text = "#2E3440", hl_preedit = "#2E3440",
            cand = "#2E3440", label = "#4C566A", comment = "#D08770",
            hl_back = "#8FBCBB", hl_cand = "#2E3440", hl_label = "#4C566A", hl_comment = "#BF616A",
        },
    },
}
