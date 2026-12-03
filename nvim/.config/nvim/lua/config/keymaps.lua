-- Neovim's own keys. A plugin's keys live with its setup in lua/plugins, the moves
-- between windows and tmux's panes in lua/hyprpunk/panes.lua.
--
-- What acts on a selection is for visual mode (x), never v: v takes select mode along,
-- where a snippet's field waits for you to type, and a letter would act instead.

local keyboard = require("hyprpunk.keyboard")
local map = require("hyprpunk.map")

-----------
-- MOVES --
-----------

-- Each key does what the letter of Vim's it replaces did, and nothing when it's the same.
-- Alt + down and up carry the line or the selection along.
keyboard.follow(function(follow_map)
  local moves = {
    { keyboard.left, "h", "Left" },
    { keyboard.down, "j", "Down" },
    { keyboard.up, "k", "Up" },
    { keyboard.right, "l", "Right" },
  }
  for _, spare in ipairs(keyboard.spare) do
    table.insert(moves, { spare[1], spare[2], "What " .. spare[2] .. " did" })
  end
  for _, move in ipairs(moves) do
    if move[1] ~= move[2] then
      follow_map({ "n", "x" }, keyboard.lhs(move[1]), keyboard.lhs(move[2]), move[3])
    end
  end

  local down, up = "<A-" .. keyboard.lhs(keyboard.down) .. ">", "<A-" .. keyboard.lhs(keyboard.up) .. ">"
  follow_map("n", down, "<cmd>execute 'move .+' . v:count1<cr>==", "Move the line down")
  follow_map("n", up, "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", "Move the line up")
  follow_map("i", down, "<esc><cmd>m .+1<cr>==gi", "Move the line down")
  follow_map("i", up, "<esc><cmd>m .-2<cr>==gi", "Move the line up")
  follow_map("x", down, ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv", "Move the selection down")
  follow_map("x", up, ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv", "Move the selection up")
end)

---------------
-- CLIPBOARD --
---------------

-- Yanks go to the system clipboard. d cuts inside Neovim, and the leader's d to the
-- clipboard; changing and the other deletes keep nothing, so they never replace what
-- you copied or cut.
map({ "n", "x" }, "y", '"+y', "Yank")
map("n", "Y", '"+Y', "Yank the line")
map("n", "yy", '"+yy', "Yank the line")
map("n", "<leader>dd", '"+dd', "Cut the line")
map("x", "<leader>d", '"+d', "Cut the selection")

for _, key in ipairs({ "c", "C", "x", "X", "s", "S" }) do
  map({ "n", "x" }, key, '"_' .. key)
end
-- Pasting over a selection doesn't keep the text it replaces either
map("x", "p", "P", "Paste over the selection")

-----------
-- LINES --
-----------

-- Add an empty line and stay in normal mode
map("n", "<leader>o", ":put =''<cr>", "New line below without insert")
map("n", "<leader>O", ":put! =''<cr>", "New line above without insert")

-- Indenting keeps the selection, to indent again
map("x", "<", "<gv")
map("x", ">", ">gv")

-- A comment line, without retyping the comment's marks
map("n", "gco", "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", "Add comment below")
map("n", "gcO", "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>", "Add comment above")

-- Undo stops at each punctuation rather than undoing the whole insert
map("i", ",", ",<c-g>u")
map("i", ".", ".<c-g>u")
map("i", ";", ";<c-g>u")

------------
-- SEARCH --
------------

-- Escape also clears the search highlight and leaves a snippet
map({ "i", "n", "s" }, "<esc>", function()
  vim.cmd("nohlsearch")
  vim.snippet.stop()
  return "<esc>"
end, "Escape and clear the search", { expr = true })

-- n always goes forward and N back, whichever way you searched, and opens the fold
map("n", "n", "'Nn'[v:searchforward].'zv'", "Next search result", { expr = true })
map({ "x", "o" }, "n", "'Nn'[v:searchforward]", "Next search result", { expr = true })
map("n", "N", "'nN'[v:searchforward].'zv'", "Previous search result", { expr = true })
map({ "x", "o" }, "N", "'nN'[v:searchforward]", "Previous search result", { expr = true })

-----------------------
-- FILES AND BUFFERS --
-----------------------

map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", "Save the file")
-- A new file asks for its name, starting from the current file's folder, so it's a file
-- from the start rather than an unnamed buffer; its folders appear when you save
map("n", "<leader>fn", function()
  local folder = vim.bo.buftype == "" and vim.fn.expand("%:h") or ""
  local start = (folder == "" or folder == ".") and "" or folder .. "/"
  vim.ui.input({ prompt = "New file", default = start, completion = "file" }, function(name)
    if name and name ~= "" and not name:match("/$") then
      vim.cmd.edit(vim.fn.fnameescape(name))
    end
  end)
end, "New file")
map("n", "<leader>qq", "<cmd>qa<cr>", "Quit all")

-- Closing a buffer and keeping its window is Snacks' (<leader>bx, <leader>ba)
map("n", "<leader>bb", "<cmd>e #<cr>", "Switch to the other buffer")
map("n", "<leader>bX", "<cmd>bd<cr>", "Close the buffer and its window")

-------------
-- WINDOWS --
-------------

-- The same letters as tmux's splits: v stacks, h sets side by side. The rest of
-- Ctrl+W stays under <leader>w.
map("n", "<leader>wv", "<cmd>split<cr>", "Split top and bottom")
map("n", "<leader>wh", "<cmd>vsplit<cr>", "Split side by side")
map("n", "<leader>wx", "<cmd>close<cr>", "Close the window")
map("n", "<leader>w=", "<C-w>=", "Equal sizes")
-- a closes all the others, as for buffers and tabs; o, Ctrl+W's own, would do it twice
map("n", "<leader>wa", "<cmd>only<cr>", "Close all the others")
map("n", "<leader>wo", "<nop>")

----------
-- TABS --
----------

-- A tab is a layout of its own, with tmux's letters for its windows. A new one starts
-- on the file you're on, rather than an empty buffer that would show up as a file.
map("n", "<leader>tc", "<cmd>tab split<cr>", "New tab")
map("n", "<leader>tn", "<cmd>tabnext<cr>", "Next tab")
map("n", "<leader>tb", "<cmd>tabprevious<cr>", "Previous tab")
map("n", "<leader>tx", "<cmd>tabclose<cr>", "Close the tab")
map("n", "<leader>ta", "<cmd>tabonly<cr>", "Close all the others")

-------------
-- INSPECT --
-------------

map("n", "<leader>ui", vim.show_pos, "Inspect the highlight under the cursor")
map("n", "<leader>uI", function()
  vim.treesitter.inspect_tree()
  vim.api.nvim_input("I")
end, "Inspect the syntax tree")
