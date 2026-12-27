return {
    {
        "nvim-telescope/telescope.nvim",
        event = "VimEnter",
        dependencies = {
            "nvim-lua/plenary.nvim",
            {
                "nvim-telescope/telescope-fzf-native.nvim",
                build = "make",
                cond = function()
                    return vim.fn.executable("make") == 1
                end,
            },
            { "nvim-telescope/telescope-ui-select.nvim" },
            { "nvim-tree/nvim-web-devicons", enabled = vim.g.have_nerd_font },
        },
        config = function()
            -- find_files: skip files Neovim can't usefully edit (by extension),
            -- and only go `home_depth` levels deep when searching from ~.
            local home_depth = 2
            local binary_exts = {
                -- images
                "png",
                "jpg",
                "jpeg",
                "webp",
                "gif",
                "bmp",
                "ico",
                "tif",
                "tiff",
                "psd",
                "xcf",
                "kra",
                "aseprite",
                -- audio / video
                "mp3",
                "wav",
                "flac",
                "ogg",
                "opus",
                "m4a",
                "mp4",
                "mkv",
                "webm",
                "avi",
                "mov",
                -- documents
                "pdf",
                "epub",
                "doc",
                "docx",
                "xls",
                "xlsx",
                "ppt",
                "pptx",
                "odt",
                "ods",
                "odp",
                -- compiled / binaries
                "o",
                "a",
                "so",
                "dll",
                "exe",
                "class",
                "jar",
                "pyc",
                "pyo",
                "wasm",
                "bin",
                "elf",
                "hex",
                -- archives / disk images
                "zip",
                "tar",
                "gz",
                "xz",
                "bz2",
                "zst",
                "7z",
                "rar",
                "iso",
                "img",
                "deb",
                "rpm",
                "apk",
                -- fonts
                "ttf",
                "otf",
                "woff",
                "woff2",
                -- engine caches / misc data
                "import",
                "uid",
                "nls",
                "pck",
                "db",
                "sqlite",
            }
            local exclude_glob = "*.{" .. table.concat(binary_exts, ",") .. "}"

            local function find_command(opts)
                local cmd = { "fd", "--type", "f", "--color", "never" }
                for _, glob in ipairs({ exclude_glob, exclude_glob:upper() }) do
                    vim.list_extend(cmd, { "--exclude", glob })
                end
                local cwd = vim.uv.fs_realpath(vim.fn.expand(opts.cwd or vim.uv.cwd()))
                if home_depth > 0 and cwd == vim.uv.fs_realpath(vim.env.HOME) then
                    vim.list_extend(cmd, { "--max-depth", tostring(home_depth) })
                else
                    vim.list_extend(cmd, { "--hidden", "--exclude", ".git" })
                end
                return cmd
            end

            local function open_with_trouble(...)
                require("trouble.sources.telescope").open(...)
            end

            local function add_to_trouble(...)
                require("trouble.sources.telescope").add(...)
            end

            require("telescope").setup({
                defaults = {
                    mappings = {
                        i = {
                            ["<C-j>"] = "move_selection_next",
                            ["<C-k>"] = "move_selection_previous",
                            ["<c-T>"] = open_with_trouble,
                            ["<c-A>"] = add_to_trouble,
                        },
                        n = {
                            ["<c-T>"] = open_with_trouble,
                            ["<c-A>"] = add_to_trouble,
                        },
                    },
                },
                pickers = {
                    find_files = vim.fn.executable("fd") == 1 and { find_command = find_command } or nil,
                },
                extensions = {
                    ["ui-select"] = {
                        require("telescope.themes").get_dropdown(),
                    },
                },
            })

            -- Enable Telescope extensions if they are installed
            pcall(require("telescope").load_extension, "fzf")
            pcall(require("telescope").load_extension, "ui-select")

            -- See `:help telescope.builtin`
            local builtin = require("telescope.builtin")

            local function project_root()
                return vim.fs.root(vim.uv.cwd(), ".git") or vim.uv.cwd()
            end

            local function find_in_project()
                builtin.find_files({ cwd = project_root() })
            end

            local function buffer_dir()
                local dir = vim.fn.expand("%:p:h")
                return vim.fn.isdirectory(dir) == 1 and dir or vim.uv.cwd()
            end

            local function find_from_here()
                builtin.find_files({ cwd = buffer_dir() })
            end

            local function search_buffer()
                builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
                    winblend = 10,
                    previewer = false,
                }))
            end

            vim.keymap.set("n", "<leader>:", builtin.commands, { desc = "commands" })
            vim.keymap.set("n", "<leader>'", builtin.resume, { desc = "resume last search" })

            -- Search
            vim.keymap.set("n", "<leader>sd", function()
                builtin.live_grep({ cwd = buffer_dir() })
            end, { desc = "search current directory" })
            vim.keymap.set("n", "<leader>sr", builtin.marks, { desc = "search marks" })
            vim.keymap.set("n", "<leader>s/", function()
                builtin.live_grep({
                    grep_open_files = true,
                    prompt_title = "Live Grep in Open Files",
                })
            end, { desc = "search in open files" })

            vim.keymap.set("n", "<leader>ss", search_buffer, { desc = "search current buffer" })
            vim.keymap.set("n", "<leader>sb", search_buffer, { desc = "search current buffer" })
            vim.keymap.set("n", "<leader>/", function()
                builtin.live_grep({ cwd = project_root() })
            end, { desc = "search project" })
            vim.keymap.set("n", "<leader>*", function()
                builtin.grep_string({ cwd = project_root() })
            end, { desc = "search word in project" })

            -- Files
            vim.keymap.set("n", "<leader><leader>", find_in_project, { desc = "find file in project" })
            vim.keymap.set("n", "<leader>pf", find_in_project, { desc = "find file in project" })
            vim.keymap.set("n", "<leader>.", find_from_here, { desc = "find file from here" })
            vim.keymap.set("n", "<leader>ff", find_from_here, { desc = "find file from here" })
            vim.keymap.set("n", "<leader>fr", builtin.oldfiles, { desc = "recent files" })
            vim.keymap.set("n", "<leader>fp", function()
                builtin.find_files({ cwd = vim.fn.stdpath("config") })
            end, { desc = "Neovim config files" })

            -- Help
            vim.keymap.set("n", "<leader>hh", builtin.help_tags, { desc = "help tags" })
            vim.keymap.set("n", "<leader>hk", builtin.keymaps, { desc = "keymaps" })
            vim.keymap.set("n", "<leader>?t", builtin.builtin, { desc = "Telescope pickers" })

            -- Buffers
            vim.keymap.set("n", "<leader>,", builtin.buffers, { desc = "switch buffer" })
            vim.keymap.set("n", "<leader>bb", builtin.buffers, { desc = "switch buffer" })

            -- Git
            vim.keymap.set("n", "<leader>gc", builtin.git_commits, { desc = "git commits" })
            vim.keymap.set("n", "<leader>gb", builtin.git_branches, { desc = "git branches" })
        end,
    },
}
