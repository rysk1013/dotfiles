return {
  {
    -- ローカルに`tree-sitter-cli`をインストール

    'nvim-treesitter/nvim-treesitter',

    dependencies = {
      {
        -- Sticky scroll
        'nvim-treesitter/nvim-treesitter-context',
        opts = {
          max_lines = 4,
          multiline_threshold = 2,
        },
      },
    },

    lazy = false,

    branch = 'main',

    build = ':TSUpdate',

    config = function()
      local ts = require('nvim-treesitter')

      -- 導入中の言語ごとに、開始を待つバッファをまとめる。
      local pending = {}
      local site = vim.fs.joinpath(vim.fn.stdpath('data'), 'site')

      local function language(ft)
        return vim.treesitter.language.get_lang(ft) or ft
      end

      local function start(buf, lang)
        if not vim.api.nvim_buf_is_loaded(buf) or language(vim.bo[buf].filetype) ~= lang then
          return
        end

        local ok, err = pcall(vim.treesitter.start, buf, lang)
        if ok then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        else
          vim.notify(tostring(err), vim.log.levels.WARN)
        end
      end

      local function available(lang)
        return lang:match('^[%w_]+$')
          and #vim.api.nvim_get_runtime_file('parser/' .. lang .. '.*', false) > 0
      end

      local function finish(lang)
        local buffers = pending[lang]
        pending[lang] = nil

        -- 初回起動時は lazy.nvim の runtimepath 再構築で未作成の site が外れることがある。
        local found = available(lang)
        if not found and vim.uv.fs_stat(vim.fs.joinpath(site, 'parser', lang .. '.so')) then
          local paths = vim.opt.runtimepath:get()
          if not vim.tbl_contains(paths, site) then
            table.insert(paths, 1, site)
          end
          -- 登録済みでも再設定して検索結果を更新する。
          vim.opt.runtimepath = paths
          found = available(lang)
        end

        if found then
          for buf in pairs(buffers) do
            start(buf, lang)
          end
        end
      end

      local function install(languages, buf)
        local requested, missing = {}, {}
        for _, lang in ipairs(languages) do
          if not pending[lang] then
            table.insert(requested, lang)
            if buf or not available(lang) then
              pending[lang] = {}
              table.insert(missing, lang)
            end
          end
          if buf then
            pending[lang][buf] = true
          end
        end
        if #requested == 0 then
          return
        end

        ts.install(requested, { max_jobs = 8 }):await(vim.schedule_wrap(function(err)
          -- 一括導入の一部が失敗しても、利用可能になった言語は開始する。
          for _, lang in ipairs(missing) do
            finish(lang)
          end
          if err then
            vim.notify(tostring(err), vim.log.levels.WARN)
          end
        end))
      end

      -- lazy.nvimが全プラグインの読み込みを完了した後にコアパーサーをインストール
      vim.api.nvim_create_autocmd('User', {
        pattern = 'LazyDone',
        once = true,
        callback = function()
          install({
            'bash',
            'comment',
            'css',
            'diff',
            'git_config',
            'git_rebase',
            'gitcommit',
            'gitignore',
            'go',
            'html',
            'javascript',
            'json',
            'lua',
            'luadoc',
            'markdown',
            'markdown_inline',
            'php',
            'python',
            'query',
            'regex',
            'svelte',
            'toml',
            'tsx',
            'typescript',
            'typst',
            'vim',
            'vimdoc',
            'xml',
          })
        end,
      })

      local group = vim.api.nvim_create_augroup('TreesitterSetup', { clear = true })

      local ignore_filetypes = {
        'aerial',
        'blink-cmp-documentation',
        'blink-cmp-menu',
        'checkhealth',
        'cmp_docs',
        'cmp_menu',
        'conf',
        'DiffviewFiles',
        'dap-repl',
        'dap-repl',
        'dapui_console',
        'dapui_scopes',
        'dapui_breakpoints',
        'dapui_stacks',
        'dapui_watches',
        'dapui_hover',
        'env',
        'flash_prompt',
        'lazy',
        'mason',
        'noice',
        'notify',
        'oil',
        'oil_preview',
        'snacks_dashboard',
        'snacks_layout_box',
        'snacks_notif',
        'snacks_picker_input',
        'snacks_picker_list',
        'snacks_win',
        'TelescopePrompt',
        'TelescopeResults',
        'text',
        'tmux',
      }

      -- FileTypeでのハイライト有効化とパーサーの自動インストール
      vim.api.nvim_create_autocmd('FileType', {
        group = group,
        desc = '非ブロッキングでtreesitterのハイライトとインデントを有効にする',
        callback = function(event)
          if vim.tbl_contains(ignore_filetypes, event.match) then
            return
          end

          local lang = language(event.match)
          if not pending[lang] and available(lang) then
            start(event.buf, lang)
          elseif pending[lang] or require('nvim-treesitter.parsers')[lang] then
            install({ lang }, event.buf)
          end
        end,
      })
    end,
  }
}
