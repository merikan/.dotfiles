local disabled = {
  { "akinsho/bufferline.nvim" },
  { "nvim-mini/mini.ai" }, -- native text objects and treesitter an/in instead
}

for k, plugin in ipairs(disabled) do
  plugin.enabled = false
end

return disabled
