local open = io.open
local etlua = require "etlua"
local lfs = require "lfs"
local discount = require "discount"
local lyaml = require("lyaml")

DEBUG = false
for _, flag in pairs(arg) do
  if flag == "--debug" then DEBUG = true end
end

SITE_CONFIG = {
  title='Cathode Rays',
  description="Let's share what we know.",
  url = 'https://cathoderays.net',
  defaults = {
    ["/"] = {
      template='default.html',
      theme='default'
    },
    ["/blog/"] = {
      template='default.html'
    }
  }
}


-- Utility functions
------------------------------------------------

LOG_TIMESTAMP = os.clock()
local function log(message, do_timestamp, debug)
  local timestamp = ''
  if do_timestamp then
    timestamp = ' (' .. math.floor(os.clock() - LOG_TIMESTAMP) .. ' seconds)'
    LOG_TIMESTAMP = os.clock()
  end

  local ansicolor = '\27[38;2;171;178;191m'
  local endformat = '\27[0m'

  if type(message) == 'table' then message = lyaml.dump({message}) end

  local output = 'LOG: ' .. message .. timestamp
  if debug then output = ansicolor .. output .. endformat end

  if (not debug) or (debug and DEBUG) then print(output) end
end

local function read_file(path)
  local fh = assert(open(path))
  local data = fh:read('*a')
  fh:close()
  return data
end

local function write_file(path, data)
  local fh = assert(open(path, 'w'))
  fh:write(data)
  fh:close()
end

local function get_filename(path)
  return path:match("^.+/(.+)$")
end

local function get_extension(path)
  return path:match("^.+(%..+)$")
end

local function get_build_path(source_path)
  local buildpath = string.gsub(source_path, '.md', '.html')
  return string.gsub(buildpath, 'source/content', 'build')
end

local function split_frontmatter(str)
  local body = str
  local frontmatter = string.match(str, '^%-%-%-.*%-%-%-')

  if frontmatter then
    body = string.gsub(str, '^%-%-%-.*%-%-%-\n', '')
    frontmatter = lyaml.load(frontmatter)
  end

  return frontmatter, body
end

local function walk_folder(path, exec)
    local files = {}
    for file in lfs.dir(path) do
        if file ~= "." and file ~= ".." then
            local filepath = path..'/'..file
            local attr = lfs.attributes (filepath)
            if attr.mode == "directory" then
              local buildpath = get_build_path(filepath)
              os.execute('mkdir ' .. buildpath)
              walk_folder(filepath, exec)
            else
              if file ~= '.DS_Store' then
                table.insert(files, filepath)
              end
            end
        end
    end

    table.sort(files)
    for _, filepath in ipairs(files) do
      exec(filepath)
    end
end


-- Main functions
------------------------------------------------

INDEX = {['/']={}}
local function index_file(srcpath)
  local buildpath = get_build_path(srcpath)
  local file_content = read_file(srcpath)
  local frontmatter, body = split_frontmatter(file_content)
  local url = buildpath:gsub('build', '')
  local filename = get_filename(buildpath)

  -- apply default frontmatter
  local default_frontmatter = nil
  local directory = url
  while directory ~= '/' do
    directory = directory:gsub('[%w_.]+/?$', '') -- removes last entry in the path tree
    default_frontmatter = SITE_CONFIG.defaults[directory]
    if default_frontmatter then
      for key, value in pairs(default_frontmatter) do
        if not frontmatter[key] then frontmatter[key] = value end
      end
      default_frontmatter = nil
    end
  end

  -- inject metadata into frontmatter
  frontmatter['url'] = url

  -- iterate over folders and index entries
  local iterator = INDEX['/']
  directory = url:gsub('^/', '') -- remove the first / char
  while directory ~= '' do
    local key = directory:match('^[%w_.]+')
    if key ~= filename then
      if not iterator[key] then
        iterator[key] = {}
      end
    else
      log('Indexing '.. url, false, true)
      table.insert(iterator, {
        url = url,
        frontmatter = frontmatter,
        filename = filename,
        sourcepath = srcpath,
        buildpath = buildpath,
        body = body
      })
    end

    iterator = iterator[key]
    directory = directory:gsub('^[%w_.]+/?', '') -- removes the most parent path element
  end
end

local function resolve_html(index)
  for key, _ in pairs(index) do
    if not index[key].filename then
      resolve_html(index[key])
    else
      local page = index[key]
      -- resolve etlua inline code applying frontmatter
      local page_compiled = etlua.compile(page.body)
      local html_string = page_compiled({page = page.frontmatter})

      -- transforms md to html if needed
      if get_extension(page.sourcepath) == '.md' then
        html_string = discount(html_string)
        -- log('Converting Markdown to HTML ' .. page.buildpath)
      end

    -- apply templates recursively until no parent template exists
      local template = page.frontmatter.template
      while template ~= nil do
        local template_content = read_file("source/templates/" .. template);
        local template_frontmatter, template_body = split_frontmatter(template_content)
        local template_compiled = etlua.compile(template_body)
        html_string = template_compiled({page = page.frontmatter, content = html_string})
        if template_frontmatter then
          template = template_frontmatter.template
        else
          template = nil
        end
      end

      -- write the final html string
      write_file(page.buildpath, html_string)
      log('Writing file ' .. page.buildpath, false, true)
    end
  end
end

local function clean()
  os.execute('rm -r build/*')
end

local function build()
  log('Booting up...')
  clean()
  log('Cleaning previous build', true)
  os.execute('cp -R source/assets build/assets')
  log('Copying static assets to build folder', true)
  walk_folder('source/content', index_file)
  -- log(INDEX, false, true)
  log('Created index and folders', true)
  resolve_html(INDEX['/'])
  log('Processed all markdown files and resolved templates', true)
end


-- Global functions accesible from the templates
------------------------------------------------

function Snippet(file)
  local snippetContent = read_file("source/snippets/" .. file);
  local snippet = etlua.compile(snippetContent)
  return snippet()
end


-- Main
------------------------------------------------

local command = arg[1]

if command == "build" then
  build()
elseif command == "clean" then
  clean()
elseif command == "serve" then
  os.execute('penguin serve build --open')
end
