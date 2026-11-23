-- Rex owns shell navigation; editors and inner multiplexers receive their keys.
local passthrough = {
  vi = true, vim = true, nvim = true, view = true, vimdiff = true, nvimdiff = true,
  herdr = true, tmux = true,
}

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function(ctx)
    local process = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
    local foreground = process and process.foreground
    -- Unknown foreground state must not steal an editor's key.
    if not foreground then return false end
    for _, name in ipairs({ foreground.name or "", (foreground.argv0 or ""):match("[^/]*$") or "" }) do
      if passthrough[name:lower()] then return false end
    end
    local before = rex.session.view({})
    if not before then return false end
    local after = rex.session.focus_direction({ direction = direction, wrap = false })
    return after ~= nil and after.revision ~= before.revision
  end)
end
