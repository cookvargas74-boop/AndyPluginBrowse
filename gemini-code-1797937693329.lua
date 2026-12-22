--[[
  Andy Plugin Browser 2.0 (Final Edition)
  Windows / REAPER 7.x / ReaImGui 0.10+
]]

local SCRIPT_NAME = "Andy Plugin Browser"
local VERSION = "2.0"
local EXT_SECTION = "AndyPluginBrowser"
local FAVORITES_KEY = "favorites"
local COLLECTIONS_KEY = "collections"
local RECENTS_KEY = "recents"
local LANG_KEY = "language"
local MAX_RECENTS = 25

if not reaper.ImGui_GetBuiltinPath or not reaper.ImGui_CreateContext then
  reaper.MB(
    "ReaImGui not found / No se encuentra ReaImGui.\nInstall it from ReaPack (ReaTeam Extensions) and restart REAPER.",
    SCRIPT_NAME, 0
  )
  return
end

local imgui_path = reaper.ImGui_GetBuiltinPath() .. "/imgui.lua"
local ok, ImGui = pcall(function()
  return dofile(imgui_path)("0.10")
end)

if not ok or not ImGui then
  reaper.MB(
    "Could not load ReaImGui 0.10 API / No se pudo cargar la API de ReaImGui 0.10.\nUpdate ReaImGui from ReaPack.",
    SCRIPT_NAME, 0
  )
  return
end

local ctx = ImGui.CreateContext(SCRIPT_NAME, ImGui.ConfigFlags_DockingEnable)
local font = ImGui.CreateFont("sans-serif", 14)
ImGui.Attach(ctx, font)

-- ============================================================
-- IDIOMA / LANGUAGE SYSTEM (ES / EN)
-- ============================================================
local lang = reaper.GetExtState(EXT_SECTION, LANG_KEY)
if lang ~= "es" and lang ~= "en" then lang = "es" end

local I18N = {
  es = {
    refresh = "↻ Actualizar",
    search_hint = "Buscar por nombre o fabricante...",
    type_all = "Todos",
    type_inst = "Instrumentos",
    type_fx = "Efectos",
    vendor_prefix = "Fabricante: ",
    vendor_unknown = "Sin fabricante identificado",
    results = "%d resultados",
    insert_btn = "INSERTAR EN PISTA SELECCIONADA",
    drop_drag = "Arrastra un plugin a cualquier pista o suéltalo aquí",
    drop_only = "Suelta aquí un plugin para insertarlo",
    new_col_hint = "Nueva colección...",
    create = "Crear",
    add_fx = "Añadir FX",
    col_active = "Colección activa: ",
    col_choose = "Elegir colección activa",
    badge_inst = "INST",
    badge_fx = "FX",
    st_ready = "Sistema listo: %d plugins detectados.",
    st_updated = "Base actualizada: %d plugins detectados.",
    st_no_track = "No hay ninguna pista seleccionada en REAPER.",
    st_bad_track = "No se pudo identificar una pista de destino válida.",
    st_inserted = "Insertado: %s → %s",
    st_selected_track = "pista seleccionada",
    st_insert_fail = "REAPER no pudo insertar: %s",
    st_select_first = "Selecciona primero un plugin de la lista.",
    st_col_created = "Colección creada.",
    st_col_empty = "Escribe un nombre para la colección.",
    st_col_none = "Crea o elige una colección primero.",
    st_col_added = "Añadido a %s",
    st_drag_miss = "No se detectó una pista bajo el cursor.",
    cat_labels = {
      ["Todos"] = "Todos",
      ["Recientes"] = "Recientes",
      ["Favoritos"] = "Favoritos",
      ["EQ"] = "EQ",
      ["Compresores"] = "Compresores",
      ["Reverbs"] = "Reverbs",
      ["Delays"] = "Delays",
      ["Saturación"] = "Saturación",
      ["Instrumentos"] = "Instrumentos",
      ["Otros"] = "Otros",
    },
  },
  en = {
    refresh = "↻ Refresh",
    search_hint = "Search by name or manufacturer...",
    type_all = "All",
    type_inst = "Instruments",
    type_fx = "Effects",
    vendor_prefix = "Vendor: ",
    vendor_unknown = "Unknown manufacturer",
    results = "%d results",
    insert_btn = "INSERT ON SELECTED TRACK",
    drop_drag = "Drag a plugin onto any track or drop it here",
    drop_only = "Drop a plugin here to insert it",
    new_col_hint = "New collection...",
    create = "Create",
    add_fx = "Add FX",
    col_active = "Active collection: ",
    col_choose = "Choose active collection",
    badge_inst = "INST",
    badge_fx = "FX",
    st_ready = "System ready: %d plugins detected.",
    st_updated = "Database refreshed: %d plugins detected.",
    st_no_track = "No track is selected in REAPER.",
    st_bad_track = "Could not identify a valid target track.",
    st_inserted = "Inserted: %s → %s",
    st_selected_track = "selected track",
    st_insert_fail = "REAPER could not insert: %s",
    st_select_first = "Select a plugin from the list first.",
    st_col_created = "Collection created.",
    st_col_empty = "Enter a name for the collection.",
    st_col_none = "Create or select a collection first.",
    st_col_added = "Added to %s",
    st_drag_miss = "No track detected under the cursor.",
    cat_labels = {
      ["Todos"] = "All",
      ["Recientes"] = "Recent",
      ["Favoritos"] = "Favorites",
      ["EQ"] = "EQ",
      ["Compresores"] = "Compressors",
      ["Reverbs"] = "Reverbs",
      ["Delays"] = "Delays",
      ["Saturación"] = "Saturation",
      ["Instrumentos"] = "Instruments",
      ["Otros"] = "Other",
    },
  },
}

local function tr(key)
  return (I18N[lang] and I18N[lang][key]) or I18N.es[key] or key
end

local function tr_cat(cat_id)
  return (I18N[lang] and I18N[lang].cat_labels[cat_id]) or cat_id
end

local function save_language()
  reaper.SetExtState(EXT_SECTION, LANG_KEY, lang, true)
end

-- ============================================================
-- FUTURISTIC THEME (RGBA 0xRRGGBBAA)
-- ============================================================
local THEME = {
  bg_window        = 0x090D16FF,
  bg_panel         = 0x0F1626FF,
  bg_input         = 0x151F33FF,
  bg_hover         = 0x1C2B47FF,
  bg_active        = 0x243A61FF,
  border           = 0x1E3A5FFF,
  text             = 0xE2F1FFFF,
  text_muted       = 0x6E8BAAFF,
  neon_cyan        = 0x00E5FFFF,
  neon_cyan_h      = 0x4DF0FFFF,
  neon_cyan_a      = 0x00B8D4FF,
  neon_cyan_bg     = 0x00E5FF22,
  inst_badge       = 0xC084FCFF,
  inst_bg          = 0xA855F72B,
  fx_badge         = 0x2DD4BFFF,
  fx_bg            = 0x14B8A62B,
  star_on          = 0xFBBF24FF,
  dark_text        = 0x061018FF,
}

local function push_theme()
  local styles = {
    {ImGui.Col_WindowBg,             THEME.bg_window},
    {ImGui.Col_ChildBg,              THEME.bg_panel},
    {ImGui.Col_PopupBg,              THEME.bg_panel},
    {ImGui.Col_Border,               THEME.border},
    {ImGui.Col_Text,                 THEME.text},
    {ImGui.Col_TextDisabled,         THEME.text_muted},
    {ImGui.Col_FrameBg,              THEME.bg_input},
    {ImGui.Col_FrameBgHovered,       THEME.bg_hover},
    {ImGui.Col_FrameBgActive,        THEME.bg_active},
    {ImGui.Col_TitleBg,              THEME.bg_window},
    {ImGui.Col_TitleBgActive,        THEME.bg_panel},
    {ImGui.Col_TitleBgCollapsed,     THEME.bg_window},
    {ImGui.Col_Button,               THEME.bg_input},
    {ImGui.Col_ButtonHovered,        THEME.bg_hover},
    {ImGui.Col_ButtonActive,         THEME.bg_active},
    {ImGui.Col_Header,               THEME.neon_cyan_bg},
    {ImGui.Col_HeaderHovered,        THEME.bg_hover},
    {ImGui.Col_HeaderActive,         THEME.neon_cyan_a},
    {ImGui.Col_Separator,            THEME.border},
    {ImGui.Col_ScrollbarBg,          THEME.bg_panel},
    {ImGui.Col_ScrollbarGrab,        THEME.bg_active},
    {ImGui.Col_ScrollbarGrabHovered, THEME.neon_cyan_a},
    {ImGui.Col_ScrollbarGrabActive,  THEME.neon_cyan},
  }
  for _, s in ipairs(styles) do
    ImGui.PushStyleColor(ctx, s[1], s[2])
  end

  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowRounding, 8)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_ChildRounding, 6)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, 4)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_PopupRounding, 6)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_GrabRounding, 4)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowPadding, 14, 14)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 10, 6)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_ItemSpacing, 8, 8)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_WindowBorderSize, 1)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_ChildBorderSize, 1)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameBorderSize, 1)
  return #styles, 11
end

local function pop_theme(colors, vars)
  ImGui.PopStyleVar(ctx, vars)
  ImGui.PopStyleColor(ctx, colors)
end

local function cyber_chip(label, active, w)
  if active then
    ImGui.PushStyleColor(ctx, ImGui.Col_Button, THEME.neon_cyan)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, THEME.neon_cyan_h)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, THEME.neon_cyan_a)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, THEME.dark_text)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, THEME.neon_cyan)
  else
    ImGui.PushStyleColor(ctx, ImGui.Col_Button, THEME.bg_input)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, THEME.bg_hover)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, THEME.bg_active)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, THEME.text_muted)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, THEME.border)
  end
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, 4)
  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FramePadding, 10, 4)
  local clicked = ImGui.Button(ctx, label, w or 0, 0)
  ImGui.PopStyleVar(ctx, 2)
  ImGui.PopStyleColor(ctx, 5)
  return clicked
end

-- ============================================================
-- STATE
-- ============================================================
local search = ""
local plugin_type = "Todos"
local category = "Todos"
local selected_index = 0
local status = ""
local favorites = {}
local recents = {}
local collections = {}
local collection_names = {}
local selected_collection = ""
local new_collection_name = ""
local manufacturer_filter = "Todos"
local manufacturer_names = {"Todos"}
local plugins = {}
local open = true

local external_drag = nil
local drag_started = false
local drag_target_track = nil
local drag_start_x, drag_start_y = 0, 0
local get_mouse_position =
  type(reaper.GetMousePosition) == "function" and reaper.GetMousePosition or
  (type(reaper.JS_Mouse_GetPosition) == "function" and reaper.JS_Mouse_GetPosition or nil)

local drag_api_available =
  get_mouse_position ~= nil and
  type(reaper.JS_Mouse_GetState) == "function" and
  type(reaper.GetTrackFromPoint) == "function"

local plugin_types = {
  {id = "Todos", label_key = "type_all"},
  {id = "Instrumentos", label_key = "type_inst"},
  {id = "Efectos", label_key = "type_fx"},
}

local categories = {
  "Todos", "Recientes", "Favoritos", "EQ", "Compresores", "Reverbs",
  "Delays", "Saturación", "Instrumentos", "Otros"
}

-- ============================================================
-- PERSISTENCE
-- ============================================================
local function load_favorites()
  favorites = {}
  local raw = reaper.GetExtState(EXT_SECTION, FAVORITES_KEY)
  if raw == "" then return end
  for line in raw:gmatch("[^\r\n]+") do
    favorites[line] = true
  end
end

local function save_favorites()
  local values = {}
  for name, enabled in pairs(favorites) do
    if enabled then values[#values + 1] = name end
  end
  table.sort(values)
  reaper.SetExtState(EXT_SECTION, FAVORITES_KEY, table.concat(values, "\n"), true)
end

local function load_recents()
  recents = {}
  local raw = reaper.GetExtState(EXT_SECTION, RECENTS_KEY)
  if raw == "" then return end
  local seen = {}
  for line in raw:gmatch("[^\r\n]+") do
    if line ~= "" and not seen[line] then
      seen[line] = true
      recents[#recents + 1] = line
      if #recents >= MAX_RECENTS then break end
    end
  end
end

local function save_recents()
  reaper.SetExtState(EXT_SECTION, RECENTS_KEY, table.concat(recents, "\n"), true)
end

local function record_recent(plugin_name)
  if not plugin_name or plugin_name == "" then return end
  local updated = {plugin_name}
  for _, name in ipairs(recents) do
    if name ~= plugin_name and #updated < MAX_RECENTS then
      updated[#updated + 1] = name
    end
  end
  recents = updated
  save_recents()
end

local function get_recent_rank(plugin_name)
  for i, name in ipairs(recents) do
    if name == plugin_name then return i end
  end
  return nil
end

local function load_collections()
  collections, collection_names = {}, {}
  local raw = reaper.GetExtState(EXT_SECTION, COLLECTIONS_KEY)
  for line in raw:gmatch("[^\r\n]+") do
    local collection, plugin_name = line:match("^(.-)\t(.*)$")
    if collection and plugin_name then
      collections[collection] = collections[collection] or {}
      collections[collection][plugin_name] = true
    end
  end
  for name in pairs(collections) do
    collection_names[#collection_names + 1] = name
  end
  table.sort(collection_names)
end

local function save_collections()
  local lines = {}
  for collection, members in pairs(collections) do
    for plugin_name, enabled in pairs(members) do
      if enabled then
        lines[#lines + 1] = collection .. "\t" .. plugin_name
      end
    end
  end
  table.sort(lines)
  reaper.SetExtState(EXT_SECTION, COLLECTIONS_KEY, table.concat(lines, "\n"), true)
end

local function get_manufacturer(name)
  local vendor = name:match("%(([^()]*)%)%s*$")
  if vendor and vendor ~= "" then return vendor end
  return "Unknown"
end

local function add_collection(name)
  name = (name or ""):match("^%s*(.-)%s*$")
  if name == "" then return false end
  if not collections[name] then
    collections[name] = {}
    collection_names[#collection_names + 1] = name
    table.sort(collection_names)
  end
  selected_collection = name
  save_collections()
  return true
end

-- ============================================================
-- SCAN & CLASSIFICATION
-- ============================================================
local function classify(name)
  local s = name:lower()
  if s:find("instrument") or s:find("synth") or s:find("sampler")
      or s:find("piano") or s:find("kontakt") or s:find("serum")
      or s:find("vital") or s:find("drum") then
    return "Instrumentos"
  elseif s:find("equalizer") or s:find("equaliser") or s:find("%beq%f[%W]")
      or s:find("pro%-q") or s:find("nova") then
    return "EQ"
  elseif s:find("compress") or s:find("limiter") or s:find("1176")
      or s:find("la%-2") or s:find("comp") then
    return "Compresores"
  elseif s:find("reverb") or s:find("verb") or s:find("room") then
    return "Reverbs"
  elseif s:find("delay") or s:find("echo") then
    return "Delays"
  elseif s:find("satur") or s:find("distort") or s:find("clip")
      or s:find("tape") or s:find("decapitator") then
    return "Saturación"
  end
  return "Otros"
end

local function detect_kind(name, ident)
  local id = (ident or ""):lower()
  local n = (name or ""):lower()
  if id:find("^vsti:") or id:find("^clapi:") or id:find("^aui:") or id:find("^dxi:")
      or id:find("i:") or n:find("%(vsti%)") or n:find("%(clapi%)") then
    return "Instrumentos"
  end
  if classify(name) == "Instrumentos" then
    return "Instrumentos"
  end
  return "Efectos"
end

local function scan_plugins()
  plugins = {}
  local i = 0
  while true do
    local rv, name, ident = reaper.EnumInstalledFX(i)
    if not rv then break end
    if name and name ~= "" then
      local safe_ident = (ident and ident ~= "") and ident or name
      plugins[#plugins + 1] = {
        name = name,
        ident = safe_ident,
        kind = detect_kind(name, safe_ident),
        category = classify(name),
        manufacturer = get_manufacturer(name),
      }
    end
    i = i + 1
    if i > 10000 then break end
  end
  table.sort(plugins, function(a, b)
    return a.name:lower() < b.name:lower()
  end)
  local seen, vendors = {}, {"Todos"}
  for _, plugin in ipairs(plugins) do
    if not seen[plugin.manufacturer] then
      seen[plugin.manufacturer] = true
      vendors[#vendors + 1] = plugin.manufacturer
    end
  end
  table.sort(vendors, function(a, b)
    if a == "Todos" then return true end
    if b == "Todos" then return false end
    return a:lower() < b:lower()
  end)
  manufacturer_names = vendors
end

-- ============================================================
-- TRACK INSERTION
-- ============================================================
local function get_selected_track()
  local track = reaper.GetSelectedTrack(0, 0)
  if not track then
    status = tr("st_no_track")
    return nil
  end
  return track
end

local function insert_plugin_on_track(plugin, track)
  if not track or not reaper.ValidatePtr2(0, track, "MediaTrack*") then
    status = tr("st_bad_track")
    return
  end

  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)
  local fx_index = reaper.TrackFX_AddByName(track, plugin.ident, false, 1)
  reaper.PreventUIRefresh(-1)
  if fx_index and fx_index >= 0 then
    reaper.TrackList_AdjustWindows(false)
    reaper.UpdateArrange()
    record_recent(plugin.name)
    local _, track_name = reaper.GetTrackName(track, "")
    status = string.format(tr("st_inserted"), plugin.name, track_name or tr("st_selected_track"))
  else
    status = string.format(tr("st_insert_fail"), plugin.name)
  end
  reaper.Undo_EndBlock("Insert plugin: " .. plugin.name, -1)
end

local function insert_plugin(plugin)
  local track = get_selected_track()
  if track then insert_plugin_on_track(plugin, track) end
end

local function find_plugin_by_name(name)
  for _, plugin in ipairs(plugins) do
    if plugin.name == name then return plugin end
  end
  return nil
end

-- ============================================================
-- FILTERING
-- ============================================================
local function matches(plugin)
  local q = search:lower()
  local text_match = q == ""
    or plugin.name:lower():find(q, 1, true) ~= nil
    or plugin.manufacturer:lower():find(q, 1, true) ~= nil

  local kind_match = plugin_type == "Todos" or plugin.kind == plugin_type

  local category_match =
    category == "Todos" or
    (category == "Recientes" and get_recent_rank(plugin.name) ~= nil) or
    (category == "Favoritos" and favorites[plugin.name]) or
    (category:sub(1, 11) == "Colección: " and
      collections[category:sub(12)] and collections[category:sub(12)][plugin.name]) or
    plugin.category == category

  local vendor_match = manufacturer_filter == "Todos" or
    plugin.manufacturer == manufacturer_filter

  return text_match and kind_match and category_match and vendor_match
end

local function get_visible_plugins()
  local list = {}
  for i, plugin in ipairs(plugins) do
    if matches(plugin) then
      list[#list + 1] = {plugin = plugin, index = i}
    end
  end
  if category == "Recientes" then
    table.sort(list, function(a, b)
      local ra = get_recent_rank(a.plugin.name) or 999999
      local rb = get_recent_rank(b.plugin.name) or 999999
      if ra ~= rb then return ra < rb end
      return a.plugin.name:lower() < b.plugin.name:lower()
    end)
  end
  return list
end

-- ============================================================
-- UI DRAWING
-- ============================================================
local function draw_plugin_row(plugin, index)
  ImGui.PushID(ctx, index)
  local is_selected = selected_index == index
  local avail_w = ImGui.GetContentRegionAvail(ctx)
  local star_w = 28

  local is_inst = plugin.kind == "Instrumentos"
  local badge_text = is_inst and tr("badge_inst") or tr("badge_fx")
  local badge_col = is_inst and THEME.inst_badge or THEME.fx_badge
  local badge_bg = is_inst and THEME.inst_bg or THEME.fx_bg

  ImGui.PushStyleVar(ctx, ImGui.StyleVar_FrameRounding, 3)
  ImGui.PushStyleColor(ctx, ImGui.Col_Button, badge_bg)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, badge_bg)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, badge_bg)
  ImGui.PushStyleColor(ctx, ImGui.Col_Border, badge_col)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, badge_col)
  ImGui.SmallButton(ctx, badge_text)
  ImGui.PopStyleColor(ctx, 5)
  ImGui.PopStyleVar(ctx, 1)

  ImGui.SameLine(ctx, 0, 8)
  if ImGui.Selectable(ctx, plugin.name, is_selected, ImGui.SelectableFlags_AllowDoubleClick, avail_w - star_w - 54, 22) then
    selected_index = index
    if ImGui.IsMouseDoubleClicked(ctx, 0) then
      insert_plugin(plugin)
    end
  end

  if ImGui.BeginDragDropSource(ctx) then
    ImGui.SetDragDropPayload(ctx, "PLUGIN_BROWSER_FX", plugin.name)
    ImGui.Text(ctx, plugin.name)
    if drag_api_available and not external_drag then
      external_drag = plugin.name
      drag_started = true
      drag_target_track = nil
      drag_start_x, drag_start_y = get_mouse_position()
    end
    ImGui.EndDragDropSource(ctx)
  end

  ImGui.SameLine(ctx, avail_w - star_w)
  local is_fav = favorites[plugin.name]
  ImGui.PushStyleColor(ctx, ImGui.Col_Button, 0x00000000)
  ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, THEME.bg_hover)
  ImGui.PushStyleColor(ctx, ImGui.Col_Border, 0x00000000)
  ImGui.PushStyleColor(ctx, ImGui.Col_Text, is_fav and THEME.star_on or THEME.text_muted)
  if ImGui.SmallButton(ctx, is_fav and "★" or "☆") then
    favorites[plugin.name] = not is_fav and true or nil
    save_favorites()
  end
  ImGui.PopStyleColor(ctx, 4)

  ImGui.PopID(ctx)
end

local function draw_ui()
  local pushed_colors, pushed_vars = push_theme()
  ImGui.SetNextWindowSize(ctx, 460, 730, ImGui.Cond_FirstUseEver)

  local visible
  visible, open = ImGui.Begin(ctx, SCRIPT_NAME .. "  //  v" .. VERSION, open)
  if visible then
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, THEME.neon_cyan)
    ImGui.Text(ctx, "ANDY PLUGIN BROWSER")
    ImGui.PopStyleColor(ctx, 1)
    ImGui.SameLine(ctx, 0, 6)
    ImGui.TextDisabled(ctx, "v" .. VERSION)

    local right_w = 165
    ImGui.SameLine(ctx, ImGui.GetWindowWidth(ctx) - right_w - 14)
    if cyber_chip("ES", lang == "es", 34) then
      lang = "es"
      save_language()
    end
    ImGui.SameLine(ctx, 0, 4)
    if cyber_chip("EN", lang == "en", 34) then
      lang = "en"
      save_language()
    end
    ImGui.SameLine(ctx, 0, 6)
    if ImGui.SmallButton(ctx, tr("refresh")) then
      scan_plugins()
      status = string.format(tr("st_updated"), #plugins)
    end

    ImGui.Separator(ctx)

    ImGui.SetNextItemWidth(ctx, -1)
    local _
    _, search = ImGui.InputTextWithHint(ctx, "##search", tr("search_hint"), search)

    local avail_w = ImGui.GetContentRegionAvail(ctx)
    local seg_w = (avail_w - 16) / 3
    for i, t in ipairs(plugin_types) do
      if i > 1 then ImGui.SameLine(ctx, 0, 8) end
      if cyber_chip(tr(t.label_key), plugin_type == t.id, seg_w) then
        plugin_type = t.id
      end
    end

    local vendor_display = (manufacturer_filter == "Todos") and tr("type_all") or
      (manufacturer_filter == "Unknown" and tr("vendor_unknown") or manufacturer_filter)
    ImGui.SetNextItemWidth(ctx, -1)
    if ImGui.BeginCombo(ctx, "##manufacturer", tr("vendor_prefix") .. vendor_display) then
      for _, vendor in ipairs(manufacturer_names) do
        local label = (vendor == "Todos") and tr("type_all") or
          (vendor == "Unknown" and tr("vendor_unknown") or vendor)
        if ImGui.Selectable(ctx, label, manufacturer_filter == vendor) then
          manufacturer_filter = vendor
        end
      end
      ImGui.EndCombo(ctx)
    end

    local line_w = 0
    local max_w = ImGui.GetContentRegionAvail(ctx)
    for i, cat_id in ipairs(categories) do
      local label = tr_cat(cat_id)
      local est_w = #label * 7.5 + 24
      if i > 1 and (line_w + est_w < max_w) then
        ImGui.SameLine(ctx, 0, 6)
        line_w = line_w + est_w + 6
      else
        line_w = est_w
      end
      if cyber_chip(label, category == cat_id) then
        category = cat_id
      end
    end

    for _, collection_name in ipairs(collection_names) do
      local key = "Colección: " .. collection_name
      local est_w = #collection_name * 7.5 + 24
      if line_w + est_w < max_w then
        ImGui.SameLine(ctx, 0, 6)
        line_w = line_w + est_w + 6
      else
        line_w = est_w
      end
      if cyber_chip(collection_name, category == key) then
        category = key
      end
    end

    local visible_plugins = get_visible_plugins()
    ImGui.TextDisabled(ctx, string.format(tr("results"), #visible_plugins))

    ImGui.BeginChild(ctx, "plugin_list", 0, -172, ImGui.ChildFlags_Borders)
    for _, entry in ipairs(visible_plugins) do
      draw_plugin_row(entry.plugin, entry.index)
    end
    ImGui.EndChild(ctx)

    ImGui.PushStyleColor(ctx, ImGui.Col_Button, THEME.neon_cyan)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, THEME.neon_cyan_h)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive, THEME.neon_cyan_a)
    ImGui.PushStyleColor(ctx, ImGui.Col_Border, THEME.neon_cyan)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, THEME.dark_text)
    if ImGui.Button(ctx, tr("insert_btn"), -1, 32) then
      local plugin = plugins[selected_index]
      if plugin then insert_plugin(plugin)
      else status = tr("st_select_first") end
    end
    ImGui.PopStyleColor(ctx, 5)

    ImGui.PushStyleColor(ctx, ImGui.Col_Button, THEME.bg_panel)
    ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, THEME.bg_hover)
    ImGui.PushStyleColor(ctx, ImGui.Col_Text, THEME.text_muted)
    ImGui.Button(ctx, drag_api_available and tr("drop_drag") or tr("drop_only"), -1, 30)
    ImGui.PopStyleColor(ctx, 3)
    if ImGui.BeginDragDropTarget(ctx) then
      local accepted, payload = ImGui.AcceptDragDropPayload(ctx, "PLUGIN_BROWSER_FX")
      if accepted then
        local plugin = find_plugin_by_name(payload)
        if plugin then insert_plugin(plugin) end
      end
      ImGui.EndDragDropTarget(ctx)
    end

    ImGui.Separator(ctx)
    ImGui.SetNextItemWidth(ctx, ImGui.GetContentRegionAvail(ctx) - 165)
    _, new_collection_name = ImGui.InputTextWithHint(
      ctx, "##new_collection", tr("new_col_hint"), new_collection_name)
    ImGui.SameLine(ctx, 0, 6)
    if ImGui.Button(ctx, tr("create"), 60, 0) then
      if add_collection(new_collection_name) then
        new_collection_name = ""
        status = tr("st_col_created")
      else
        status = tr("st_col_empty")
      end
    end
    ImGui.SameLine(ctx, 0, 6)
    if ImGui.Button(ctx, tr("add_fx"), 88, 0) then
      if selected_index <= 0 or not plugins[selected_index] then
        status = tr("st_select_first")
      elseif selected_collection == "" then
        status = tr("st_col_none")
      else
        collections[selected_collection] = collections[selected_collection] or {}
        collections[selected_collection][plugins[selected_index].name] = true
        save_collections()
        status = string.format(tr("st_col_added"), selected_collection)
      end
    end

    if #collection_names > 0 then
      ImGui.SetNextItemWidth(ctx, -1)
      local combo_label = selected_collection ~= ""
        and (tr("col_active") .. selected_collection)
        or tr("col_choose")
      if ImGui.BeginCombo(ctx, "##active_collection", combo_label) then
        for _, cname in ipairs(collection_names) do
          if ImGui.Selectable(ctx, cname, selected_collection == cname) then
            selected_collection = cname
          end
        end
        ImGui.EndCombo(ctx)
      end
    end

    ImGui.TextDisabled(ctx, status)
    ImGui.End(ctx)
  end

  pop_theme(pushed_colors, pushed_vars)
end

-- ============================================================
-- INIT & LOOP
-- ============================================================
load_favorites()
load_recents()
load_collections()
scan_plugins()
status = string.format(tr("st_ready"), #plugins)

local function poll_external_drag()
  if not external_drag or not drag_api_available then return end

  local mx, my = get_mouse_position()
  local mouse_state = reaper.JS_Mouse_GetState(1)

  if mouse_state ~= 0 then
    local dx, dy = mx - drag_start_x, my - drag_start_y
    if (dx * dx + dy * dy) >= 25 then
      drag_started = true
    end
    local track = reaper.GetTrackFromPoint(mx, my)
    if track then drag_target_track = track end
    return
  end

  if drag_started then
    local track = reaper.GetTrackFromPoint(mx, my) or drag_target_track
    local plugin = find_plugin_by_name(external_drag)
    if track and plugin and reaper.ValidatePtr2(0, track, "MediaTrack*") then
      insert_plugin_on_track(plugin, track)
    else
      status = tr("st_drag_miss")
    end
  end

  external_drag = nil
  drag_started = false
  drag_target_track = nil
end

local function loop()
  if not open then return end
  draw_ui()
  poll_external_drag()
  reaper.defer(loop)
end

reaper.atexit(function()
  save_language()
  save_favorites()
  save_recents()
  save_collections()
end)
reaper.defer(loop)