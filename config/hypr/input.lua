-- Kukui laptop input overrides for the original Omarchy/Hyprland desktop.
-- Load this file after Omarchy's defaults, or merge these settings into
-- ~/.config/hypr/input.lua. Change kb_layout to your installed layout.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input

hl.config({
  input = {
    kb_layout = "de",
    repeat_rate = 40,
    repeat_delay = 250,
    sensitivity = 0.0,
    accel_profile = "flat",
    touchpad = {
      natural_scroll = true,
      clickfinger_behavior = true,
      scroll_factor = 0.4,
      disable_while_typing = false,
      tap_and_drag = false,
    },
  },
})
