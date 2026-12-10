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
  time = os.date('%a, %d %b %Y %X +0000'), -- last build date in rfc822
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

local function get_basename(filename)
  return filename:gsub(get_extension(filename), '')
end

local function get_build_path(source_path)
  local buildpath = string.gsub(source_path, '.md', '.html')
  buildpath = string.gsub(buildpath, 'source/content', 'build')
  buildpath = string.gsub(buildpath, '%s', '-')
  buildpath = string.gsub(buildpath, '%d%d%d%d%-%d%d%-%d%d%-', '')

  return buildpath
end

local function split_frontmatter(str)
  local body = str
  local frontmatter = string.match(str, '^%-%-%-.*%-%-%-')

  if frontmatter then
    body = string.gsub(str, '^%-%-%-.*%-%-%-\n', '')
    if frontmatter == "---\n---" then frontmatter = {}
    else frontmatter = lyaml.load(frontmatter) end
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

local function get_adjacent_page(index, position, direction)
  -- gets the next or previous page from the index - depends if direction is +1 or -1
  local page = index[position+direction]

  if page and page.frontmatter and page.frontmatter.url then
    if page.frontmatter.filename == 'index.html' then
      page = index[position+(direction*2)]
    end

    return page
  end
  return nil
end


-- Global functions accessible from the templates
------------------------------------------------

function Snippet(file, input)
  local snippetContent = read_file("source/snippets/" .. file);
  local snippet = etlua.compile(snippetContent)
  return snippet({input=input})
end

function Split(inputstr, sep)
  local string_table = {}
  for str in string.gmatch(inputstr, "([^"..sep.."]+)") do
    table.insert(string_table, str)
  end
  return string_table
end

function GetPages(path)
  local pages = {}
  local pointer = INDEX['/']
  local path_dirs = Split(path, '%/')
  for _, key in ipairs(path_dirs) do
    pointer = pointer[key]
  end

  for _, item in ipairs(pointer) do
    if item.frontmatter.filename ~= 'index.html' then
      table.insert(pages, item)
    end
  end

  return pages
end

function GetDirectories(path, include_subdirs)
  include_subdirs = include_subdirs or true

  local dirs = {}
  local pointer = INDEX['/']
  local path_dirs = Split(path, '%/')
  for _, key in ipairs(path_dirs) do
    pointer = pointer[key]
  end

  for key, item in pairs(pointer) do
    if not item.frontmatter then
      table.insert(dirs, path .. key)
      if include_subdirs then
        local subdirpath = path .. key .. '/'
        local subdirs = GetDirectories(subdirpath)
        for _, subitem in ipairs(subdirs) do
          table.insert(dirs, subitem)
        end
      end
    end
  end

  return dirs
end

function GetCategories(page)
  return Split(page.dir, '%/')
end

function Capitalize(str)
    return (str:gsub("^%l", string.upper))
end

function First(tbl)
  return tbl[0] or tbl[1]
end

function Last(tbl)
  return tbl[#tbl]
end

function Reverse(tbl)
  local reversed = table.unpack({tbl})
  for i = 1, #reversed//2, 1 do
      reversed[i], reversed[#reversed-i+1] = reversed[#reversed-i+1], reversed[i]
  end
  return reversed
end

function ArrayFilter(array, func)
  local filtered = {}
  for old_index, value in ipairs(array) do
      if func(value, old_index) then
          table.insert(filtered, value)
      end
  end
  return filtered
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
  local basename = get_basename(filename)

  -- apply default frontmatter
  local default_frontmatter = nil
  local directory = url
  while directory ~= '/' do
    directory = directory:gsub('[%w%-_.]+/?$', '') -- removes last entry in the path tree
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
  frontmatter['basename'] = basename
  frontmatter['filename'] = filename
  frontmatter['dir'] = url:gsub(filename, '')
  if not frontmatter['title'] then frontmatter['title'] = Capitalize(basename:gsub('%-', ' ')) end
  if not frontmatter['date'] then frontmatter['date'] = get_filename(srcpath):match('%d%d%d%d%-%d%d%-%d%d') end

  if frontmatter['date'] then
    local date = Split(frontmatter['date'], '%-')
    local time = os.time{year=date[1], month=date[2], day=date[3]}
    frontmatter['date'] = time
  end

  -- iterate over folders and index entries
  local iterator = INDEX['/']
  directory = url:gsub('^/', '') -- remove the first / char
  while directory ~= '' do
    local key = directory:match('^[%w%-_.]+') -- what's allowed in a directory or filename
    if key ~= filename then
      if not iterator[key] then
        iterator[key] = {}
      end
    else
      log('Indexing '.. url .. ' (' .. srcpath ..')', false, true)
      table.insert(iterator, {
        frontmatter = frontmatter,
        body = body,
        sourcepath = srcpath,
        buildpath = buildpath,
      })
    end

    iterator = iterator[key]
    directory = directory:gsub('^[%w%-_.]+/?', '') -- removes the most parent path element
  end
end

local function resolve_html(index)
  for key, _ in pairs(index) do
    if not index[key].body then
      resolve_html(index[key])
    else
      local page = index[key]

      local next, prev = nil, nil
      if page.frontmatter.filename ~= 'index.html' then
        next = get_adjacent_page(index, key,  1)
        prev = get_adjacent_page(index, key, -1)
      end

      if next then page.frontmatter['next'] = next.frontmatter end
      if prev then page.frontmatter['prev'] = prev.frontmatter end

      -- resolve etlua inline code applying frontmatter
      local page_compiled = etlua.compile(page.body)
      local html_string = page_compiled(
        {
          page = page.frontmatter
        }
      )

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

  for i, item in ipairs(GetDirectories('/')) do
    print(i, item)
  end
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
