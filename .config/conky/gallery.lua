require 'cairo'
require 'cairo_xlib'
require 'imlib2'
require 'cairo_imlib2_helper'

local image_dir = os.getenv("HOME") .. "/.wallpapers/Conky/"
local change_interval = 60          -- segundos entre cambios de imagen
local last_change_time = 0
local current_image_path = nil
local current_w, current_h = 0, 0

local function get_random_image()
    local handle = io.popen('find "' .. image_dir .. '" -maxdepth 1 -type f \\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \\) | shuf -n 1')
    local result = handle:read("*a")
    handle:close()
    return (result:gsub("%s+$", ""))
end

-- Lee solo las dimensiones de la imagen. Se libera aquí mismo, ANTES de
-- llamar a cairo_place_image, para no invalidar los píxeles que esa función
-- todavía necesita.
local function get_image_size(path)
    if path == nil or path == "" then return 0, 0 end
    local img = imlib_load_image(path)
    if img == nil then return 0, 0 end
    imlib_context_set_image(img)
    local w = imlib_image_get_width()
    local h = imlib_image_get_height()
    imlib_free_image()
    return w, h
end

function conky_draw_image()
    if conky_window == nil then return end

    local win_w = conky_window.width
    local win_h = conky_window.height
    if win_w == nil or win_h == nil or win_w <= 0 or win_h <= 0 then return end

    local now = os.time()
    if current_image_path == nil or (now - last_change_time) >= change_interval then
        current_image_path = get_random_image()
        current_w, current_h = get_image_size(current_image_path)
        last_change_time = now
    end

    if current_image_path == nil or current_image_path == "" or current_w == 0 then
        return
    end

    -- En este build de conky, conky_surface() devuelve una superficie obsoleta
    -- cuando Hyprland redimensiona la ventana (la ventana queda en negro).
    -- La superficie xlib se recrea en cada frame y siempre es válida.
    local cs
    if cairo_xlib_surface_create ~= nil and conky_window.display ~= nil then
        cs = cairo_xlib_surface_create(conky_window.display, conky_window.drawable,
                                       conky_window.visual, win_w, win_h)
    else
        cs = conky_surface()
    end
    if cs == nil then return end

    -- Escalar manteniendo la relación de aspecto y centrar la imagen.
    local scale = math.min(win_w / current_w, win_h / current_h)
    local draw_w = current_w * scale
    local draw_h = current_h * scale
    local pos_x = (win_w - draw_w) / 2
    local pos_y = (win_h - draw_h) / 2

    local cr = cairo_create(cs)
    cairo_place_image(current_image_path, cr, pos_x, pos_y, draw_w, draw_h, 1.0)
    cairo_destroy(cr)
    cairo_surface_destroy(cs)
    -- OJO: no llamar a imlib_free_image() aquí. cairo_place_image deja una
    -- superficie cairo apuntando a los píxeles de la imagen hasta que conky
    -- compone el frame; liberarla antes hace que no se vea nada (y genera los
    -- avisos de Imlib2 "imlib_free_image(); ... image being NULL").
end
