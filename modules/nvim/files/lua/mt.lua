-- Per-device settings written by "maginthemer config nvim"
local path = vim.fn.expand "~/.config/maginthemer/nvim.lua"
local ok, settings = false, nil
if vim.uv.fs_stat(path) then
  ok, settings = pcall(dofile, path)
end
return ok and settings or {}
