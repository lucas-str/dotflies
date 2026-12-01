-- getbufinfo().lastused has 1s resolution, so fast switching gives ties; keep
-- our own strictly increasing MRU counter instead.
local mru, counter = {}, 0
vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
    callback = function(ev)
        counter = counter + 1
        mru[ev.buf] = counter
    end,
})

local function buffers()
    Snacks.picker.buffers({
        current = false,
        sort_lastused = false,
        finder = function(opts, ctx)
            local finder = require("snacks.picker.source.buffers").buffers
            local items = finder(opts, ctx)
            if type(items) == "function" then
                local collected = {}
                items(function(item) table.insert(collected, item) end)
                items = collected
            end
            table.sort(items, function(a, b)
                return (mru[a.buf] or 0) > (mru[b.buf] or 0)
            end)
            return items
        end,
    })
end

return {
    "folke/snacks.nvim",
    lazy = false,
    priority = 1000,
    opts = {
        input = { enabled = true }, -- used by opencode.nvim
        picker = {
            enabled = true,
            sources = {
                -- mimic the old fzf rg command:
                -- rg --files --hidden --follow --glob "!{.git,tmpenv}/*" --glob "!tags"
                files = {
                    hidden = true,
                    follow = true,
                    exclude = { ".git/**", "tmpenv/**", "tags" },
                },
            },
            win = {
                input = {
                    keys = {
                        -- keep the old fzf mapping: ctrl-x opens in a split
                        -- (ctrl-t = tab and ctrl-v = vsplit are already defaults)
                        ["<c-x>"] = { "edit_split", mode = { "i", "n" } },
                    },
                },
            },
        },
    },
    -- stylua: ignore
    keys = {
        { "<leader>f:", function() Snacks.picker.command_history() end, desc = "Command History" },
        { "<leader>fD", function() Snacks.picker.diagnostics_buffer() end, desc = "Buffer Diagnostics" },
        { "<leader>fb", buffers, desc = "Buffers" },
        { "<leader>fd", function() Snacks.picker.diagnostics() end, desc = "Diagnostics" },
        { "<leader>ff", function() Snacks.picker.files() end, desc = "Find files" },
        { "<leader>fg", function() Snacks.picker.grep() end, desc = "Grep" },
        { "<leader>fl", function() Snacks.picker.lines() end, desc = "Buffer Lines" },
    },
}
