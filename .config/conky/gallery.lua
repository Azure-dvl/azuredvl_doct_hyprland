require 'cairo'
-- 1. Cargar los bindings de Imlib2 (esencial para imlib_load_image)
require 'imlib2'
-- 2. Cargar el helper que usa Imlib2 para leer JPG/JPEG y dibujar con Cairo
require 'cairo_imlib2_helper'

local image_dir = os.getenv("HOME") .. "/.wallpapers/Conky/"
local change_interval = 60
local last_change_time = 0
local current_image_path = nil

local function get_random_image()
    -- El filtro 'find' ya incluye .jpg y .jpeg
    local handle = io.popen('find "' .. image_dir .. '" -maxdepth 1 -type f \\( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \\) | shuf -n 1')
    local result = handle:read("*a")
    handle:close()
    return result:gsub("%s+$", "")
end

function conky_draw_image()
    if conky_window == nil then return end

    local now = os.time()
    if current_image_path == nil or (now - last_change_time) >= change_interval then
        current_image_path = get_random_image()
        last_change_time = now
    end

    if current_image_path == nil or current_image_path == "" then
        return
    end

    local cs = conky_surface()
    if cs == nil then return end
    local cr = cairo_create(cs)

    -- Ahora imlib_load_image existe gracias a require 'imlib2'
    local image = imlib_load_image(current_image_path)
    if image == nil then
        cairo_destroy(cr)
        return
    end

    imlib_context_set_image(image)
    local w_img = imlib_image_get_width()
    local h_img = imlib_image_get_height()

    -- Calcular la escala manteniendo la relación de aspecto
    local scale = math.min(conky_window.width / w_img, conky_window.height / h_img)
    local draw_w = w_img * scale
    local draw_h = h_img * scale

    -- Renderizar con cairo_place_image (soporta JPG/JPEG)
    cairo_place_image(current_image_path, cr, 0, 0, draw_w, draw_h, 1.0)

    -- Limpieza
    imlib_free_image()
    cairo_destroy(cr)
end