-- 基本設定
vim.opt.number = true          -- 行番号を表示
vim.opt.expandtab = true       -- Tabを空白にする
vim.opt.shiftwidth = 2         -- インデント幅
vim.opt.tabstop = 2            -- Tabの表示幅
vim.opt.smartindent = true     -- 次の行を自動で字下げ
vim.opt.ignorecase = true      -- 検索で大文字・小文字を区別しない
vim.opt.smartcase = true       -- 検索語に大文字があれば区別する
vim.opt.hlsearch = true        -- 検索結果を強調表示
vim.opt.termguicolors = true   -- 色表示を有効にする
vim.opt.signcolumn = "yes"     -- 左端の印の列を常に表示

-- Spaceをリーダーキーにする
vim.g.mapleader = " "

-- よく使うキー
vim.keymap.set("n", "<leader>w", "<cmd>w<CR>", { desc = "ファイルを保存" })
vim.keymap.set("n", "<leader>q", "<cmd>q<CR>", { desc = "終了" })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "検索強調を解除" })

-- lazy.nvimを初回起動時に取得する
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if vim.fn.isdirectory(lazypath) == 0 then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- プラグイン一覧
require("lazy").setup({
  {
  "nvim-telescope/telescope.nvim",
  tag = "0.1.8",
  dependencies = { "nvim-lua/plenary.nvim" },
},
  {
    "nvim-lualine/lualine.nvim",
    config = function()
      require("lualine").setup()
    end,
  },
})

-- Telescopeのショートカット
vim.keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<CR>", {
  desc = "ファイルを探す",
})
vim.keymap.set("n", "<leader>fg", "<cmd>Telescope live_grep<CR>", {
  desc = "ファイル内を検索",
})
