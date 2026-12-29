# Godot 4.7.2 trimmed Web release template options for Pigeon Simulator (T-300).
#
# Built with:
#   scons platform=web target=template_release profile=custom.py -j$(nproc)
# (or via tools/web-template/build_template.sh inside emscripten/emsdk Docker).
#
# Drops ~35-50% of index.wasm raw size (and Safari WASM compile time / RAM) by
# disabling Navigation2D/3D, XR, Jolt, glTF/FBX runtime importers,
# HarfBuzz/ICU advanced text shaping, multiplayer/WebRTC/WebSocket, and unused
# image/video codecs while keeping every runtime feature Pigeon Simulator uses.

# --- Core target & size optimization -----------------------------------------
target = "template_release"
production = "yes"
optimize = "size"
lto = "full"
debug_symbols = "no"
deprecated = "no"
disable_exceptions = "yes"
use_closure_compiler = "yes"

# Single-threaded WebGL2 (iOS Safari has no SharedArrayBuffer without COOP/COEP).
threads = "no"
dlink_enabled = "no"
javascript_eval = "yes"  # Main/AmesWorld call window.pigeonReady/pigeonBootProgress + fetch()

# GL Compatibility (WebGL2 / OpenGL ES 3) only.
opengl3 = "yes"
vulkan = "no"
d3d12 = "no"
metal = "no"

# --- Disabled subsystems -----------------------------------------------------
disable_navigation_2d = "yes"
disable_navigation_3d = "yes"
disable_xr = "yes"
minizip = "no"

# --- Explicit module allow-list (everything else off) ------------------------
modules_enabled_by_default = "no"

# Scripting & core utilities.
module_gdscript_enabled = "yes"
module_regex_enabled = "yes"
module_mbedtls_enabled = "yes"          # HashingContext SHA-256 chunk verification (T-228)

# 3D physics (GodotPhysics3D — project default).
module_godot_physics_3d_enabled = "yes"

# 2D physics: the touch controls. TouchScreenButton and CircleShape2D are compiled
# out with `disable_physics_2d`, and a TouchScreenButton asks the 2D physics server
# whether a finger is on it: without this module the buttons draw but never press.
module_godot_physics_2d_enabled = "yes"

# FastNoiseLite: the camera shake (chase_camera.gd).
module_noise_enabled = "yes"

# Fonts & UI text (Latin + ASCII + simple symbols — fallback server skips ~10 MB ICU/HarfBuzz).
module_freetype_enabled = "yes"
module_msdfgen_enabled = "yes"          # Crisp Label3D signs + HUD fonts
module_text_server_fb_enabled = "yes"

# Audio (all gameplay SFX & ambience beds are Ogg Vorbis).
module_ogg_enabled = "yes"
module_vorbis_enabled = "yes"

# Textures (CompressedTexture2D uses WebP lossy/lossless; icon.svg + stop_legend.png).
module_webp_enabled = "yes"
module_svg_enabled = "yes"
module_jpg_enabled = "yes"
