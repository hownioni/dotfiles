-- Notes vault helpers (e.g. ~/Documents/Politics).
--
-- A vault is a folder with both `.marksman.toml` and `_pandoc/`. Notes there
-- start with "# Title" and link to each other with marksman file-stem wiki
-- links, `[[stem|label]]`, so file stems must stay unique across the vault.
--
-- Marksman can't rename files (no willRenameFiles), so renaming/moving is done
-- here as one LSP WorkspaceEdit: TextEdits for every `[[old…` link plus a
-- RenameFile op. The apply_workspace_edit wrapper in migu.plugins.lsp tells
-- marksman about the rename, so its index doesn't go stale.
local M = {}

local skip_dirs = { [".stversions"] = true, [".stfolder"] = true, [".git"] = true, ["_pandoc"] = true, ["_out"] = true }

---@param path string file or directory
---@return string? root
function M.root(path)
    local root = vim.fs.root(path, ".marksman.toml")
    if root and vim.fn.isdirectory(root .. "/_pandoc") == 1 then
        return root
    end
end

---@param root string
---@return string[] absolute paths of every note in the vault
function M.notes(root)
    local out = {}
    for name, type in
        vim.fs.dir(root, {
            depth = 10,
            skip = function(dir)
                return not skip_dirs[vim.fs.basename(dir)]
            end,
        })
    do
        if type == "file" and name:match("%.md$") then
            table.insert(out, root .. "/" .. name)
        end
    end
    table.sort(out)
    return out
end

---@param path string
---@return string? title first "# " heading after the front matter
function M.title(path)
    local n, in_fm = 0, false
    for line in io.lines(path) do
        n = n + 1
        if n == 1 and line == "---" then
            in_fm = true
        elseif in_fm then
            in_fm = not (line == "---" or line == "...")
        else
            local t = line:match("^# (.+)")
            if t then
                return vim.trim(t)
            end
        end
        if n > 60 then
            break
        end
    end
end

---@param stem string
---@return string id Johnny.Decimal prefix ("101.01" from "101.01_20261122"), or ""
local function jd_id(stem)
    return stem:match("^([%d.]+)_") or stem:match("^([%d.]+)$") or ""
end

--- Telescope picker over the vault: "ID  Title".
---@param root? string
function M.find(root)
    root = root or M.root(vim.api.nvim_buf_get_name(0)) or M.root(vim.uv.cwd())
    if not root then
        return vim.notify("notas: not inside a notes vault (.marksman.toml + _pandoc/)", vim.log.levels.WARN)
    end
    local pickers = require("telescope.pickers")
    local finders = require("telescope.finders")
    local conf = require("telescope.config").values
    local entries = {}
    for _, path in ipairs(M.notes(root)) do
        local stem = vim.fn.fnamemodify(path, ":t:r")
        local id = jd_id(stem)
        local title = M.title(path) or stem
        if id ~= "" and vim.startswith(title, id .. " ") then
            title = title:sub(#id + 2)
        end
        -- minutes share titles: show the date from the file name (101.01_20261122 → 2026-11-22)
        local y, m, d = stem:match("_(%d%d%d%d)(%d%d)(%d%d)")
        if y and not title:find(y, 1, true) then
            title = string.format("%s  (%s-%s-%s)", title, y, m, d)
        end
        local rel = path:sub(#root + 2)
        table.insert(entries, {
            value = path,
            path = path,
            display = string.format("%-8s %s", id, title),
            ordinal = table.concat({ id, title, rel }, " "),
        })
    end
    pickers
        .new({}, {
            prompt_title = "Notas",
            finder = finders.new_table({
                results = entries,
                entry_maker = function(e)
                    return e
                end,
            }),
            sorter = conf.generic_sorter({}),
            previewer = conf.file_previewer({}),
        })
        :find()
end

--- Notes that link to the current one: LSP references on its "# Title".
function M.backlinks()
    local lines = vim.api.nvim_buf_get_lines(0, 0, math.min(60, vim.api.nvim_buf_line_count(0)), false)
    local in_fm = lines[1] == "---"
    for i, line in ipairs(lines) do
        if in_fm and i > 1 and (line == "---" or line == "...") then
            in_fm = false
        elseif not in_fm and line:match("^# ") then
            local view = vim.fn.winsaveview()
            vim.api.nvim_win_set_cursor(0, { i, 2 })
            require("telescope.builtin").lsp_references({ include_declaration = false })
            vim.fn.winrestview(view)
            return
        end
    end
    vim.notify('notas: this note has no "# Title" line', vim.log.levels.WARN)
end

--- Apply a WorkspaceEdit, then write (without autocmds, so prettier doesn't
--- reformat notes the user didn't touch) and unload buffers it had to open.
---@param edit lsp.WorkspaceEdit
---@param uris string[] documents with TextEdits
local function apply(edit, uris)
    local was_loaded = {}
    for _, uri in ipairs(uris) do
        local b = vim.fn.bufnr(vim.uri_to_fname(uri))
        was_loaded[uri] = b ~= -1 and vim.api.nvim_buf_is_loaded(b)
    end
    vim.lsp.util.apply_workspace_edit(edit, "utf-8")
    for _, uri in ipairs(uris) do
        local b = vim.uri_to_bufnr(uri)
        if vim.api.nvim_buf_is_loaded(b) then
            vim.api.nvim_buf_call(b, function()
                vim.cmd("silent noautocmd update")
            end)
            if not was_loaded[uri] then
                vim.api.nvim_buf_delete(b, {})
            end
        end
    end
end

---@param root string
---@param stem string
---@return string? path of an existing note with that stem
local function note_with_stem(root, stem)
    for _, path in ipairs(M.notes(root)) do
        if vim.fn.fnamemodify(path, ":t:r") == stem then
            return path
        end
    end
end

--- Rename the current note and fix every `[[old]]`, `[[old|…]]`, `[[old#…]]`.
---@param new_stem string
function M.rename(new_stem)
    local old_path = vim.api.nvim_buf_get_name(0)
    local root = M.root(old_path)
    if not root then
        return vim.notify("notas: not inside a notes vault", vim.log.levels.WARN)
    end
    new_stem = vim.trim(new_stem):gsub("%.md$", "")
    local old_stem = vim.fn.fnamemodify(old_path, ":t:r")
    if new_stem == "" or new_stem == old_stem then
        return
    end
    if new_stem:find("/", 1, true) then
        return vim.notify("notas: give a file name, not a path (use :NotaMover to move)", vim.log.levels.ERROR)
    end
    local clash = note_with_stem(root, new_stem)
    if clash then
        return vim.notify("notas: a note named " .. new_stem .. " already exists: " .. clash, vim.log.levels.ERROR)
    end
    if vim.bo.modified then
        vim.cmd("write")
    end

    local changes, uris, count = {}, {}, 0
    local pat = "%[%[" .. vim.pesc(old_stem) .. "()[%]|#]"
    for _, path in ipairs(M.notes(root)) do
        local b = vim.fn.bufnr(path)
        local lines = (b ~= -1 and vim.api.nvim_buf_is_loaded(b)) and vim.api.nvim_buf_get_lines(b, 0, -1, false)
            or vim.fn.readfile(path)
        local edits = {}
        for lnum, line in ipairs(lines) do
            local init = 1
            while true do
                local s, _, stem_end = line:find(pat, init)
                if not s then
                    break
                end
                -- s is "[[", the stem spans s+2 .. stem_end-1 (1-based bytes)
                table.insert(edits, {
                    range = {
                        start = { line = lnum - 1, character = s + 1 },
                        ["end"] = { line = lnum - 1, character = stem_end - 1 },
                    },
                    newText = new_stem,
                })
                init = stem_end
            end
        end
        if #edits > 0 then
            local uri = vim.uri_from_fname(path)
            table.insert(changes, { textDocument = { uri = uri, version = vim.NIL }, edits = edits })
            table.insert(uris, uri)
            count = count + #edits
        end
    end

    local new_path = vim.fs.dirname(old_path) .. "/" .. new_stem .. ".md"
    table.insert(
        changes,
        { kind = "rename", oldUri = vim.uri_from_fname(old_path), newUri = vim.uri_from_fname(new_path) }
    )
    apply({ documentChanges = changes }, uris)
    vim.notify(string.format("notas: %s → %s (%d links in %d notes)", old_stem, new_stem, count, #uris))
end

--- Move the current note to another folder. Links use only the stem, so none change.
---@param dir string relative to the vault root, or absolute
function M.move(dir)
    local old_path = vim.api.nvim_buf_get_name(0)
    local root = M.root(old_path)
    if not root then
        return vim.notify("notas: not inside a notes vault", vim.log.levels.WARN)
    end
    dir = vim.fs.normalize(dir)
    if not dir:match("^/") then
        dir = root .. "/" .. dir
    end
    local new_path = vim.fs.normalize(dir .. "/" .. vim.fs.basename(old_path))
    if not vim.startswith(new_path, root .. "/") then
        return vim.notify("notas: target is outside the vault", vim.log.levels.ERROR)
    end
    if vim.bo.modified then
        vim.cmd("write")
    end
    apply({
        documentChanges = {
            { kind = "rename", oldUri = vim.uri_from_fname(old_path), newUri = vim.uri_from_fname(new_path) },
        },
    }, {})
    vim.notify("notas: moved to " .. new_path:sub(#root + 2))
end

--- Buffer-local keymaps and commands for a note inside a vault.
---@param buf integer
function M.attach(buf)
    if not M.root(vim.api.nvim_buf_get_name(buf)) then
        return
    end
    local function map(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
    end
    map("<localleader>nf", M.find, "find note")
    map("<localleader>nb", M.backlinks, "backlinks")
    map("<localleader>nr", function()
        local stem = vim.fn.expand("%:t:r")
        vim.ui.input({ prompt = "Rename note: ", default = stem }, function(input)
            if input then
                M.rename(input)
            end
        end)
    end, "rename note (fix links)")
    map("<localleader>nm", function()
        local root = M.root(vim.api.nvim_buf_get_name(0))
        vim.ui.input(
            { prompt = "Move to folder: ", default = vim.fn.expand("%:p:h"):sub(#root + 2), completion = "dir" },
            function(input)
                if input then
                    M.move(input)
                end
            end
        )
    end, "move note")

    vim.api.nvim_buf_create_user_command(buf, "NotaRenombrar", function(o)
        M.rename(o.args)
    end, { nargs = 1, desc = "Rename note and fix [[links]]" })
    vim.api.nvim_buf_create_user_command(buf, "NotaMover", function(o)
        M.move(o.args)
    end, { nargs = 1, complete = "dir", desc = "Move note to another folder" })

    local ok, wk = pcall(require, "which-key")
    if ok then
        wk.add({ { "<localleader>n", group = "Notas", buffer = buf } })
    end
end

function M.setup()
    vim.api.nvim_create_user_command("NotaBuscar", function()
        M.find()
    end, { desc = "Find a note in the current vault" })
    vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("migu-notas", { clear = true }),
        pattern = "markdown",
        callback = function(ev)
            M.attach(ev.buf)
        end,
    })
end

return M
