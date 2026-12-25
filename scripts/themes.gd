extends RefCounted
## Farben der Welten. "dark_top"/"dark_bottom" ist der Himmel bei düsterer Stimmung (bunt statt grau).

const PALETTES := {
	"wiese": {
		"sky_top": Color("3f9cf0"), "sky_bottom": Color("c4e9ff"),
		"hill_far": Color("94d68c"), "hill_near": Color("62bd5c"),
		"dirt": Color("9a6332"), "dirt_dark": Color("7d4c22"), "edge": Color("6b4019"),
		"top": Color("5cc94a"), "top_light": Color("93e874"),
		"plank": Color("c98b4a"), "plank_dark": Color("8a5526"),
		"bush": Color("3faa45"), "bush_light": Color("6fd36a"),
		"sun": Color(1, 0.93, 0.45), "cloud": Color(1, 1, 1, 1.0), "particles": "",
		"dark_top": Color("2b2f8a"), "dark_bottom": Color("ff8f5e"),
	},
	"schnee": {
		"sky_top": Color("6fa8dc"), "sky_bottom": Color("e6f3ff"),
		"hill_far": Color("dbe9f6"), "hill_near": Color("bcd6ee"),
		"dirt": Color("86a9cf"), "dirt_dark": Color("6d90b8"), "edge": Color("4f6f96"),
		"top": Color("ffffff"), "top_light": Color("ffffff"),
		"plank": Color("b98a5a"), "plank_dark": Color("7d5530"),
		"bush": Color("e9f3fb"), "bush_light": Color("ffffff"),
		"sun": Color(1, 0.97, 0.8), "cloud": Color(1, 1, 1, 1.0), "particles": "snow",
		"dark_top": Color("1d2470"), "dark_bottom": Color("9a86d8"),
	},
	"wolken": {
		"sky_top": Color("6e5ce6"), "sky_bottom": Color("ffc6e6"),
		"hill_far": Color("c9b9ff"), "hill_near": Color("a993f2"),
		"dirt": Color("8f7dd6"), "dirt_dark": Color("7462bd"), "edge": Color("5a4a9a"),
		"top": Color("f3f5ff"), "top_light": Color("ffffff"),
		"plank": Color("ffffff"), "plank_dark": Color("c9cff0"),
		"bush": Color("e6b3ff"), "bush_light": Color("f6dcff"),
		"sun": Color(1, 0.85, 0.75), "cloud": Color(1, 1, 1, 1.0), "particles": "",
		"dark_top": Color("2a1a66"), "dark_bottom": Color("d070b0"),
	},
	"vulkan": {
		"sky_top": Color("2a1033"), "sky_bottom": Color("c4512e"),
		"hill_far": Color("5e2434"), "hill_near": Color("3b1624"),
		"dirt": Color("4b3a45"), "dirt_dark": Color("392b35"), "edge": Color("231a21"),
		"top": Color("6e5662"), "top_light": Color("ff8a3c"),
		"plank": Color("5d4d55"), "plank_dark": Color("2f262b"),
		"bush": Color("6b3b3b"), "bush_light": Color("8f5050"),
		"sun": Color(1, 0.45, 0.25), "cloud": Color(0.55, 0.32, 0.42, 1.0), "particles": "embers",
		"dark_top": Color("1a0626"), "dark_bottom": Color("ff5a1a"),
	},
	"wasser": {
		"sky_top": Color("4cc3ea"), "sky_bottom": Color("0f4a82"),
		"hill_far": Color("1f6a8c"), "hill_near": Color("165270"),
		"dirt": Color("c9a25c"), "dirt_dark": Color("b08a46"), "edge": Color("85652c"),
		"top": Color("f0d48a"), "top_light": Color("fff0b8"),
		"plank": Color("e9826e"), "plank_dark": Color("a8504a"),
		"bush": Color("ff7a8a"), "bush_light": Color("ffb3bc"),
		"sun": Color(1, 1, 0.9, 0.0), "cloud": Color(1, 1, 1, 0.0), "particles": "bubbles",
		"dark_top": Color("12466e"), "dark_bottom": Color("041a33"), "underwater": true,
	},
	"drache": {
		"sky_top": Color("3b1e78"), "sky_bottom": Color("ff9e5e"),
		"hill_far": Color("8a3a8a"), "hill_near": Color("5a2672"),
		"dirt": Color("4f4470"), "dirt_dark": Color("3c3358"), "edge": Color("272040"),
		"top": Color("7a6aa8"), "top_light": Color("c9a8ff"),
		"plank": Color("6a5a7a"), "plank_dark": Color("3a2e48"),
		"bush": Color("6af0ff"), "bush_light": Color("e0ffff"),
		"sun": Color(1, 0.72, 0.42), "cloud": Color(0.95, 0.62, 0.85, 1.0), "particles": "sparks",
		"dark_top": Color("1a0a3a"), "dark_bottom": Color("e8503a"),
	},
	"finale": {
		"sky_top": Color("7a3cff"), "sky_bottom": Color("ffb0e0"),
		"hill_far": Color("ffa8d8"), "hill_near": Color("ff7ac0"),
		"dirt": Color("f0bf7c"), "dirt_dark": Color("d4975a"), "edge": Color("9a5a2a"),
		"top": Color("ff5fa8"), "top_light": Color("ffd0ea"),
		"plank": Color("8a4a2a"), "plank_dark": Color("4e2814"),
		"bush": Color("ff5f9a"), "bush_light": Color("fff0a0"),
		"sun": Color(1, 0.86, 0.6), "cloud": Color(1, 0.92, 0.98, 1.0), "particles": "confetti",
		"dark_top": Color("3a0a6a"), "dark_bottom": Color("ff5fa0"),
	},
}


static func get_palette(theme_name: String) -> Dictionary:
	return PALETTES.get(theme_name, PALETTES["wiese"])
