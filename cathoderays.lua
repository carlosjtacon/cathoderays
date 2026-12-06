local open = io.open
local etlua = require "etlua"
local lfs = require "lfs"
local discount = require "discount"
local lyaml = require("lyaml")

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

LOG_TIMESTAMP = os.clock()
local function log(message, do_timestamp)
  local timestamp = ''
  if do_timestamp then
    timestamp = ' (' .. math.floor(os.clock() - LOG_TIMESTAMP) .. ' seconds)'
    LOG_TIMESTAMP = os.clock()
  end
  print('LOG: ' .. message .. timestamp)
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

function Snippet(file)
  local snippetContent = read_file("source/snippets/" .. file);
  local snippet = etlua.compile(snippetContent)
  return snippet()
end

local function clean()
  os.execute('rm -r build/*')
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

local function print_frontmatter(table)
  if table then
    print(lyaml.dump({table}))
  end
end

local function walk_folder(path, exec)
    for file in lfs.dir(path) do
        if file ~= "." and file ~= ".." then
            local filepath = path..'/'..file
            local attr = lfs.attributes (filepath)
            if attr.mode == "directory" then
              local buildpath = get_build_path(filepath)
              log('Creating folder ' .. buildpath)
              os.execute('mkdir ' .. buildpath)
              walk_folder(filepath, exec)
            else
              exec(filepath)
            end
        end
    end
end

local function process_file(srcpath)
  local buildpath = get_build_path(srcpath)
  local file_content = read_file(srcpath)
  local frontmatter, body = split_frontmatter(file_content)

  -- apply default frontmatter
  local default_frontmatter = nil
  local directory = buildpath:gsub('build', '')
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
  -- print_frontmatter(frontmatter)

  -- resolve etlua inline code applying frontmatter
  local page_compiled = etlua.compile(body)
  local html_string = page_compiled({page = frontmatter})

  -- transforms md to html if needed
  if get_extension(srcpath) == '.md' then
    html_string = discount(html_string)
    log('Converting Markdown to HTML ' .. buildpath)
  end

-- apply templates recursively until no parent template exists
  local template = frontmatter.template
  while template ~= nil do
    local template_content = read_file("source/templates/" .. template);
    local template_frontmatter, template_body = split_frontmatter(template_content)
    local template_compiled = etlua.compile(template_body)
    html_string = template_compiled({page = frontmatter, content = html_string})
    if template_frontmatter then
      template = template_frontmatter.template
    else
      template = nil
    end
  end

  -- write the final html string
  write_file(buildpath, html_string)
  log('Writing file ' .. buildpath)
end

local function build()
  log('Booting up...')
  clean()
  log('Cleaning previous build', true)
  os.execute('cp -R source/assets build/assets')
  log('Copying static assets to build folder', true)
  walk_folder('source/content', process_file)
  log('Walking content and processing files', true)
end

---------------------------------

local command = arg[1]
if command == "build" then
  build()
elseif command == "serve" then
  os.execute('penguin serve build --open')
elseif command == "clean" then
  clean()
end
