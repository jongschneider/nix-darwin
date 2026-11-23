return {
  "smart-splits-nvim/smart-splits.nvim",
  commit = "e96b23e4ce660c95133f0080a6e488b96644ec0c",
  lazy = false,
  dependencies = {
    {
      "adriankarlen/smart-splits-backend-herdr",
      commit = "da1e50ae7bec7a7c2781aaf5a531eff350bdab20",
      main = "smart-splits-backend-herdr",
      opts = {},
    },
    {
      "smart-splits-nvim/backend-tmux",
      commit = "9e9e6aa9b3eb7a8d3896a993611622ac97abff52",
      main = "smart-splits-backend-tmux",
    },
    {
      "rawnly/smart-splits-backend-rex",
      commit = "68f54325975ad47b03a968a3f201081bfadc0ff5",
      main = "smart-splits-backend-rex",
      opts = function()
        local bundled = "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
        return { bin = vim.fn.executable("rex") == 1 and "rex" or bundled }
      end,
    },
  },
  opts = {
    move = { at_edge = "stop" },
    mux = {
      -- Inner mux first; retain tmux support rather than only handling Herdr/Rex.
      backend = { "smart-splits-backend-herdr", "smart-splits-backend-tmux", "smart-splits-backend-rex" },
      warn_if_unusable = false,
    },
  },
}
