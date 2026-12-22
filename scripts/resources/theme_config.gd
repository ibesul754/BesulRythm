class_name ThemeConfig
extends Resource

@export_group("Paper")
@export var background: Color = Color("fff0ce")
@export var paper: Color = Color("fffdf2")
@export var ink: Color = Color("1f1d24")
@export var primary: Color = Color("ff5143")
@export var secondary: Color = Color("39c6ad")
@export var accent: Color = Color("ffce47")
@export var blush: Color = Color("ff9d92")
@export var sky_detail: Color = Color("ffe2aa")
@export var leaf: Color = Color("137c74")
@export var wood: Color = Color("f6aa58")
@export var wood_shadow: Color = Color("c05d3a")
@export var perfect: Color = Color("ffce47")
@export var good: Color = Color("39c6ad")
@export var miss: Color = Color("ff6255")
@export var borderline: Color = Color("ffa26f")
@export_group("Art")
@export var font: Font
@export var background_texture: Texture2D
@export var midground: Texture2D
@export var foreground: Texture2D
@export var logo: Texture2D
@export var mortar: Texture2D
@export var mallet: Texture2D
@export var sparkle: Texture2D
@export_group("Motion")
@export_range(0, 2) var beat_pulse: float = 1.0
@export var beat_punch: float = 0.0
@export_range(0, 2) var camera_shake: float = 1.0
@export var windup_beats: float = 0.72
@export var recovery_sec: float = 0.29
@export var hitstop_sec: float = 0.038
@export var feedback_sec: float = 0.42
@export var energy_combo: int = 8
@export var camera_recovery_sec: float = 0.143
@export var cue_burst_sec: float = 0.32
@export var beat_spacing: float = 145.0
@export var accent_every: int = 4
@export_group("Interface")
@export var buttons: Dictionary[String, Texture2D] = {}
@export var feedback: Dictionary[String, Texture2D] = {}
@export var cue_token: Texture2D
@export var hit_token: Texture2D
@export var panel: Texture2D
@export var call_text: String = "Listen!"
@export var hold_text: String = "Hold!"
@export var charging_text: String = "Hold..."
@export var release_text: String = "Release!"
@export var release_lead_beats: float = 0.5
@export var reply_text: String = "Your turn!"
@export var finish_text: String = "Finish!"
@export var props: Dictionary[String, Texture2D] = {}
