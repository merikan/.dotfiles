-- OmniWM cheat sheet: shows the "Key bindings" section of the OmniWM readme
-- in an overlay. init.lua binds toggle() to a hotkey; Esc or the hotkey again closes it
local M = {}

local cheatSheetFile = os.getenv("HOME") .. "/.config/omniwm/readme.md"
local cheatSheet = nil
local cheatSheetEsc = nil

local function escapeHtml(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Inline markdown: `code`, [text](url) -> text
local function inlineMarkdown(s)
  s = escapeHtml(s)
  s = s:gsub("%[(.-)%]%(.-%)", "%1")
  return (s:gsub("`(.-)`", "<code>%1</code>"))
end

-- Reads the lines between "## Key bindings" and the next "## " heading and turns
-- the readme's simple format (### headings, "- " bullets, paragraphs) into HTML.
-- Text before the first ### heading is left out
local function cheatSheetHtml()
  local file = io.open(cheatSheetFile, "r")
  if not file then
    return nil
  end
  local html, inSection, inList = {}, false, false
  for line in file:lines() do
    if line:match("^## ") then
      if inSection then break end
      inSection = line == "## Key bindings"
    elseif inSection then
      local isItem = line:match("^%- ")
      if inList and not isItem then
        html[#html + 1] = "</ul>"
        inList = false
      end
      if line:match("^### ") then
        html[#html + 1] = "<h2>" .. inlineMarkdown(line:sub(5)) .. "</h2>"
      elseif isItem then
        if not inList then
          html[#html + 1] = "<ul>"
          inList = true
        end
        html[#html + 1] = "<li>" .. inlineMarkdown(line:sub(3)) .. "</li>"
      elseif line ~= "" and #html > 0 then -- skip the intro before the first ###
        html[#html + 1] = "<p>" .. inlineMarkdown(line) .. "</p>"
      end
    end
  end
  file:close()
  if inList then
    html[#html + 1] = "</ul>"
  end
  if #html == 0 then
    return nil
  end
  -- Gruvbox dark, same colors as the OmniWM border and bar
  return [[<html><head><style>
    body { background: #282828; color: #ebdbb2; font: 14px -apple-system, sans-serif; margin: 20px 24px; }
    header { display: flex; justify-content: space-between; align-items: baseline; margin: 0 0 12px; }
    h1 { color: #fe8019; font-size: 18px; margin: 0; }
    .hint { color: #a89984; font-size: 12px; }
    main { columns: 2; column-gap: 32px; }
    h2 { color: #fabd2f; font-size: 14px; margin: 14px 0 6px; break-after: avoid; }
    ul { margin: 0; padding-left: 16px; }
    li { margin: 3px 0; break-inside: avoid; }
    p { color: #a89984; margin: 6px 0; }
    code { color: #fe8019; font: 13px ui-monospace, monospace; }
    </style></head><body><header><h1>OmniWM key bindings</h1><span class="hint"><code>Opt ?</code> or <code>Esc</code> to close</span></header><main>]] .. table.concat(html, "\n") .. "</main></body></html>"
end

local function hideCheatSheet()
  if cheatSheet then
    cheatSheet:delete()
    cheatSheet = nil
  end
  if cheatSheetEsc then
    cheatSheetEsc:delete()
    cheatSheetEsc = nil
  end
end

function M.toggle()
  if cheatSheet then
    hideCheatSheet()
    return
  end
  local html = cheatSheetHtml()
  if not html then
    hs.alert.show("No Key bindings section in " .. cheatSheetFile)
    return
  end
  local screen = hs.mouse.getCurrentScreen():frame()
  local w, h = math.min(900, screen.w * 0.8), math.min(700, screen.h * 0.8)
  cheatSheet = hs.webview.new({ x = screen.x + (screen.w - w) / 2, y = screen.y + (screen.h - h) / 2, w = w, h = h })
    :windowStyle({ "borderless" })
    :transparent(true) -- no white flash before the page's own background draws
    :level(hs.drawing.windowLevels.modalPanel)
    :shadow(true)
    :html(html)
    :show()
  cheatSheetEsc = hs.hotkey.bind({}, "escape", hideCheatSheet)
end

return M
