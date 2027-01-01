require 'cairo'
require 'cairo_xlib'
function conky_clock()
  if conky_window == nil then return end
  local cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable, conky_window.visual, conky_window.width, conky_window.height)
  local cr = cairo_create(cs)
  local cx, cy, r = 130, 95, 80
  local t = os.date('*t')
  local sec = t.sec
  local min = t.min + sec / 60
  local hour = (t.hour % 12) + min / 60
  cairo_set_source_rgba(cr, 0.45, 0.65, 0.9, 1)
  cairo_set_line_width(cr, 3)
  cairo_arc(cr, cx, cy, r, 0, 2 * math.pi)
  cairo_stroke(cr)
  for i = 0, 59 do
    local a = i * math.pi / 30
    local len = (i % 5 == 0) and 10 or 5
    cairo_set_source_rgba(cr, 0.7, 0.8, 0.95, 1)
    cairo_set_line_width(cr, (i % 5 == 0) and 3 or 1)
    cairo_move_to(cr, cx + (r - len) * math.sin(a), cy - (r - len) * math.cos(a))
    cairo_line_to(cr, cx + r * math.sin(a), cy - r * math.cos(a))
    cairo_stroke(cr)
  end
  cairo_select_font_face(cr, 'DejaVu Sans', CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_BOLD)
  cairo_set_font_size(cr, 17)
  for i = 1, 12 do
    local a = i * math.pi / 6
    local txt = tostring(i)
    local ext = cairo_text_extents_t:create()
    cairo_text_extents(cr, txt, ext)
    cairo_set_source_rgba(cr, 1, 0.65, 0.2, 1)
    cairo_move_to(cr, cx + (r - 22) * math.sin(a) - ext.width / 2, cy - (r - 22) * math.cos(a) + ext.height / 2)
    cairo_show_text(cr, txt)
  end
  local function hand(angle, len, width, red, green, blue)
    cairo_set_source_rgba(cr, red, green, blue, 1)
    cairo_set_line_width(cr, width)
    cairo_set_line_cap(cr, CAIRO_LINE_CAP_ROUND)
    cairo_move_to(cr, cx, cy)
    cairo_line_to(cr, cx + len * math.sin(angle), cy - len * math.cos(angle))
    cairo_stroke(cr)
  end
  hand(hour * math.pi / 6, r * 0.5, 8, 0.3, 0.6, 1)
  hand(min * math.pi / 30, r * 0.78, 6, 0.2, 0.85, 0.8)
  hand(sec * math.pi / 30, r * 0.88, 3, 1, 0.4, 0.2)
  cairo_set_source_rgba(cr, 1, 1, 1, 1)
  cairo_arc(cr, cx, cy, 6, 0, 2 * math.pi)
  cairo_fill(cr)
  local date = os.date('%d-%m-%Y')
  cairo_set_font_size(cr, 14)
  local ext = cairo_text_extents_t:create()
  cairo_text_extents(cr, date, ext)
  cairo_set_source_rgba(cr, 0, 0, 0, 0.8)
  cairo_rectangle(cr, cx - ext.width / 2 - 4, cy + 28, ext.width + 8, 20)
  cairo_fill(cr)
  cairo_set_source_rgba(cr, 1, 0.65, 0.2, 1)
  cairo_move_to(cr, cx - ext.width / 2, cy + 43)
  cairo_show_text(cr, date)
  cairo_destroy(cr)
  cairo_surface_destroy(cs)
end
