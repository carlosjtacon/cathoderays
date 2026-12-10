# Cathode Rays
Website and its custom static website generator built with Lua.

## Usage

`lua cathoderays.lua [command] [--flags]`

**Commands:**
- *build* - builds the full website structure.
  - `--debug` prints extra information on the terminal.
- *serve* - calls `penguin` web server pointing to the `/build` dir.
- *clean* - cleans the build folder.
- *vacuum* - runs the `run.lua` custom script from `/source/vacuum` to add stuff to the website content.
- *release* - uploads the built website to cloudflare pages.
  1. For the release to work cloudflare's wrangler needs to be installed `npx wrangler --version`.
  2. Login to cloudflare's account `npx wrangler login`.
  3. Create the project `npx wrangler pages project create <projectName>`.
  4. Run the release command aka `npx wrangler pages deploy ./build`


### How to structure website content
When building the website with `lua cathoderays.lua build` the static website generator will parse the `/source` folder and compile it to the final output in the `/build` folder.

The `/source` folder should have this structure:
```
/assets
|----/css
|----/fonts
|----/...
/content
|----/index.html
|----/subfolders and .md or .html pages
/snippets
|----/*.html
/templates
|----/*.html
/vacuum
|----/*
|----/run.lua
```

The `/assets` folder is for static files and will be unprocessed and copied directly to the `/build` folder.

The `/content` folder will hold all the website pages and the contents will be processed and compiled in the `/build` folder. If they are *Markdown* pages it will be translated to *HTML*.

- Page filenames will be used as the default page title: `my-title.html` → *My title*
- Page filenames can have a date that won't be part of the URL but will be added as a front matter variable: `/2026-05-03-post.md` → `post.html`
- Spaces in filenames will be converted into `-` for URLs: `my page.html` → `my-page.html`
- Pages can have YAML front matter, this can be accessed from templates and page content using `etlua` syntax for example `<%= page.title %>`.

Snippets should be placed in the `/snippets` folder and they can be invoked through the `Snippet(file, input)` global function, to inject predefined elements in pages. For example a `link.html` snippet where we want to link to `website.com` we can call `Snippet('link.html', {link='website.com'})` and then access the link as `<%= input.link %>`.

Templates should be placed in the `/templates` folder. Each page will have a template variable assigned through the front matter. Templates can also inherit from another template so they are resolved as a matryoshka. There are lots of global functions accessible in templates, to iterate over elements, transform text... etc.

Example default template:
```html
<!DOCTYPE html>
<html lang="en-US">
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta charset="utf-8">
    <title><%= page.title -%></title>
  </head>
  <body>
    <%- content -%>
  </body>
</html>

```

Some stuff we can do inside templates and pages:
```lua
-- Get the directories from a page
----------------------------------
<% for _, item in ipairs(GetDirectories(page.dir)) do %>
  - <%= item %>
<% end %>

-- Add date with specific format
--------------------------------
<% if page.date then %>
  <%= os.date('%c', page.date) %>
<% end %>

-- Add links to previous and next pages
---------------------------------------
<% if page.prev then %>
  <a href="<%= page.prev.url %>"><%= page.prev.title %></a>
<% end %>
<% if page.next then %>
  <a href="<%= page.next.url %>"><%= page.next.title %></a>
<% end %>

-- Some extreme use case of global functions
--------------------------------------------
<% for i, item in ipairs(ArrayFilter(Reverse(GetPages(page.dir)), function(page) return page.frontmatter.filename == 'test1.html' end)) do %>
    * <%= item.frontmatter.url -%>
<% end %>
```

The `/source` folder should also have a `config.lua` file that will store site info variables and default frontmatter values with the following format.
```lua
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
```

----------

### Dependencies
- **Lua** - we need lua to run lua code. https://www.lua.org
- **etlua** - inline lua code in HTML templates or other files. https://github.com/leafo/etlua
- **discount** - convert Markdown to HTML. https://asbradbury.org/projects/lua-discount
- **luafilesystem** - easier to browse the file system. https://github.com/lunarmodules/luafilesystem
- **lyaml** - to parse YAML frontmatter in pages. https://github.com/gvvaughan/lyaml

```
brew install lua
brew install luarocks

luarocks install etlua
luarocks install lua-discount
luarocks install luafilesystem
luarocks install lyaml
```

- **Penguin** - a web server to preview the website and changes, needs rust and cargo. https://github.com/LukasKalbertodt/penguin


```
cargo install penguin-app
```
