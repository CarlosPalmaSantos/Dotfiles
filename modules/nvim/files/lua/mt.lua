-- Per-device settings written by "maginconfig config nvim"
local path = vim.fn.expand "~/.config/maginconfig/nvim.lua"
local ok, settings = false, nil
if vim.uv.fs_stat(path) then
  ok, settings = pcall(dofile, path)
end
return ok and settings or {}
