# Settings for dmgbuild. release.sh passes the app and background paths.
app = defines["app"]
format = "ULFO"
filesystem = "HFS+"
files = [app]
symlinks = {"Applications": "/Applications"}
background = defines["background"]
window_rect = ((200, 200), (640, 428))
default_view = "icon-view"
icon_size = 112
text_size = 13
icon_locations = {"T3 Browser.app": (180, 210), "Applications": (460, 210)}
show_status_bar = show_tab_view = show_toolbar = show_pathbar = show_sidebar = False
