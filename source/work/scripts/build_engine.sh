#!/bin/bash
cd ~/src/godot
OFF="module_openxr_enabled=no module_mobile_vr_enabled=no module_webxr_enabled=no module_camera_enabled=no module_multiplayer_enabled=no module_websocket_enabled=no module_webrtc_enabled=no module_enet_enabled=no module_upnp_enabled=no module_theora_enabled=no module_raycast_enabled=no module_csg_enabled=no module_gridmap_enabled=no"
scons platform=linuxbsd target=editor production=no optimize=speed lto=none debug_symbols=no vulkan=no $OFF linker=mold -j4 > ~/src/editor.log 2>&1 ; echo "editor exit $?" >> ~/src/editor.log
source ~/src/emsdk/emsdk_env.sh >/dev/null 2>&1
scons platform=web target=template_release threads=no lto=none optimize=size debug_symbols=no $OFF -j4 > ~/src/web.log 2>&1 ; echo "web exit $?" >> ~/src/web.log
