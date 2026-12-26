local wezterm = require("wezterm")

if wezterm.target_triple:find("windows", 1, true) then
	return {
		tab_mods = "CTRL",
		clipboard_mods = "SHIFT|CTRL",
		symbol_mods = "LEADER|SHIFT",
		configure = function(config)
			config.default_prog = { "pwsh.exe" }
			config.default_cwd = wezterm.home_dir .. "/workspace"

			wezterm.on("gui-startup", function(cmd)
				local _, _, window = wezterm.mux.spawn_window(cmd or {})
				window:gui_window():maximize()
			end)
		end,
	}
end

return {
	tab_mods = "SUPER",
	clipboard_mods = "SUPER",
	symbol_mods = "LEADER",
}
