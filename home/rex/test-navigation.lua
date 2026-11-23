local bindings, foreground, revision, moves, failure = {}, nil, 1, 0, false
rex = {
  bind = function(key, callback) bindings[key] = callback end,
  block = { call = function() return foreground and { foreground = foreground } or nil end },
  session = {
    view = function() return { revision = revision } end,
    focus_direction = function(args)
      assert(args.wrap == false)
      moves = moves + 1
      if failure then return nil end
      return { revision = revision + (args.direction == "right" and 1 or 0) }
    end,
  },
}
dofile("home/rex/jschneider/navigation.lua")
local ctx = { block_id = "fake" }
for _, name in ipairs({ "nvim", "vim", "herdr", "tmux" }) do
  foreground = { name = name }
  assert(bindings["ctrl+l"](ctx) == false, name .. " must receive the key")
end
assert(moves == 0)
foreground = { name = "editor", argv0 = "/bin/nvim" }
assert(bindings["ctrl+l"](ctx) == false)
foreground = { name = "zsh" }
assert(bindings["ctrl+l"](ctx) == true)
assert(bindings["ctrl+h"](ctx) == false, "outer edge must pass through")
failure = true
assert(bindings["ctrl+l"](ctx) == false, "API failure must pass through")
foreground = nil
assert(bindings["ctrl+l"](ctx) == false)

local mapped, movement = {}, nil
vim.keymap.set = function(_, key, callback) mapped[key] = callback end
package.preload["smart-splits"] = function()
  return setmetatable({}, { __index = function(_, method) return function() movement = method end end })
end
dofile("home/nvim/config/after/plugin/herdr_nav.lua")
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  mapped["<C-" .. key .. ">"]()
  assert(movement == "move_cursor_" .. direction)
end
print("PASS: editor/inner-mux passthrough, shell focus, outer edge, failures, and Neovim dispatch")
