# Rounded pill tabs with a gap between them. Loaded by "tab_bar_style custom" in kitty.conf.
# Active tab: accent fill. Others: soft surface. Shows the tab number and title.
from kitty.fast_data_types import Screen
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb, draw_title
from kitty.utils import color_as_int

LEFT, RIGHT = "", ""   # rounded caps (Nerd Font powerline glyphs)


def draw_tab(draw_data: DrawData, screen: Screen, tab: TabBarData, before: int,
             max_title_length: int, index: int, is_last: bool, extra_data: ExtraData) -> int:
    bar_bg = as_rgb(color_as_int(draw_data.default_bg))
    if tab.is_active:
        fg, bg = draw_data.active_fg, draw_data.active_bg
    else:
        fg, bg = draw_data.inactive_fg, draw_data.inactive_bg
    fg, bg = as_rgb(color_as_int(fg)), as_rgb(color_as_int(bg))

    # left cap
    screen.cursor.fg, screen.cursor.bg = bg, bar_bg
    screen.draw(LEFT)
    # title
    screen.cursor.fg, screen.cursor.bg = fg, bg
    screen.cursor.bold = tab.is_active
    screen.draw(" ")
    draw_title(draw_data, screen, tab, index, max_title_length)
    screen.draw(" ")
    screen.cursor.bold = False
    # right cap + gap
    screen.cursor.fg, screen.cursor.bg = bg, bar_bg
    screen.draw(RIGHT)
    screen.cursor.fg = 0
    if not is_last:
        screen.draw(" ")
    return screen.cursor.x
