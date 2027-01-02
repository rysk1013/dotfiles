-- Tree-sitter CLI を事前にインストールする。
-- macOS       Homebrew
-- Windows     Scoop
-- Linux・WSL2 パッケージマネージャーまたは公式配布バイナリ
-- WSL2 では Linux 側にインストールする。

local ensure_installed = {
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
}

local ignored = {
  aerial = true,
  ['blink-cmp-documentation'] = true,
  ['blink-cmp-menu'] = true,
  checkhealth = true,
  cmp_docs = true,
  cmp_menu = true,
  conf = true,
  DiffviewFiles = true,
  ['dap-repl'] = true,
  dapui_console = true,
  dapui_scopes = true,
  dapui_breakpoints = true,
  dapui_stacks = true,
  dapui_watches = true,
  dapui_hover = true,
  env = true,
  flash_prompt = true,
  lazy = true,
  mason = true,
  noice = true,
  notify = true,
  oil = true,
  oil_preview = true,
  snacks_dashboard = true,
  snacks_layout_box = true,
  snacks_notif = true,
  snacks_picker_input = true,
  snacks_picker_list = true,
  snacks_win = true,
  TelescopePrompt = true,
  TelescopeResults = true,
  text = true,
  tmux = true,
}

-- 初回起動時は lazy.nvim が未作成の site を検索パスから外すことがある。
local function prepare_site()
  local site = vim.fs.normalize(vim.fs.joinpath(vim.fn.stdpath('data'), 'site'))
  vim.fn.mkdir(site, 'p')
  local paths = vim.opt.runtimepath:get()
  local registered = vim.tbl_contains(paths, function(path)
    return vim.fs.normalize(path) == site
  end, { predicate = true })
  if not registered then
    table.insert(paths, 1, site)
  end
  -- 既に登録されていた場合も、作成したディレクトリを再認識させる。
  vim.opt.runtimepath = paths
end

local function language(ft)
  return vim.treesitter.language.get_lang(ft) or ft
end

local function has_parser(lang)
  return lang:match('^[%w_]+$')
    and #vim.api.nvim_get_runtime_file('parser/' .. lang .. '.*', false) > 0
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

local function setup()
  prepare_site()
  local ts = require('nvim-treesitter')
  -- 導入中の言語だけを登録し、開始を待つバッファを番号で管理する。
  local pending = {}

  local function finish(lang)
    local buffers = pending[lang]
    pending[lang] = nil
    if not buffers or not has_parser(lang) then
      return
    end
    for buf in pairs(buffers) do
      start(buf, lang)
    end
  end

  local function install(languages)
    ts.install(languages, { max_jobs = 8 }):await(vim.schedule_wrap(function(err)
      -- 一括導入の一部が失敗しても、利用可能になった言語は開始する。
      for _, lang in ipairs(languages) do
        finish(lang)
      end
      if err then
        vim.notify(tostring(err), vim.log.levels.WARN)
      end
    end))
  end

  local function install_core()
    local languages = vim.tbl_filter(function(lang)
      return not pending[lang]
    end, ensure_installed)

    -- 同梱パーサーはすぐに使えるので、一括導入の完了を待たせない。
    for _, lang in ipairs(languages) do
      if not has_parser(lang) then
        pending[lang] = {}
      end
    end
    if #languages > 0 then
      install(languages)
    end
  end

  local function enable(buf, lang)
    if pending[lang] then
      pending[lang][buf] = true
      return
    end
    if has_parser(lang) then
      start(buf, lang)
      return
    end
    if require('nvim-treesitter.parsers')[lang] then
      pending[lang] = { [buf] = true }
      install({ lang })
    end
  end

  local group = vim.api.nvim_create_augroup('TreesitterSetup', { clear = true })
  vim.api.nvim_create_autocmd('User', {
    group = group,
    pattern = 'LazyDone',
    once = true,
    callback = install_core,
  })

  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    desc = 'Tree-sitter のハイライトとインデントを有効にする',
    callback = function(event)
      if not ignored[event.match] then
        enable(event.buf, language(event.match))
      end
    end,
  })
end

return {
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false,
    build = ':TSUpdate',
    config = setup,
    dependencies = {
      {
        'nvim-treesitter/nvim-treesitter-context',
        opts = {
          max_lines = 4,
          multiline_threshold = 2,
        },
      },
    },
  },
}
