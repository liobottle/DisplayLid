# SPDX-License-Identifier: GPL-3.0-only
format = "UDZO"
size = "32M"
filesystem = "HFS+"
files = ["build/DisplayLid.app"]
symlinks = {"Applications": "/Applications"}
icon_locations = {"DisplayLid.app": (163, 183), "Applications": (477, 183)}
window_rect = ((160, 140), (640, 350))
default_view = "icon-view"
background = "build/background.png"
icon = "build/DisplayLid.app/Contents/Resources/DisplayLid.icns"
icon_size = 108
text_size = 14
show_toolbar = False
show_status_bar = False
show_pathbar = False
show_sidebar = False
