-- Readable, two-column keyboard shortcuts reference.
local M = {}

local columns = {
  {
    {
      title = "GENERAL",
      items = {
        { ";", "Entrar en modo comando" },
        { "jk", "Salir del modo inserción" },
        { "Espacio + w", "Guardar archivo" },
        { "Espacio + q", "Cerrar ventana" },
      },
    },
    {
      title = "ARCHIVOS Y BÚSQUEDA",
      items = {
        { "Espacio + e", "Explorador de archivos" },
        { "Espacio + ff", "Buscar archivos" },
        { "Espacio + fg", "Buscar texto" },
        { "Espacio + fr", "Archivos recientes" },
        { "Espacio + fd", "Buscar diagnósticos" },
        { "Espacio + fs", "Símbolos del documento" },
      },
    },
    {
      title = "BUFFERS",
      items = {
        { "Espacio + bn / Shift+l", "Buffer siguiente" },
        { "Espacio + bp / Shift+h", "Buffer anterior" },
        { "Espacio + bd", "Cerrar buffer" },
        { "Espacio + fb", "Elegir buffer" },
      },
    },
    {
      title = "VENTANAS",
      items = {
        { "Ctrl+h / j / k / l", "Cambiar de ventana" },
        { "Ctrl+↑", "Aumentar altura" },
        { "Ctrl+↓", "Reducir altura" },
      },
    },
    {
      title = "EDICIÓN Y COMPLETADO",
      items = {
        { "J / K (visual)", "Mover selección abajo / arriba" },
        { "Ctrl+y", "Aceptar sugerencia" },
        { "Ctrl+n / Ctrl+p", "Siguiente / anterior sugerencia" },
        { "Ctrl+d", "Mostrar / ocultar sugerencias" },
      },
    },
  },
  {
    {
      title = "LSP Y DIAGNÓSTICOS",
      note = "Disponibles en buffers con LSP activo",
      items = {
        { "gd / gD", "Ir a definición / declaración" },
        { "K", "Ver documentación (hover)" },
        { "gl", "Diagnóstico de la línea" },
        { "[d / ]d", "Diagnóstico anterior / siguiente" },
        { "Espacio + ca", "Acción de código" },
        { "Espacio + rn", "Renombrar símbolo" },
        { "Espacio + cf", "Formatear archivo" },
        { "Espacio + ch", "Alternar inlay hints" },
      },
    },
    {
      title = "GIT",
      items = {
        { "]h / [h", "Hunk siguiente / anterior" },
        { "Espacio + gp", "Previsualizar hunk" },
        { "Espacio + gs", "Preparar cambios (stage)" },
        { "Espacio + gr", "Descartar cambios del hunk" },
        { "Espacio + gB", "Ver blame de la línea" },
        { "Espacio + gg", "Abrir Lazygit" },
      },
    },
    {
      title = "TERMINAL",
      items = {
        { "Espacio + tt", "Abrir terminal" },
      },
    },
    {
      title = "ESTA CHULETA",
      items = {
        { "Espacio + ?", "Abrir esta guía" },
        { ":Cheatsheet", "Abrir mediante comando" },
        { "q / Esc", "Cerrar esta ventana" },
      },
    },
  },
}

local function add_hl(buf, group, row, col_start, col_end)
  vim.api.nvim_buf_add_highlight(buf, -1, group, row, col_start, col_end)
end

local function render_column(sections, width)
  local lines, marks = {}, {}
  local key_width = math.max(17, math.floor(width * 0.39))
  local desc_width = math.max(10, width - key_width - 3)

  for _, section in ipairs(sections) do
    table.insert(lines, "  " .. section.title)
    marks[#marks + 1] = { #lines - 1, "Title" }
    table.insert(lines, "  " .. string.rep("─", width - 2))
    marks[#marks + 1] = { #lines - 1, "Comment" }
    if section.note then
      table.insert(lines, "  " .. section.note)
      marks[#marks + 1] = { #lines - 1, "DiagnosticHint" }
    end
    for _, item in ipairs(section.items) do
      local key = item[1]
      local desc = item[2]
      local key_text = "  " .. key
      local desc_text = string.format("%-" .. desc_width .. "s", desc)
      local available = width - key_width - 3
      if #desc_text > available then desc_text = desc_text:sub(1, math.max(1, available - 1)) .. "…" end
      table.insert(lines, string.format("%-" .. (key_width + 2) .. "s  %s", key_text, desc_text))
      marks[#marks + 1] = { #lines - 1, "Normal", #key_text }
      marks[#marks + 1] = { #lines - 1, "Special", 0, #key_text }
    end
    table.insert(lines, "")
  end
  return lines, marks
end

function M.open()
  local editor_width = vim.o.columns
  local width = math.min(112, editor_width - 6)
  if width < 64 then
    vim.notify("Amplía la ventana de Neovim para ver la chuleta cómodamente.", vim.log.levels.WARN)
    return
  end

  local inner_width = math.floor((width - 5) / 2)
  local left_lines, left_marks = render_column(columns[1], inner_width)
  local right_lines, right_marks = render_column(columns[2], inner_width)
  local row_count = math.max(#left_lines, #right_lines)
  local lines = {
    "  ATAJOS DE TECLADO  ·  REFERENCIA RÁPIDA",
    "  Leader = Espacio     Ctrl = Control     Shift = Mayús",
    "",
  }
  local marks = {
    { 0, "Title" },
    { 1, "Comment" },
  }

  for i = 1, row_count do
    local left = left_lines[i] or ""
    local right = right_lines[i] or ""
    table.insert(lines, string.format("%-" .. (inner_width + 2) .. "s  │  %s", left, right))
    for _, mark in ipairs(left_marks) do
      if mark[1] == i - 1 then
        marks[#marks + 1] = { #lines - 1, mark[2], mark[3], mark[4], 0 }
      end
    end
    for _, mark in ipairs(right_marks) do
      if mark[1] == i - 1 then
        local offset = inner_width + 7
        marks[#marks + 1] = { #lines - 1, mark[2], mark[3] and mark[3] + offset or nil, mark[4] and mark[4] + offset or nil, 0 }
      end
    end
  end

  table.insert(lines, "")
  table.insert(lines, "  Pulsa q o Esc para cerrar  ·  Espacio + ? para volver a abrir")
  marks[#marks + 1] = { #lines - 1, "Comment" }

  local height = math.min(#lines, vim.o.lines - 5)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "help"

  for _, mark in ipairs(marks) do
    local row, group, start_col, end_col = mark[1], mark[2], mark[3], mark[4]
    if start_col == nil then
      add_hl(buf, group, row, 0, -1)
    else
      add_hl(buf, group, row, start_col, end_col or -1)
    end
  end

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.max(0, math.floor((editor_width - width) / 2)),
    row = math.max(0, math.floor((vim.o.lines - height) / 2)),
    style = "minimal",
    border = "rounded",
    title = " ✦ Neovim · Chuleta ",
    title_pos = "center",
  })

  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, silent = true })
end

vim.keymap.set("n", "<leader>?", M.open, { desc = "Keyboard shortcuts cheat sheet" })
vim.api.nvim_create_user_command("Cheatsheet", M.open, { desc = "Show keyboard shortcuts" })

return M
