-- One owner for late-loading Ctrl+h/j/k/l mappings; no competing plugin keys.
-- smart-splits routes edge movements to Herdr, tmux, or Rex, in that order.
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set("n", "<C-" .. key .. ">", function()
    require("smart-splits")["move_cursor_" .. direction]()
  end, { silent = true, noremap = true, desc = "Navigate " .. direction .. " (Vim/mux)" })
end
