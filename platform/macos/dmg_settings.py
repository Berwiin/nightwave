# Nastaveni okna DMG pro dmgbuild (spousti scripts/make_dmg.sh z korene projektu).
application = defines['app']
files = [application]
symlinks = {'Applications': '/Applications'}
icon = application + '/Contents/Resources/AppIcon.icns'
background = 'build/dmg.tiff'
format = 'UDZO'
window_rect = ((240, 180), (640, 428))
default_view = 'icon-view'
show_toolbar = show_status_bar = show_tab_view = show_pathbar = show_sidebar = False
icon_size = 112
text_size = 13
icon_locations = {'Nightwave.app': (160, 225), 'Applications': (480, 225)}
