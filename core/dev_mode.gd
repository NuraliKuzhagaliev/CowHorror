class_name DevMode
extends RefCounted
## Developer mode (docs/DEV_MODE.md): always in a development build, in the released game only when it is started with
## `-- --dev` (tools/release/CowHorror_dev.bat). Nothing of it can be switched on from inside the game or by another
## player.

const OPTION: String = "--dev"

## Host only: nobody of the team dies.
static var no_death: bool = false:
	get:
		return no_death and is_enabled()


static func is_enabled() -> bool:
	return is_on(OS.is_debug_build(), OS.get_cmdline_user_args())


## Asked for by the start option (then the keys are shown on the screen all the time).
static func is_asked_for() -> bool:
	return OS.get_cmdline_user_args().has(OPTION)


static func is_on(is_debug: bool, options: PackedStringArray) -> bool:
	return is_debug or options.has(OPTION)
