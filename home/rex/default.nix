{...}: {
  # Own only source files; Rex keeps generated/runtime files in the same directory.
  # No force: back up the existing mutable init.lua before first activation.
  xdg.configFile = {
    "rex/init.lua".source = ./init.lua;
    "rex/jschneider".source = ./jschneider;
  };
}
